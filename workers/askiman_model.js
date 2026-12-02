/**
 * Cloudflare Worker proxy for ASK Iman AI.
 *
 * No provider API key is used. Text and media inference run through the
 * account's Workers AI binding, so nothing secret is compiled into the app.
 * The response shape intentionally matches the old Firebase callable so the
 * Flutter client only needs its endpoint URL changed.
 */

// Ordered by free-tier neuron cost (cheapest first) so a grounded answer
// usually fits inside the 10,000 Neurons/day allowance. All three are on the
// Free plan and all are covered by env.AI with no provider key.
const TEXT_MODELS = [
  '@cf/ibm-granite/granite-4.0-h-micro',
  '@cf/openai/gpt-oss-20b',
  '@cf/zai-org/glm-4.7-flash',
];

// Vision OCR: Gemma 4 understands Arabic, Urdu and mixed script without
// translating them. Moondream produced weak/translated OCR for this app.
export const OCR_MODEL = '@cf/google/gemma-4-26b-a4b-it';
export const AUDIO_MODEL = '@cf/openai/whisper-large-v3-turbo';

// The Worker owns the OCR wording. Old clients that still ask for JSON must not
// be able to push the vision model into translating or wrapping its output.
const OCR_SYSTEM_PROMPT = [
  'You are an OCR engine, not a translator, transliterator or interpreter.',
  'Transcribe every visible character in the image exactly as printed.',
  'Preserve Arabic, Urdu (Persian/Nastaliq script), English, numbers and punctuation exactly.',
  'Do NOT translate, transliterate, summarize, correct, explain or complete the text.',
  'Do NOT add labels, markdown, JSON, translations or commentary.',
  'If no text is readable, return an empty string.',
].join('\n');

// Whisper ignores the client's old JSON prompt for audio. A short multilingual
// initial_prompt keeps Islamic phrases in their original script.
const AUDIO_INITIAL_PROMPT = [
  'Transcribe verbatim. Preserve the spoken language and script: Arabic stays Arabic, Urdu stays Urdu script, English stays English.',
  'Do not translate or transliterate. Keep بسم الله، السلام علیکم، Allah, Bismillah and Quranic phrases exactly as spoken.',
].join(' ');

const DAY_LIMIT = 30;
const MINUTE_LIMIT = 5;
const GLOBAL_DAY_LIMIT = 180;
const MAX_MEDIA_BYTES = 20 * 1024 * 1024;
const MAX_TEXT_CHARS = 8000;
const MAX_SYSTEM_CHARS = 12000;

const REFUSAL =
  'I cannot verify this from the available sources. Please consult a reliable source or a qualified scholar.';

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
  'Access-Control-Max-Age': '86400',
};

// Deterministic evidence verifier. Small instruction models proved unreliable
// as one-word judges, so factual support is checked in code. The guards reject
// missing evidence, unknown citations, and concrete ritual/source details that
// are absent from the supplied passages; ordinary paraphrase and general Islamic
// guidance remain allowed.
const SPECIFIC_TERMS = new Set([
  // Hajj rites and places absent from the short Hajj evidence snippets.
  'tawaf', 'tawaaf', 'sai', 'arafat', 'arafah', 'jamrat', 'jamarah', 'jamrah',
  'mina', 'safa', 'marwah', 'shaytan', 'hagar', 'ismail', 'dhu', 'hijjah',
  // Salah/fasting details absent from the supplied evidence.
  'rakat', 'rakats', 'ruku', 'rukus', 'sujud', 'prostration', 'prostrations',
  'fatiha', 'fateha', 'taslim', 'tashahhud', 'niyyah', 'iftar', 'maghrib',
  'isha', 'zuhr', 'dhuhr', 'tahajjud', 'witr',
  // Source claims that must never be invented.
  'kathir', 'isnad', 'tafsir', 'daif', 'mursal', 'mawdu', 'mutawatir',
  // Ritual specifics the short snippets often do not contain.
  'qibla', 'intention', 'intentions', 'niyah', 'sand', 'palms', 'fingers',
  'forehead', 'cheeks', 'wrists', 'wudu', 'impurities',
  'dust', 'feet', 'impure', 'contaminated',
  // Present in some evidence sets; allowed only when that evidence is supplied.
  'qunut', 'suhur', 'takbir', 'takbirs', 'fajr', 'asr',
]);

const HADITH_WITH_BOOK = /\b(?:Sahih\s+al-Bukhari|Sahih\s+Muslim|Sunan\s+Abi\s+Dawud|Sunan\s+Abu\s+Dawud|Sunan\s+an-Nasa'i|Sunan\s+Ibn\s+Majah|Jami'?\s+at-Tirmidhi|Bukhari|Muslim|Tirmidhi|Abu\s+Dawud|Abi\s+Dawud)\b\s*(?:#\s*)?(\d{1,6})\b/gi;

function normalizeSpecifics(text) {
  return String(text || '')
    .toLowerCase()
    .replace(/rak['’]?at/g, 'rakat')
    .replace(/sa['’]i/g, 'sai')
    .replace(/jam['’]?rah/g, 'jamrah');
}

function contentTokens(text) {
  return normalizeSpecifics(text)
    .match(/[\p{L}]+/gu) || []
    .filter((word) => word.length >= 3 && !/^\d+$/.test(word));
}

const BOOK_PATTERN =
  /Sahih\s+al-Bukhari|Sahih\s+Muslim|Sunan\s+Abi\s+Dawud|Sunan\s+an-Nasa'i|Sunan\s+Ibn\s+Majah|Jami'?\s+at-Tirmidhi|\bBukhari\b|\bTirmidhi\b/gi;

function bookFamily(name) {
  const value = name.toLowerCase();
  if (value.includes('bukhari')) return 'bukhari';
  if (value.includes('tirmidhi')) return 'tirmidhi';
  if (value.includes('muslim')) return 'muslim';
  if (value.includes('abu dawud') || value.includes('abi dawud')) return 'abudawud';
  if (value.includes('nasai') || value.includes("nasa'i")) return 'nasai';
  if (value.includes('ibn majah')) return 'ibnmajah';
  return value.replace(/[^a-z0-9]/g, '');
}

function citationTokens(text) {
  const verses = new Set();
  const hadiths = new Set();
  const books = new Set();
  for (const match of text.matchAll(/\b\d{1,3}:\d{1,3}\b/g)) verses.add(match[0]);
  for (const match of text.matchAll(HADITH_WITH_BOOK)) hadiths.add(match[1]);
  for (const match of text.matchAll(BOOK_PATTERN)) books.add(bookFamily(match[0]));
  return { verses, hadiths, books };
}

/**
 * Reads ONLY the numbered reference labels, never the prompt text, so examples
 * in the system prompt can never be mistaken for available evidence.
 */
function allowedCitations(transcript) {
  const allowed = { verses: new Set(), hadiths: new Set(), books: new Set() };
  for (const line of transcript.split('\n')) {
    const labelled = line.match(/^\s*\[\d+\]\s+(.*)$/);
    if (!labelled) continue;
    const tokens = citationTokens(labelled[1]);
    for (const value of tokens.verses) allowed.verses.add(value);
    for (const value of tokens.hadiths) allowed.hadiths.add(value);
    for (const value of tokens.books) allowed.books.add(value);
  }
  return allowed;
}

function hasForbiddenCitation(draft, allowed) {
  const used = citationTokens(draft);
  for (const value of used.verses) if (!allowed.verses.has(value)) return true;
  for (const value of used.hadiths) if (!allowed.hadiths.has(value)) return true;
  for (const value of used.books) if (!allowed.books.has(value)) return true;
  return false;
}

function referenceLabels(transcript) {
  const labels = [];
  for (const line of transcript.split('\n')) {
    const match = line.match(/^\s*\[\d+\]\s+(.*)$/);
    if (match) labels.push(match[1].trim());
  }
  return labels;
}

function evidenceText(originalMessages) {
  const all = originalMessages.map((m) => m.content || '').join('\n');
  const start = all.indexOf('VERIFIED REFERENCES');
  if (start < 0) return '';
  return all
    .slice(start)
    .split('\n')
    .filter((line) => /^\s*(\[\d+\]|Translation:)/.test(line))
    .join('\n');
}

function userQuestion(originalMessages) {
  for (let i = originalMessages.length - 1; i >= 0; i -= 1) {
    if (originalMessages[i]?.role !== 'user') continue;
    return String(originalMessages[i].content || '')
      .split('VERIFIED REFERENCES')[0]
      .trim();
  }
  return '';
}

function draftForEvidenceCheck(draft) {
  let text = draft;
  try {
    const parsed = JSON.parse(draft);
    if (parsed && typeof parsed === 'object') {
      text = Object.entries(parsed)
        .filter(([key, value]) => typeof value === 'string'
          && /^(verdict|explanation|note|note\d+|evidence_note)$/i.test(key))
        .map(([, value]) => value)
        .join('\n');
    }
  } catch (_) {
    // plain text draft: use as-is
  }
  return text
    .replace(/\[\d+\]/g, '')
    .replace(/\d{1,3}:\d{1,3}/g, '')
    .replace(/#\s*\d+/g, '')
    .replace(/VERIFIED REFERENCES[\s\S]*/gi, '')
    .replace(/The VERIFIED REFERENCES[^.]*\./gi, '')
    .replace(/consult (?:a )?qualified scholar[^.]*\./gi, '')
    .replace(/For comprehensive guidance[^.]*\./gi, '')
    .replace(/This (?:hadith|explanation|answer)[^.]*\./gi, '')
    .replace(/It serves as a reminder[^.]*\./gi, '')
    .replace(/While this specific narration[^.]*\./gi, '')
    .replace(/^\s*\d+\.\s*/gm, '');
}

function hasAllowedCitation(draft, allowed, transcript) {
  if (/\[\d+\]/.test(draft)) return true;
  const used = citationTokens(draft);
  for (const value of used.verses) if (allowed.verses.has(value)) return true;
  for (const value of used.hadiths) if (allowed.hadiths.has(value)) return true;
  for (const value of used.books) if (allowed.books.has(value)) return true;
  const lowerDraft = draft.toLowerCase();
  return referenceLabels(transcript).some((label) => lowerDraft.includes(label.toLowerCase()));
}

/**
 * Reject concrete ritual or source claims only when the exact detail is absent
 * from both the supplied evidence and the question. Broad paraphrase and
 * general Islamic guidance do not need a vocabulary whitelist, which previously
 * caused correct grounded answers to be refused.
 */
function hasDisallowedSpecifics(draft, evidence, question) {
  const known = new Set(contentTokens(`${evidence}\n${question}`));
  const draftTokens = new Set(contentTokens(draftForEvidenceCheck(draft)));
  for (const token of draftTokens) {
    if (SPECIFIC_TERMS.has(token) && !known.has(token)) return true;
  }
  return false;
}

function lineHasDisallowedSpecific(line, known) {
  const tokens = contentTokens(draftForEvidenceCheck(line));
  return tokens.some((token) => SPECIFIC_TERMS.has(token) && !known.has(token));
}

function renumberSteps(lines, force = false) {
  let step = 0;
  return lines.map((line) => {
    const numbered = line.match(/^\s*(\d+)[.)]\s*/);
    if (!numbered && !force) return line;
    step += 1;
    const body = numbered ? line.replace(/^\s*\d+[.)]\s*/, '') : line;
    return `${step}. ${body}`;
  });
}

function splitNumberedSteps(text) {
  return String(text ?? '')
    // Models often emit "1. ... 2. ..." inside one JSON string instead of the
    // requested \n, so split on sentence boundaries before pruning.
    .replace(/(?<=[.!?])\s+(?=\d{1,2}\.\s)/g, '\n')
    // Keep the required scholar sentence out of a pruned ritual step.
    .replace(/(?<=[.!?])\s+(?=Consult a qualified scholar\/imam)/gi, '\n')
    .replace(/\\n+/g, '\n');
}

function splitProseSentences(text) {
  return String(text ?? '')
    .replace(/\\n+/g, '\n')
    .replace(/(?<=[.!?])\s+(?=[A-Z("'\d])/g, '\n');
}

function pruneTextField(value, known, field = '') {
  const text = String(value ?? '');
  const hasSteps = /\b\d{1,2}\.\s/.test(text);
  const split = hasSteps ? splitNumberedSteps(text) : splitProseSentences(text);
  if (!lineHasDisallowedSpecific(split, known)) return text;
  const separator = text.includes('\\n') && !text.includes('\n') ? '\\n' : '\n';
  const kept = split
    .split('\n')
    .map((line) => line.trim())
    .filter((line) => line
      && !/^\s*\d+[.)]\s*$/.test(line)
      && !lineHasDisallowedSpecific(line, known));
  if (!kept.length) {
    // If every sentence is unsupported, keep the JSON usable but discard the
    // fabricated content; scholar guidance is added afterwards for fiqh.
    return /^explanation$/i.test(field) ? '' : text;
  }
  const shouldNumber = hasSteps || /^explanation$/i.test(field);
  return renumberSteps(kept, shouldNumber).join(separator);
}

/**
 * Removes concrete ritual details that are absent from the supplied evidence
 * instead of turning an otherwise grounded answer into a full refusal. This is
 * deterministic: it only deletes unsupported lines, never adds or rewrites a
 * factual claim. If pruning leaves no usable text, verifyAnswer still refuses.
 */
export function pruneUngroundedSpecifics(draft, evidence, question) {
  if (typeof draft !== 'string' || !draft.trim()) return draft;
  const known = new Set(contentTokens(`${evidence}\n${question}`));
  if (!contentTokens(draftForEvidenceCheck(draft))
    .some((token) => SPECIFIC_TERMS.has(token) && !known.has(token))) {
    return draft;
  }

  let parsed = null;
  try {
    const value = JSON.parse(draft);
    if (value && typeof value === 'object' && !Array.isArray(value)) parsed = value;
  } catch (_) {
    // plain-text draft
  }
  if (!parsed) return pruneTextField(draft, known);

  let changed = false;
  for (const key of Object.keys(parsed)) {
    if (typeof parsed[key] !== 'string') continue;
    if (!/^(verdict|explanation|note|note\d+|evidence_note)$/i.test(key)) continue;
    const pruned = pruneTextField(parsed[key], known, key);
    if (pruned !== parsed[key]) {
      parsed[key] = pruned;
      changed = true;
    }
  }
  return changed ? JSON.stringify(parsed) : draft;
}

/**
 * Adds only the label of the single supplied reference when the model omitted
 * attribution entirely. This is a citation pointer to evidence already shown to
 * the user, not a new factual or ritual claim.
 */
export function ensureReferenceAttribution(draft, evidence) {
  if (typeof draft !== 'string' || !draft.trim()) return draft;
  const labels = referenceLabels(evidence);
  if (labels.length !== 1) return draft;

  const transcript = `VERIFIED REFERENCES:\n${evidence}`;
  if (hasAllowedCitation(draft, allowedCitations(transcript), transcript)) return draft;

  const prefix = `[1] ${labels[0]}: `;
  let parsed = null;
  try {
    const value = JSON.parse(draft);
    if (value && typeof value === 'object' && !Array.isArray(value)) parsed = value;
  } catch (_) {
    // Plain-text drafts are left untouched: only structured sourced answers get
    // an automatically restored citation label.
    return draft;
  }
  if (parsed && typeof parsed.explanation === 'string') {
    parsed.explanation = parsed.explanation.replace(
      /^(\s*\d+[.)]\s*)/,
      `$1${prefix}`,
    );
    if (!parsed.explanation.includes(prefix)) {
      parsed.explanation = `${prefix}${parsed.explanation}`;
    }
    return JSON.stringify(parsed);
  }
  return draft;
}

/**
 * Fiqh/how-to answers must always direct the user to a qualified scholar. This
 * adds only that safety guidance, never a religious or factual claim.
 */
export function ensureScholarGuidance(draft, question) {
  if (typeof draft !== 'string' || !draft.trim()) return draft;
  if (!/\b(?:how|perform|performing|ruling|fiqh|wudu|ghusl|tayammum|salah|janazah|hajj|umrah|nikah|fasting|prayer)\b/i.test(question)) {
    return draft;
  }
  let parsed = null;
  try {
    const value = JSON.parse(draft);
    if (value && typeof value === 'object' && !Array.isArray(value)) parsed = value;
  } catch (_) {
    return draft;
  }
  if (!parsed || typeof parsed.explanation !== 'string') return draft;
  // Only the explanation counts: a note mentioning a scholar must not hide a
  // missing final instruction in the answer the user actually reads.
  if (/qualified scholar|\bimam\b/i.test(parsed.explanation)) {
    return draft;
  }

  const steps = [...parsed.explanation.matchAll(/^\s*(\d+)[.)]\s*/gm)]
    .map((match) => Number.parseInt(match[1], 10));
  const next = steps.length ? Math.max(...steps) + 1 : 1;
  const base = parsed.explanation.trim();
  parsed.explanation = base
    ? `${base}\n${next}. Consult a qualified scholar/imam for guidance specific to your situation.`
    : `${next}. Consult a qualified scholar/imam for guidance specific to your situation.`;
  return JSON.stringify(parsed);
}

class ApiError extends Error {
  constructor(status, message, details, httpStatus = 400) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
    this.details = details;
    this.httpStatus = httpStatus;
  }
}

function json(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...CORS_HEADERS,
      'Content-Type': 'application/json; charset=utf-8',
    },
  });
}

function ok(text) {
  return json({ data: { text } });
}

function fail(error) {
  const e = error instanceof ApiError
    ? error
    : new ApiError('internal', 'AI request failed.', error?.message || 'Unexpected error.', 500);
  return json(
    {
      error: {
        status: e.status,
        message: e.message,
        details: e.details || e.message,
      },
    },
    e.httpStatus,
  );
}

function clientIp(request) {
  return (
    request.headers.get('cf-connecting-ip') ||
    request.headers.get('x-forwarded-for')?.split(',')[0]?.trim() ||
    'unknown'
  );
}

export async function hashKey(value) {
  const bytes = new TextEncoder().encode(value);
  const digest = await crypto.subtle.digest('SHA-256', bytes);
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
}

export function extractText(result) {
  if (!result || typeof result !== 'object') return '';
  if (typeof result.response === 'string') return result.response.trim();
  if (typeof result.output_text === 'string') return result.output_text.trim();
  if (typeof result.text === 'string') return result.text.trim();
  if (typeof result.answer === 'string') return result.answer.trim();
  if (typeof result.transcription_info?.text === 'string') {
    return result.transcription_info.text.trim();
  }

  const choice = Array.isArray(result.choices) ? result.choices[0] : null;
  if (!choice) return '';

  const content = choice.message?.content;
  if (typeof content === 'string') return content.trim();
  if (Array.isArray(content)) {
    return content
      .map((part) => (typeof part?.text === 'string' ? part.text : ''))
      .join('')
      .trim();
  }
  if (typeof choice.text === 'string') return choice.text.trim();
  return '';
}

/**
 * Defence-in-depth for OCR/transcription output. The prompts already forbid
 * commentary, but small models occasionally add a wrapper. This never changes
 * the script of the text itself — it only removes wrappers and label lines.
 */
export function cleanOcrText(text) {
  if (typeof text !== 'string') return '';
  let out = text.trim();
  if (!out) return '';

  const fenced = out.match(/^```(?:text|ocr|plaintext)?\s*([\s\S]*?)```$/i);
  if (fenced) out = fenced[1].trim();

  if (out.startsWith('{') && out.endsWith('}')) {
    try {
      const parsed = JSON.parse(out);
      const wrapped = [parsed.text, parsed.ocr, parsed.transcription, parsed.content]
        .find((value) => typeof value === 'string');
      if (wrapped) out = wrapped.trim();
    } catch (_) {
      // Not JSON: keep the original text.
    }
  }

  out = out
    .split(/\r?\n/)
    .filter((line) => !/^\s*(?:translation|meaning|english\s+translation|urdu\s+translation|arabic\s+translation|note|explanation)\s*:/i.test(line))
    .join('\n')
    .replace(/^\s*(?:ocr|text|transcription|extracted\s+text)\s*:\s*/i, '')
    .replace(/\n{3,}/g, '\n\n')
    .trim();

  return out;
}

/**
 * Small models sometimes put literal line breaks inside JSON string values for
 * numbered steps. Repair those into escaped \n so the app and the live harness
 * can both parse the answer. Returns the original text when no repair is needed
 * or possible.
 */
function escapeInnerQuotes(json) {
  let result = '';
  let inString = false;
  let escaped = false;
  for (let i = 0; i < json.length; i += 1) {
    const ch = json[i];
    if (escaped) {
      result += ch;
      escaped = false;
      continue;
    }
    if (ch === '\\') {
      result += ch;
      escaped = true;
      continue;
    }
    if (!inString) {
      result += ch;
      if (ch === '"') inString = true;
      continue;
    }
    if (ch === '"') {
      const rest = json.slice(i + 1);
      if (/^\s*[,}\]:]/.test(rest) || rest.trim() === '') {
        result += ch;
        inString = false;
      } else {
        result += '\\"';
      }
      continue;
    }
    result += ch;
  }
  return result;
}

function escapeControlChars(json) {
  let result = '';
  let inString = false;
  let escaped = false;
  for (const ch of json) {
    if (escaped) {
      result += ch;
      escaped = false;
      continue;
    }
    if (ch === '\\') {
      result += ch;
      escaped = true;
      continue;
    }
    if (ch === '"') {
      inString = !inString;
      result += ch;
      continue;
    }
    if (inString && (ch === '\n' || ch === '\r' || ch === '\t')) {
      result += ch === '\n' ? '\\n' : ch === '\r' ? '\\r' : '\\t';
      continue;
    }
    result += ch;
  }
  return result;
}

function stripTrailingCommas(json) {
  return json.replace(/,\s*([}\]])/g, '$1');
}

// Trailing commentary after the JSON object must not make the whole answer
// unparseable. Walk the string to find the first balanced closing brace.
function truncateToBalancedObject(json) {
  let depth = 0;
  let inString = false;
  let escaped = false;
  for (let i = 0; i < json.length; i += 1) {
    const ch = json[i];
    if (escaped) {
      escaped = false;
      continue;
    }
    if (ch === '\\') {
      escaped = true;
      continue;
    }
    if (ch === '"') {
      inString = !inString;
      continue;
    }
    if (inString) continue;
    if (ch === '{') depth += 1;
    if (ch === '}') {
      depth -= 1;
      if (depth === 0) return json.slice(0, i + 1);
    }
  }
  return json;
}

// Some models close an object with "]" after adding an extra field.
function closeObjectBracket(json) {
  const trimmed = json.trimEnd();
  if (!trimmed.startsWith('{') || !trimmed.endsWith(']')) return json;
  const lastBracket = json.lastIndexOf(']');
  return `${json.slice(0, lastBracket)}}${json.slice(lastBracket + 1)}`;
}

// Bare string values where key/value pairs are expected become note fields.
// Numbered bare strings are explanation steps, so keep their order.
function labelBareStrings(json) {
  let noteIndex = 0;
  return json.replace(/,\s*("(?:[^"\\]|\\.)*")(?=\s*[,}\]])/g, (_, value) => {
    noteIndex += 1;
    return `, "note${noteIndex}": ${value}`;
  });
}

function mergeNumberedNotes(parsed) {
  if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) return parsed;
  const noteKeys = Object.keys(parsed)
    .filter((key) => /^note\d+$/i.test(key))
    .sort((a, b) => Number(a.slice(4)) - Number(b.slice(4)));
  const numberedSteps = noteKeys.filter(
    (key) => /^\s*\d+[.)]\s/.test(String(parsed[key] ?? '')),
  );
  if (!numberedSteps.length) return parsed;

  let explanation = typeof parsed.explanation === 'string' ? parsed.explanation : '';
  for (const key of numberedSteps) {
    const step = String(parsed[key]).trim();
    explanation = explanation ? `${explanation}\n${step}` : step;
    delete parsed[key];
  }
  parsed.explanation = explanation;
  return parsed;
}

export function normalizeJsonDraft(text) {
  if (typeof text !== 'string') return text;
  const start = text.indexOf('{');
  if (start < 0) return text;

  const raw = text.slice(start).trim().replace(/`+\s*$/, '').trim();
  if (!raw.startsWith('{')) return text;
  try {
    JSON.parse(raw);
    return text;
  } catch (_) {
    // fall through to repair
  }

  // Apply repair steps in combination: a draft can have a trailing comma AND
  // bare numbered strings, which earlier one-at-a-time attempts could not fix.
  const balanced = truncateToBalancedObject(raw);
  const bases = [raw];
  if (balanced !== raw) bases.push(balanced);
  for (const source of [...bases]) {
    for (const escaped of [
      escapeControlChars(source),
      escapeControlChars(escapeInnerQuotes(source)),
    ]) {
      if (!bases.includes(escaped)) bases.push(escaped);
    }
  }

  for (const base of bases) {
    let variants = [base];
    for (const transform of [closeObjectBracket, labelBareStrings, stripTrailingCommas]) {
      const next = [...variants];
      for (const variant of variants) {
        const transformed = transform(variant);
        if (transformed !== variant && !next.includes(transformed)) {
          next.push(transformed);
        }
      }
      variants = next;
    }

    for (const variant of variants) {
      try {
        return JSON.stringify(mergeNumberedNotes(JSON.parse(variant)));
      } catch (_) {
        // try the next repair
      }
    }
  }
  return text;
}

export function buildMessages(payload) {
  const messages = [];
  const system = typeof payload.system === 'string' ? payload.system.trim() : '';
  if (system) messages.push({ role: 'system', content: system.slice(0, MAX_SYSTEM_CHARS) });

  const turns = Array.isArray(payload.turns) ? payload.turns.slice(-12) : [];
  for (const turn of turns) {
    const text = typeof turn?.text === 'string' ? turn.text.trim() : '';
    if (!text) continue;
    messages.push({
      role: turn.role === 'assistant' ? 'assistant' : 'user',
      content: text.slice(0, MAX_TEXT_CHARS),
    });
  }

  const user = typeof payload.user === 'string' ? payload.user.trim() : '';
  if (user) messages.push({ role: 'user', content: user.slice(0, MAX_TEXT_CHARS) });
  return messages;
}

async function runText(env, messages, temperature, maxTokens, models = TEXT_MODELS) {
  if (!env.AI || typeof env.AI.run !== 'function') {
    throw new ApiError(
      'failed-precondition',
      'AI binding is not configured.',
      'Add an [ai] binding named AI in wrangler.toml.',
      503,
    );
  }

  let lastError;
  for (const model of models) {
    try {
      const result = await env.AI.run(model, {
        messages,
        max_tokens: maxTokens,
        temperature,
        top_p: 0.9,
      });
      const text = extractText(result);
      if (text) return text;
      lastError = new ApiError('internal', 'ai_empty', 'Empty AI response.', 502);
    } catch (error) {
      lastError = error;
      console.warn(`ASK Iman: ${model} failed`, error);
    }
  }
  if (lastError instanceof ApiError) throw lastError;
  throw new ApiError(
    'unavailable',
    'ai_unavailable',
    lastError?.message || 'No model available.',
    503,
  );
}

export async function verifyAnswer(env, originalMessages, draft) {
  const transcript = originalMessages
    .map((m) => `${m.role.toUpperCase()}: ${m.content || ''}`)
    .join('\n\n')
    .slice(0, 24000);

  // Fail closed when the model answers substantively without any numbered
  // evidence block. Honest refusals are always safe.
  const hasGroundedRefs = /VERIFIED REFERENCES[\s\S]*?(?:\[1\]|^\s*1[.)])/im.test(transcript);
  const isHonestRefusal = /cannot verify this from the available sources/i.test(draft);
  if (!hasGroundedRefs && !isHonestRefusal) return false;
  if (isHonestRefusal) return true;

  // Never allow a verse, hadith number, or book name that was not supplied.
  const allowed = allowedCitations(transcript);
  if (hasForbiddenCitation(draft, allowed)) return false;

  // Require attribution to at least one supplied reference.
  if (!hasAllowedCitation(draft, allowed, transcript)) return false;

  // Reject concrete ritual/source claims that the supplied evidence does not
  // contain. This preserves grounded paraphrase while blocking invented details.
  return !hasDisallowedSpecifics(
    draft,
    evidenceText(originalMessages),
    userQuestion(originalMessages),
  );
}

export async function enforceQuota(env, payload, ip) {
  const kv = env.AI_QUOTA;
  if (!kv || typeof kv.get !== 'function' || typeof kv.put !== 'function') return;

  try {
    const now = new Date();
    const dayKey = now.toISOString().slice(0, 10);
    const minKey = `${now.toISOString().slice(0, 13)}:${Math.floor(now.getMinutes() / 5)}`;
    const deviceId = typeof payload.deviceId === 'string' ? payload.deviceId : '';
    const hash = await hashKey(`${ip}|${deviceId}`);
    const key = `dev:${hash}`;

    const raw = await kv.get(key);
    let state = {};
    try {
      state = raw ? JSON.parse(raw) : {};
    } catch (_) {
      state = {};
    }

    if (state.dayKey !== dayKey) {
      state.dayKey = dayKey;
      state.dayCount = 0;
    }
    if (state.minKey !== minKey) {
      state.minKey = minKey;
      state.minCount = 0;
    }

    if (state.dayCount >= DAY_LIMIT) {
      throw new ApiError(
        'resource-exhausted',
        'daily_limit',
        'You have reached today’s 30-question limit. JazakAllah Khair — please come back tomorrow.',
        429,
      );
    }
    if (state.minCount >= MINUTE_LIMIT) {
      throw new ApiError(
        'resource-exhausted',
        'rate_limited',
        'Please slow down a little. Take a pause between questions.',
        429,
      );
    }

    const globalKey = `global:${dayKey}`;
    const globalRaw = await kv.get(globalKey);
    const globalCount = Number.parseInt(globalRaw || '0', 10) || 0;
    if (globalCount >= GLOBAL_DAY_LIMIT) {
      throw new ApiError(
        'resource-exhausted',
        'daily_limit',
        'ASK Iman AI has reached today’s shared free-tier limit. Please try again tomorrow.',
        429,
      );
    }

    state.dayCount += 1;
    state.minCount += 1;
    await Promise.all([
      kv.put(key, JSON.stringify(state), { expirationTtl: 86400 }),
      kv.put(globalKey, String(globalCount + 1), { expirationTtl: 86400 }),
    ]);
  } catch (error) {
    if (error instanceof ApiError) throw error;
    console.warn('ASK Iman: quota check unavailable', error);
  }
}

function validateMediaPayload(payload) {
  const mime = typeof payload.mime === 'string' ? payload.mime : '';
  const b64 = typeof payload.data === 'string' ? payload.data : '';
  const prompt = typeof payload.prompt === 'string' ? payload.prompt.slice(0, 4000) : '';
  const language = typeof payload.language === 'string'
    && /^[a-z]{2}(?:-[a-z]{2})?$/i.test(payload.language)
    ? payload.language.slice(0, 2).toLowerCase()
    : '';

  if (!['image/jpeg', 'image/png', 'image/webp', 'audio/m4a', 'audio/mpeg', 'audio/wav'].includes(mime)) {
    throw new ApiError('invalid-argument', 'bad_media_type', 'Unsupported media type.');
  }
  if (!b64) {
    throw new ApiError('invalid-argument', 'media_empty', 'Media data is empty.');
  }
  if (b64.length > MAX_MEDIA_BYTES) {
    throw new ApiError('invalid-argument', 'media_too_large', 'Media is too large.');
  }
  return { mime, b64, prompt, language };
}

async function runMedia(env, media) {
  if (!env.AI || typeof env.AI.run !== 'function') {
    throw new ApiError(
      'failed-precondition',
      'AI binding is not configured.',
      'Add an [ai] binding named AI in wrangler.toml.',
      503,
    );
  }

  const { mime, b64, prompt, language } = media;

  if (mime.startsWith('image/')) {
    // Client prompts are deliberately ignored for images so a stale app cannot
    // ask the vision model for JSON/translation and alter the meaning.
    const result = await env.AI.run(OCR_MODEL, {
      messages: [
        { role: 'system', content: OCR_SYSTEM_PROMPT },
        {
          role: 'user',
          content: [
            { type: 'text', text: 'Transcribe all visible text exactly as printed.' },
            {
              type: 'image_url',
              image_url: {
                url: `data:${mime};base64,${b64}`,
                detail: 'high',
              },
            },
          ],
        },
      ],
      max_tokens: 1024,
      temperature: 0,
      top_p: 1,
      chat_template_kwargs: { enable_thinking: false },
    });
    return cleanOcrText(extractText(result));
  }

  // Always start with the script-preserving prompt. A stale client prompt that
  // asks for JSON must never replace or weaken it.
  const extraPrompt = prompt && !/json|markdown|fences/i.test(prompt)
    ? ` ${prompt}`
    : '';
  const audioInput = {
    audio: b64,
    task: 'transcribe',
    vad_filter: true,
    condition_on_previous_text: false,
    // Whisper honours initial_prompt; the old client JSON prompt never reached
    // the audio model. Keep it short and script-preserving.
    initial_prompt: `${AUDIO_INITIAL_PROMPT}${extraPrompt}`.slice(0, 500),
  };
  // Only a caller-supplied locale (e.g. long-press dictation) locks the
  // language. Mixed voice notes stay on auto-detection with the prompt above.
  if (language) audioInput.language = language;

  const result = await env.AI.run(AUDIO_MODEL, audioInput);
  return cleanOcrText(extractText(result));
}

export async function handleRequest(request, env) {
  if (request.method === 'OPTIONS') {
    return new Response(null, { status: 204, headers: CORS_HEADERS });
  }
  if (request.method !== 'POST') {
    return fail(new ApiError('invalid-argument', 'method_not_allowed', 'Use POST.', 405));
  }

  let payload;
  try {
    payload = await request.json();
  } catch (_) {
    return fail(new ApiError('invalid-argument', 'bad_json', 'Invalid request body.'));
  }
  if (!payload || typeof payload !== 'object') {
    return fail(new ApiError('invalid-argument', 'bad_json', 'Invalid request body.'));
  }

  try {
    let messages;
    let media;
    if (payload.mode === 'media') {
      media = validateMediaPayload(payload);
    } else {
      messages = buildMessages(payload);
      if (!messages.at(-1)?.content) {
        return fail(new ApiError('invalid-argument', 'empty_input', 'Empty AI request.'));
      }
    }

    // Only valid requests consume quota. Bad input and oversized media must not
    // reduce a user's daily allowance.
    await enforceQuota(env, payload, clientIp(request));

    if (media) {
      const text = await runMedia(env, media);
      if (!text) {
        return fail(new ApiError('internal', 'ai_empty', 'Empty AI response.', 502));
      }
      return ok(text);
    }

    const requested = typeof payload.temperature === 'number'
      ? Math.min(0.3, Math.max(0, payload.temperature))
      : 0.2;
    const normalized = normalizeJsonDraft(
      await runText(env, messages, requested, 384),
    );
    // Drop unsupported ritual-detail lines before verification so one stray
    // term does not discard an otherwise grounded answer.
    const evidence = evidenceText(messages);
    const question = userQuestion(messages);
    const pruned = pruneUngroundedSpecifics(normalized, evidence, question);
    const guided = ensureScholarGuidance(pruned, question);
    const draft = ensureReferenceAttribution(guided, evidence);
    const supported = await verifyAnswer(env, messages, draft);
    return ok(supported ? draft : REFUSAL);
  } catch (error) {
    if (!(error instanceof ApiError)) console.error('ASK Iman: request failed', error);
    return fail(error);
  }
}

export default {
  fetch(request, env) {
    return handleRequest(request, env);
  },
};
