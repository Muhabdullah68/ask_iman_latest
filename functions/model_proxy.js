/**
 * Secure server-side proxy for model calls.
 *
 * The Flutter client must never hold Gemini/OpenRouter credentials. All text
 * and media inference goes through this callable, which reads the key from a
 * Firebase secret and enforces the shared AI quota.
 */
const functions = require('firebase-functions');
const admin = require('firebase-admin');
const crypto = require('crypto');
const { defineSecret } = require('firebase-functions/params');

const geminiKey = defineSecret('GEMINI_API_KEY');

const db = admin.firestore();

const DAY_LIMIT = 30;
const MINUTE_LIMIT = 5;
const GEN_BASE = 'https://generativelanguage.googleapis.com/v1beta/models';
const MODEL_CHAIN = (process.env.ASKIMAN_MODEL
  ? [process.env.ASKIMAN_MODEL]
  : []
).concat(['gemini-2.5-flash', 'gemini-2.0-flash', 'gemini-1.5-flash-latest'])
  .filter((m, i, a) => a.indexOf(m) === i);

function getClientIp(context) {
  const xff = context.rawRequest && context.rawRequest.headers['x-forwarded-for'];
  if (typeof xff === 'string' && xff.length) return xff.split(',')[0].trim();
  const ra = context.rawRequest && context.rawRequest.connection;
  return (ra && ra.remoteAddress) || 'unknown';
}

async function enforceQuota(uid) {
  const now = new Date();
  const dayKey = now.toISOString().slice(0, 10);
  const minKey = `${now.toISOString().slice(0, 13)}:${Math.floor(now.getMinutes() / 5)}`;
  const ref = db.collection('ai_quota').doc(uid);
  try {
    await db.runTransaction(async (t) => {
      const snap = await t.get(ref);
      const d = snap.exists
        ? snap.data()
        : { dayKey: '', dayCount: 0, minKey: '', minCount: 0 };
      if (d.dayKey !== dayKey) { d.dayKey = dayKey; d.dayCount = 0; }
      if (d.minKey !== minKey) { d.minKey = minKey; d.minCount = 0; }
      if (d.dayCount >= DAY_LIMIT) {
        throw new functions.https.HttpsError(
          'resource-exhausted', 'daily_limit',
          'You have reached today’s 30-question limit. JazakAllah Khair — please come back tomorrow.'
        );
      }
      if (d.minCount >= MINUTE_LIMIT) {
        throw new functions.https.HttpsError(
          'resource-exhausted', 'rate_limited',
          'Please slow down a little. Take a pause between questions.'
        );
      }
      d.dayCount += 1;
      d.minCount += 1;
      t.set(ref, d);
    });
  } catch (e) {
    if (e instanceof functions.https.HttpsError) throw e;
    // Firestore hiccup: fail open rather than breaking the feature.
    functions.logger.warn('AI quota check unavailable:', e);
  }
}

function contentsForRequest(user, turns) {
  const contents = [];
  for (const t of turns || []) {
    if (!t || typeof t.text !== 'string' || !t.text.trim()) continue;
    contents.push({
      role: t.role === 'assistant' ? 'model' : 'user',
      parts: [{ text: t.text }],
    });
  }
  contents.push({ role: 'user', parts: [{ text: user }] });
  return contents;
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function mapHttpError(status, body) {
  let detail = body || '';
  try {
    const j = JSON.parse(body);
    if (j && j.error && j.error.message) detail = j.error.message;
  } catch (_) { /* keep raw body */ }
  if (status === 429) {
    return new functions.https.HttpsError('resource-exhausted', 'ai_busy', detail);
  }
  if (status === 502 || status === 503) {
    return new functions.https.HttpsError('unavailable', 'ai_unavailable', detail);
  }
  return new functions.https.HttpsError('internal', 'ai_error', detail || 'AI request failed.');
}

function extractText(payload) {
  const candidates = payload && payload.candidates;
  if (!Array.isArray(candidates) || !candidates.length) return '';
  const parts = candidates[0] && candidates[0].content && candidates[0].content.parts;
  if (!Array.isArray(parts)) return '';
  return parts.map((p) => (p && typeof p.text === 'string' ? p.text : '')).join('').trim();
}

async function generate(apiKey, body, modelOverride) {
  const models = modelOverride
    ? [modelOverride, ...MODEL_CHAIN.filter((m) => m !== modelOverride)]
    : MODEL_CHAIN;
  let lastError;
  for (const model of models) {
    for (let attempt = 0; attempt <= 1; attempt++) {
      let res;
      try {
        res = await fetch(`${GEN_BASE}/${model}:generateContent`, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': apiKey,
          },
          body: JSON.stringify(body),
          signal: AbortSignal.timeout(30000),
        });
      } catch (e) {
        lastError = new functions.https.HttpsError('unavailable', 'ai_unavailable', 'Model request timed out.');
        continue;
      }
      const text = await res.text();
      if (res.ok) {
        const parsed = extractText(JSON.parse(text || '{}'));
        if (parsed) return parsed;
        lastError = new functions.https.HttpsError('internal', 'ai_empty', 'Empty AI response.');
        break;
      }
      if ((res.status === 429 || res.status === 502 || res.status === 503) && attempt < 1) {
        await sleep(res.status === 429 ? 2000 : 1200);
        continue;
      }
      if (res.status === 404) {
        lastError = mapHttpError(res.status, text);
        break; // model not available, try next
      }
      throw mapHttpError(res.status, text);
    }
  }
  throw lastError || new functions.https.HttpsError('unavailable', 'ai_unavailable', 'No model available.');
}

exports.askImanModel = functions
  .runWith({ secrets: [geminiKey], timeoutSeconds: 180, memory: '512MB' })
  .https.onCall(async (data, context) => {
    const apiKey = geminiKey.value();
    if (!apiKey) {
      throw new functions.https.HttpsError('failed-precondition', 'ai_not_configured', 'ASK Iman AI is not configured yet.');
    }

    const payload = data || {};
    const deviceId = typeof payload.deviceId === 'string' ? payload.deviceId : '';
    const uid = crypto.createHash('sha256')
      .update(`${getClientIp(context)}|${deviceId}`)
      .digest('hex');
    await enforceQuota(uid);

    const mode = payload.mode === 'media' ? 'media' : 'text';

    if (mode === 'text') {
      const system = typeof payload.system === 'string' ? payload.system.slice(0, 12000) : '';
      const user = typeof payload.user === 'string' ? payload.user.trim().slice(0, 8000) : '';
      if (!user) {
        throw new functions.https.HttpsError('invalid-argument', 'empty_input', 'Empty AI request.');
      }
      const turns = Array.isArray(payload.turns) ? payload.turns.slice(-12) : [];
      const temperature = typeof payload.temperature === 'number'
        ? Math.min(1, Math.max(0, payload.temperature))
        : 0.3;
      const body = {
        contents: contentsForRequest(user, turns),
        systemInstruction: { parts: [{ text: system }] },
        generationConfig: { temperature },
      };
      const text = await generate(apiKey, body, payload.model);
      return { text };
    }

    // media: OCR / transcription. Inline data is bounded before it reaches the model.
    const mime = typeof payload.mime === 'string' ? payload.mime : '';
    const b64 = typeof payload.data === 'string' ? payload.data : '';
    if (!['image/jpeg', 'image/png', 'image/webp', 'audio/m4a', 'audio/mpeg', 'audio/wav'].includes(mime)) {
      throw new functions.https.HttpsError('invalid-argument', 'bad_media_type', 'Unsupported media type.');
    }
    if (!b64 || b64.length > 20 * 1024 * 1024) {
      throw new functions.https.HttpsError('invalid-argument', 'media_too_large', 'Media is too large.');
    }
    const prompt = typeof payload.prompt === 'string' ? payload.prompt.slice(0, 4000) : '';
    const body = {
      contents: [{
        parts: [
          { text: prompt },
          { inlineData: { mimeType: mime, data: b64 } },
        ],
      }],
      generationConfig: { temperature: 0.1 },
    };
    const text = await generate(apiKey, body, null);
    return { text };
  });
