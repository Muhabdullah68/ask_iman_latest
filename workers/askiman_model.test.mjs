import test from 'node:test';
import assert from 'node:assert/strict';

import {
  AUDIO_MODEL,
  OCR_MODEL,
  buildMessages,
  cleanOcrText,
  enforceQuota,
  ensureReferenceAttribution,
  ensureScholarGuidance,
  extractText,
  handleRequest,
  hashKey,
  normalizeJsonDraft,
  pruneUngroundedSpecifics,
  verifyAnswer,
} from './askiman_model.js';

function post(payload, headers = {}) {
  return new Request('https://askiman-model.example.workers.dev/', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', ...headers },
    body: JSON.stringify(payload),
  });
}

function fakeKv(initial = new Map()) {
  return {
    store: initial,
    async get(key) {
      return this.store.get(key) ?? null;
    },
    async put(key, value) {
      this.store.set(key, value);
    },
  };
}

const textPayload = {
  mode: 'text',
  system:
    'You are a strict Islamic assistant.\n\n'
    + 'VERIFIED REFERENCES:\n[1] Quran 2:255 — Ayat al-Kursi\n'
    + 'Translation: Allah knows what is before them and what is after them.',
  user: 'Is this authentic?',
  turns: [],
  temperature: 0.2,
  deviceId: 'test-device',
};

test('OPTIONS returns CORS headers', async () => {
  const res = await handleRequest(
    new Request('https://askiman-model.example.workers.dev/', { method: 'OPTIONS' }),
    {},
  );
  assert.equal(res.status, 204);
  assert.equal(res.headers.get('Access-Control-Allow-Origin'), '*');
  assert.match(res.headers.get('Access-Control-Allow-Methods'), /POST/);
});

test('buildMessages keeps system, history and current user in order', () => {
  const messages = buildMessages({
    system: 'SYSTEM',
    turns: [
      { role: 'user', text: 'old q' },
      { role: 'assistant', text: 'old a' },
    ],
    user: 'new q',
  });
  assert.deepEqual(
    messages.map((m) => m.role),
    ['system', 'user', 'assistant', 'user'],
  );
  assert.equal(messages.at(-1).content, 'new q');
});

test('extractText understands all Workers AI response shapes', () => {
  assert.equal(extractText({ response: 'llama' }), 'llama');
  assert.equal(extractText({ answer: 'ocr' }), 'ocr');
  assert.equal(extractText({ transcription_info: { text: 'whisper' } }), 'whisper');
  assert.equal(
    extractText({ choices: [{ message: { content: 'glm' } }] }),
    'glm',
  );
  assert.equal(extractText({ choices: [{ text: 'openai' }] }), 'openai');
});

const GROUNDED_TEXT = 'Quran 2:255 teaches that Allah knows what is before them and what is after them.';

test('supported text answer returns callable-compatible data.text', async () => {
  const calls = [];
  const env = {
    AI: {
      async run(model, input) {
        calls.push({ model, input });
        return { response: GROUNDED_TEXT };
      },
    },
  };

  const res = await handleRequest(post(textPayload), env);
  assert.equal(res.status, 200);
  const body = await res.json();
  assert.equal(body.data.text, GROUNDED_TEXT);
  assert.equal(calls.length, 1);
  assert.match(calls[0].model, /@cf\//);
});

test('unsupported answer is replaced with an honest refusal', async () => {
  const env = {
    AI: {
      async run() {
        return { response: 'Invented citation.' };
      },
    },
  };

  const res = await handleRequest(post(textPayload), env);
  assert.equal(res.status, 200);
  const body = await res.json();
  assert.match(body.data.text, /cannot verify/i);
});

test('quota rejection happens before any model call', async () => {
  const today = new Date().toISOString().slice(0, 10);
  const state = { dayKey: today, dayCount: 30, minKey: 'x', minCount: 0 };
  const key = `dev:${await hashKey('1.2.3.4|test-device')}`;
  let modelCalls = 0;
  const env = {
    AI: {
      async run() {
        modelCalls += 1;
        return { response: 'should not run' };
      },
    },
    AI_QUOTA: fakeKv(new Map([[key, JSON.stringify(state)]])),
  };

  const res = await handleRequest(post(textPayload, { 'CF-Connecting-IP': '1.2.3.4' }), env);
  assert.equal(res.status, 429);
  const body = await res.json();
  assert.equal(body.error.status, 'resource-exhausted');
  assert.equal(modelCalls, 0);
});

test('enforceQuota fails open when KV is not bound', async () => {
  await enforceQuota({}, textPayload, '1.2.3.4');
});

test('image media uses Gemma vision and returns verbatim callable text', async () => {
  const calls = [];
  const env = {
    AI: {
      async run(model, input) {
        calls.push({ model, input });
        return {
          choices: [{
            message: {
              content: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\n\nSurah Al-Fatihah 1:1',
            },
          }],
        };
      },
    },
  };

  const res = await handleRequest(
    post({
      mode: 'media',
      mime: 'image/jpeg',
      data: 'AAAA',
      // A stale client prompt must not reach the model.
      prompt: 'Respond with only JSON.',
    }),
    env,
  );
  assert.equal(res.status, 200);
  const body = await res.json();
  assert.equal(body.data.text, 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\n\nSurah Al-Fatihah 1:1');
  assert.equal(calls.length, 1);
  assert.equal(calls[0].model, OCR_MODEL);
  assert.equal(calls[0].input.chat_template_kwargs.enable_thinking, false);
  assert.ok(!JSON.stringify(calls[0].input).includes('Respond with only JSON'));

  const userParts = calls[0].input.messages[1].content;
  assert.equal(userParts[0].type, 'text');
  assert.equal(userParts[1].type, 'image_url');
  assert.match(userParts[1].image_url.url, /^data:image\/jpeg;base64,/);
  assert.equal(userParts[1].image_url.detail, 'high');
});

test('cleanOcrText preserves Arabic, Urdu and mixed script without translating', () => {
  assert.equal(
    cleanOcrText('```text\nبِسْمِ اللَّهِ\nWrdu: اللہ تعالیٰ\nAllah\n```'),
    'بِسْمِ اللَّهِ\nWrdu: اللہ تعالیٰ\nAllah',
  );
  assert.equal(
    cleanOcrText('{"text":"سورة البقرة ٢:٢٥٥ — Allah knows"}'),
    'سورة البقرة ٢:٢٥٥ — Allah knows',
  );
  assert.equal(
    cleanOcrText('OCR: اَللَّٰهُ نُورُ السَّمَاوَاتِ\nTranslation: Allah is the light'),
    'اَللَّٰهُ نُورُ السَّمَاوَاتِ',
  );
  assert.equal(cleanOcrText('   '), '');
});

test('audio media uses Whisper in transcribe mode with script-preserving prompt', async () => {
  const calls = [];
  const env = {
    AI: {
      async run(model, input) {
        calls.push({ model, input });
        return { transcription_info: { text: 'مجھے نماز کے بارے میں پوچھنا ہے' } };
      },
    },
  };

  const res = await handleRequest(
    post({
      mode: 'media',
      mime: 'audio/m4a',
      data: 'AAAA',
      prompt: 'Preserve Urdu script.',
      language: 'ur-PK',
    }),
    env,
  );
  assert.equal(res.status, 200);
  const body = await res.json();
  assert.equal(body.data.text, 'مجھے نماز کے بارے میں پوچھنا ہے');
  assert.equal(calls.length, 1);
  assert.equal(calls[0].model, AUDIO_MODEL);
  assert.equal(calls[0].input.task, 'transcribe');
  assert.notEqual(calls[0].input.task, 'translate');
  assert.equal(calls[0].input.language, 'ur');
  assert.match(calls[0].input.initial_prompt, /Urdu stays Urdu script/);
});

test('unsupported media type returns invalid-argument', async () => {
  const res = await handleRequest(
    post({ mode: 'media', mime: 'application/pdf', data: 'AAAA', prompt: 'read' }),
    { AI: { async run() { return { response: '' }; } } },
  );
  assert.equal(res.status, 400);
  const body = await res.json();
  assert.equal(body.error.status, 'invalid-argument');
});

test('invalid requests do not consume quota or call a model', async () => {
  const kv = fakeKv();
  const env = {
    AI: {
      async run() {
        throw new Error('model must not be called for invalid input');
      },
    },
    AI_QUOTA: kv,
  };
  const headers = { 'CF-Connecting-IP': '9.8.7.6' };
  const invalidPayloads = [
    { mode: 'text', user: '', turns: [], deviceId: 'bad-device' },
    { mode: 'media', mime: 'application/pdf', data: 'AAAA', prompt: 'read', deviceId: 'bad-device' },
    { mode: 'media', mime: 'image/jpeg', data: '', prompt: 'read', deviceId: 'bad-device' },
    {
      mode: 'media',
      mime: 'image/jpeg',
      data: 'A'.repeat(21 * 1024 * 1024),
      prompt: 'read',
      deviceId: 'bad-device',
    },
  ];

  for (const payload of invalidPayloads) {
    const res = await handleRequest(post(payload, headers), env);
    assert.equal(res.status, 400);
  }
  assert.equal(kv.store.size, 0, 'no quota keys should be written');
});

test('generation falls back when a model throws or returns empty', async () => {
  const calls = [];
  const env = {
    AI: {
      async run(model, input) {
        calls.push({ model, tokens: input.max_tokens });
        if (model.includes('granite')) throw new Error('primary down');
        if (model.includes('gpt-oss')) return { response: '   ' };
        return { response: GROUNDED_TEXT };
      },
    },
  };

  const res = await handleRequest(post(textPayload), env);
  assert.equal(res.status, 200);
  const body = await res.json();
  assert.equal(body.data.text, GROUNDED_TEXT);
  assert.deepEqual(
    calls.map((c) => c.model),
    [
      '@cf/ibm-granite/granite-4.0-h-micro',
      '@cf/openai/gpt-oss-20b',
      '@cf/zai-org/glm-4.7-flash',
    ],
  );
});

test('all generation models down returns unavailable', async () => {
  const env = {
    AI: {
      async run() {
        throw new Error('all models down');
      },
    },
  };

  const res = await handleRequest(post(textPayload), env);
  assert.equal(res.status, 503);
  const body = await res.json();
  assert.equal(body.error.status, 'unavailable');
});

test('concrete claims absent from the evidence fail closed', async () => {
  const messages = [
    {
      role: 'system',
      content:
        'VERIFIED REFERENCES:\n[1] Quran 2:196 — Hajj\n'
        + 'Translation: Complete the Hajj and sacrifice an animal.',
    },
    { role: 'user', content: 'How do I perform hajj?' },
  ];
  const supported = await verifyAnswer(
    {},
    messages,
    'Quran 2:196 says to perform Tawaf around the Kaaba, walk between Safa and Marwah, and stone the Jamarat at Mina.',
  );
  assert.equal(supported, false);

  const grounded = await verifyAnswer(
    {},
    messages,
    'Quran 2:196 says to complete the Hajj and sacrifice an animal.',
  );
  assert.equal(grounded, true);
});

test('unlisted tafsir or commentator attributions fail closed', async () => {
  const messages = [
    {
      role: 'system',
      content:
        'VERIFIED REFERENCES:\n[1] Quran 2:255 — Ayat al-Kursi\n'
        + 'Translation: His Kursi extends over the heavens and the earth.',
    },
    { role: 'user', content: 'Why is that ayah called Ayat al-Kursi?' },
  ];

  const invented = await verifyAnswer(
    {},
    messages,
    'Quran 2:255 is called that according to Tafsir Ibn Kathir because the Kursi is His throne.',
  );
  assert.equal(invented, false);

  const grounded = await verifyAnswer(
    {},
    messages,
    'Quran 2:255 is called Ayat al-Kursi because the passage mentions the Kursi extending over the heavens and earth.',
  );
  assert.equal(grounded, true);
});

test('unsupported ritual steps are pruned before verification', async () => {
  const evidence = '[1] Quran 4:43 — Tayammum\nTranslation: seek clean earth and wipe over your faces and your hands.';
  const question = 'How do I perform tayammum?';
  const messages = [
    { role: 'system', content: `VERIFIED REFERENCES:\n${evidence}` },
    { role: 'user', content: question },
  ];
  const draft = JSON.stringify({
    verdict: 'Use clean earth when water is unavailable.',
    explanation: '1. [1] Quran 4:43 — Tayammum allows clean earth.\\n2. Make the intention (niyyah) before starting.\\n3. Seek clean earth.\\n4. Wipe over your face and hands.\\n5. Consult a qualified scholar/imam for guidance specific to your situation.',
  });

  assert.equal(await verifyAnswer({}, messages, draft), false);
  const pruned = pruneUngroundedSpecifics(draft, evidence, question);
  const parsed = JSON.parse(pruned);
  assert.ok(!parsed.explanation.includes('niyyah'));
  assert.match(parsed.explanation, /2\. Seek clean earth/);
  assert.match(parsed.explanation, /4\. Consult a qualified scholar\/imam/);
  assert.equal(await verifyAnswer({}, messages, pruned), true);
});

test('ritual terms present in the evidence are not pruned', () => {
  const evidence = '[1] Sahih al-Bukhari #575 — Fasting\nTranslation: the Fajr prayer.';
  const question = 'When is the morning prayer?';
  const draft = JSON.stringify({
    verdict: 'At Fajr.',
    explanation: '1. [1] Sahih al-Bukhari #575 — Fasting mentions the Fajr prayer.',
  });
  assert.equal(pruneUngroundedSpecifics(draft, evidence, question), draft);
});

test('inline ritual steps are split, pruned, renumbered, and attributed', async () => {
  const evidence = '[1] Quran 4:43 — Tayammum\nTranslation: find no water, then seek clean earth and wipe over your faces and your hands.';
  const question = 'How do I perform tayammum?';
  const messages = [
    { role: 'system', content: `VERIFIED REFERENCES:\n${evidence}` },
    { role: 'user', content: question },
  ];
  const draft = JSON.stringify({
    verdict: 'Yes.',
    explanation: '1. Tayammum uses clean earth when water is unavailable. 2. Take sand or dust in your hands. 3. Use it as an alternative to wudu. 4. Consult a qualified scholar/imam for guidance specific to your situation.',
    note: 'The VERIFIED REFERENCES give the ruling but not procedural details.',
  });

  assert.equal(await verifyAnswer({}, messages, draft), false);
  const pruned = pruneUngroundedSpecifics(draft, evidence, question);
  const parsed = JSON.parse(pruned);
  assert.ok(!parsed.explanation.includes('sand'));
  assert.ok(!parsed.explanation.includes('wudu'));
  assert.match(parsed.explanation, /^1\./);
  assert.match(parsed.explanation, /Consult a qualified scholar\/imam/);

  const attributed = ensureReferenceAttribution(pruned, evidence);
  assert.match(JSON.parse(attributed).explanation, /^1\. \[1\] Quran 4:43 — Tayammum:/);
  assert.equal(await verifyAnswer({}, messages, attributed), true);
  assert.equal(ensureReferenceAttribution(attributed, evidence), attributed);
});

test('fiqh answers always receive qualified-scholar guidance', () => {
  const draft = JSON.stringify({
    verdict: 'Use clean earth.',
    explanation: '1. [1] Quran 4:43 — Tayammum: Seek clean earth when water is unavailable.',
  });
  const guided = ensureScholarGuidance(
    draft,
    'How do I perform tayammum?',
  );
  const parsed = JSON.parse(guided);
  assert.match(parsed.explanation, /2\. Consult a qualified scholar\/imam/);
  assert.equal(ensureScholarGuidance(guided, 'How do I perform tayammum?'), guided);
  assert.equal(ensureScholarGuidance(draft, 'What does Quran 2:255 say?'), draft);
});

test('literal newlines inside JSON strings are repaired', () => {
  const draft = '{"verdict":"Yes.","explanation":"1. First step.\n2. Second step."}';
  const fixed = normalizeJsonDraft(draft);
  assert.equal(fixed, '{"verdict":"Yes.","explanation":"1. First step.\\n2. Second step."}');
  assert.deepEqual(JSON.parse(fixed), {
    verdict: 'Yes.',
    explanation: '1. First step.\n2. Second step.',
  });
  assert.equal(normalizeJsonDraft('plain answer'), 'plain answer');
});

test('trailing prose after a JSON object is discarded', () => {
  const draft = '{"verdict":"Yes.","explanation":"Seek knowledge."} Hope this helps.';
  assert.deepEqual(JSON.parse(normalizeJsonDraft(draft)), {
    verdict: 'Yes.',
    explanation: 'Seek knowledge.',
  });
});

test('unescaped quotes and numbered bare strings are repaired into one explanation', () => {
  const draft = '{"verdict":"It is One.","explanation":"1. It says, "He is Allah, One,".","2. Tawheed matters.","3. Consult a scholar."}';
  const fixed = normalizeJsonDraft(draft);
  const parsed = JSON.parse(fixed);
  assert.match(parsed.explanation, /He is Allah, One,/);
  assert.match(parsed.explanation, /2\. Tawheed matters/);
  assert.match(parsed.explanation, /3\. Consult a scholar/);
  assert.equal(parsed.note1, undefined);
});

test('trailing comma plus numbered bare strings are repaired together', () => {
  const draft = '{"verdict": "Yes.", "explanation": "1. Roza is prescribed. [1] Quran 2:183", "2. It is a pillar.", "3. Consult a qualified scholar/imam for guidance specific to your situation.",}';
  const fixed = normalizeJsonDraft(draft);
  const parsed = JSON.parse(fixed);
  assert.equal(parsed.verdict, 'Yes.');
  assert.match(parsed.explanation, /1\. Roza is prescribed/);
  assert.match(parsed.explanation, /2\. It is a pillar/);
  assert.match(parsed.explanation, /3\. Consult a qualified scholar\/imam/);
  assert.equal(parsed.note1, undefined);
});

test('trailing bare string is converted into a named note field', () => {
  const draft = '{"verdict":"No.","explanation":"Music is discussed.","A note about scope."}';
  const fixed = normalizeJsonDraft(draft);
  assert.deepEqual(JSON.parse(fixed), {
    verdict: 'No.',
    explanation: 'Music is discussed.',
    note1: 'A note about scope.',
  });
});

test('extra field with a closing bracket is repaired', () => {
  const draft = '{"verdict":"Yes.","explanation":"Use clean earth.","note":"extra"]';
  const fixed = normalizeJsonDraft(draft);
  assert.deepEqual(JSON.parse(fixed), {
    verdict: 'Yes.',
    explanation: 'Use clean earth.',
    note: 'extra',
  });
});

test('fabricated citations fail closed', async () => {
  const messages = [
    {
      role: 'system',
      content:
        'Rules with example "Sahih al-Bukhari #527".\n\n'
        + 'VERIFIED REFERENCES:\n[1] Quran 3:18 — Shahadah ayah\n'
        + 'Translation: Allah witnesses that there is no deity except Him.',
    },
    { role: 'user', content: 'What does the ayah teach?' },
  ];

  const fabricated = await verifyAnswer(
    {},
    messages,
    'Sahih al-Bukhari #527 states that Allah witnesses there is no deity except Him.',
  );
  assert.equal(fabricated, false);

  const grounded = await verifyAnswer(
    {},
    messages,
    'Quran 3:18 teaches that Allah is the only deity.',
  );
  assert.equal(grounded, true);
});

test('substantive answers without grounded references fail closed', async () => {
  const messages = [
    { role: 'system', content: 'You are a strict Islamic assistant.' },
    { role: 'user', content: 'What is Islam?' },
  ];

  const supported = await verifyAnswer({}, messages, 'Islam is the faith of submission to Allah.');
  assert.equal(supported, false);

  const refusal = await verifyAnswer(
    {},
    messages,
    'I cannot verify this from the available sources.',
  );
  assert.equal(refusal, true);
});

test('a valid request increments both device and global quota keys', async () => {
  const kv = fakeKv();
  const env = {
    AI: {
      async run() {
        return { response: GROUNDED_TEXT };
      },
    },
    AI_QUOTA: kv,
  };

  const res = await handleRequest(post(textPayload, { 'CF-Connecting-IP': '5.6.7.8' }), env);
  assert.equal(res.status, 200);
  assert.equal(kv.store.size, 2, 'device key plus global key');
  assert.ok([...kv.store.keys()].some((k) => k.startsWith('dev:')));
  assert.ok([...kv.store.keys()].some((k) => k.startsWith('global:')));
});
