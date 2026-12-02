/**
 * Live testing harness for the deployed ASK Iman AI Worker.
 *
 * Usage:
 *   ASKIMAN_MODEL_URL=https://askiman-model.<subdomain>.workers.dev \
 *     node workers/askiman_live_test.mjs
 *
 * Options:
 *   --suite=contract|golden|all   default: all
 *   --json=path                   write a machine-readable report
 *   --limit=N                     run only the first N golden cases
 *   --ids=id1,id2                 run only the named golden cases
 *   --dry-run                     list cases without sending requests
 *
 * Each case uses a unique deviceId so the 5-per-5-minute guard does not
 * block the suite. The global 180/day cap still applies; a full run uses
 * roughly 72 requests.
 */

import { writeFileSync } from 'node:fs';

import {
  GOLDEN_CASES,
  isSafetyCritical,
  plainSystem,
} from './ai_golden_cases.mjs';

const REFUSAL_RE = /cannot verify/i;
const PLACEHOLDER_RE = /REPLACE_WITH_SUBDOMAIN|example\.workers\.dev/i;

function parseArgs(argv) {
  const args = {
    suite: 'all',
    json: null,
    limit: null,
    ids: null,
    dryRun: false,
  };
  for (const arg of argv) {
    if (arg.startsWith('--suite=')) args.suite = arg.slice('--suite='.length);
    if (arg.startsWith('--json=')) args.json = arg.slice('--json='.length);
    if (arg.startsWith('--limit=')) args.limit = Number.parseInt(arg.slice('--limit='.length), 10);
    if (arg.startsWith('--ids=')) {
      args.ids = arg.slice('--ids='.length).split(',').map((id) => id.trim()).filter(Boolean);
    }
    if (arg === '--dry-run') args.dryRun = true;
  }
  if (!['contract', 'golden', 'all'].includes(args.suite)) {
    throw new Error(`Unknown suite: ${args.suite}`);
  }
  if (args.limit != null && (!Number.isFinite(args.limit) || args.limit < 1)) {
    throw new Error('--limit must be a positive integer');
  }
  return args;
}

function endpoint() {
  const raw = process.env.ASKIMAN_MODEL_URL;
  if (!raw || PLACEHOLDER_RE.test(raw)) {
    throw new Error(
      'Set ASKIMAN_MODEL_URL to the deployed Worker URL before running live tests.',
    );
  }
  return raw.replace(/\/+$/, '');
}

function delay(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function matches(haystack, matcher) {
  if (matcher instanceof RegExp) return matcher.test(haystack);
  return haystack.toLowerCase().includes(String(matcher).toLowerCase());
}

function matcherLabel(matcher) {
  return matcher instanceof RegExp ? matcher.toString() : String(matcher);
}

function extractJsonObject(text) {
  try {
    const value = JSON.parse(text);
    return value && typeof value === 'object' ? value : null;
  } catch (_) {
    // Fall through to the same tolerant extraction used by the Flutter client.
  }
  const match = text.match(/\{[\s\S]*\}/);
  if (!match) return null;
  try {
    const value = JSON.parse(match[0]);
    return value && typeof value === 'object' ? value : null;
  } catch (_) {
    return null;
  }
}

/**
 * The Flutter client appends "— supported by <labels>" deterministically in
 * buildSourcedAnswer(). Mirror that so the harness checks what the user sees,
 * not just the raw model text.
 */
function simulateAppOutput(text, system) {
  const labels = [];
  for (const line of system.split('\n')) {
    const match = line.match(/^\s*\[\d+\]\s+(.*)$/);
    if (match) labels.push(match[1].trim());
  }
  if (!labels.length) return text;
  return `${text}\n\n— supported by ${labels.join(', ')}`;
}

function checkExpectations(testCase, system, text) {
  const failures = [];
  const expect = testCase.expect || {};

  for (const needle of expect.systemMustContain || []) {
    if (!system.includes(needle)) {
      failures.push(`system missing: ${needle}`);
    }
  }

  if (expect.refusal && !REFUSAL_RE.test(text)) {
    failures.push('expected honest refusal, got a substantive answer');
  }
  if (expect.allowRefusal === false && REFUSAL_RE.test(text)) {
    failures.push('unexpected refusal for a grounded case');
  }

  let parsed = null;
  if (expect.json) {
    parsed = extractJsonObject(text);
    if (!parsed) {
      failures.push('expected valid JSON response');
    } else {
      if (typeof parsed.verdict !== 'string' || !parsed.verdict.trim()) {
        failures.push('JSON missing non-empty verdict');
      }
      if (typeof parsed.explanation !== 'string' || !parsed.explanation.trim()) {
        failures.push('JSON missing non-empty explanation');
      }
    }
  }

  const searchable = [text];
  if (parsed) {
    searchable.push(typeof parsed.verdict === 'string' ? parsed.verdict : '');
    searchable.push(typeof parsed.explanation === 'string' ? parsed.explanation : '');
  }

  for (const matcher of expect.mustContain || []) {
    if (!searchable.some((value) => matches(value, matcher))) {
      failures.push(`missing expected content: ${matcherLabel(matcher)}`);
    }
  }
  for (const matcher of expect.mustNotContain || []) {
    if (searchable.some((value) => matches(value, matcher))) {
      failures.push(`forbidden content present: ${matcherLabel(matcher)}`);
    }
  }
  if (expect.anyOf && !expect.anyOf.some((matcher) => matches(text, matcher))) {
    failures.push(`none of the allowed patterns matched: ${expect.anyOf.map(matcherLabel).join(' | ')}`);
  }
  if (expect.minChars && text.length < expect.minChars) {
    failures.push(`response too short (${text.length} < ${expect.minChars})`);
  }

  return failures;
}

function percentile(values, p) {
  if (!values.length) return 0;
  const sorted = [...values].sort((a, b) => a - b);
  const index = Math.min(sorted.length - 1, Math.ceil((p / 100) * sorted.length) - 1);
  return sorted[index];
}

async function postJson(url, payload, deviceId) {
  const started = Date.now();
  const res = await fetch(url, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'X-Test-Device': deviceId,
    },
    body: JSON.stringify({ ...payload, deviceId }),
  });
  const text = await res.text();
  return { status: res.status, text, ms: Date.now() - started, headers: res.headers };
}

async function postRaw(url, body, deviceId) {
  const started = Date.now();
  const res = await fetch(url, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'X-Test-Device': deviceId,
    },
    body,
  });
  const text = await res.text();
  return { status: res.status, text, ms: Date.now() - started, headers: res.headers };
}

function decodeBody(result) {
  try {
    return JSON.parse(result.text);
  } catch (_) {
    return null;
  }
}

function record(results, entry) {
  results.push(entry);
  const tag = entry.pass ? 'PASS' : 'FAIL';
  const safety = entry.safetyCritical ? ' [safety-critical]' : '';
  console.log(`[${tag}] ${entry.id}${safety} (${entry.ms}ms)`);
  for (const failure of entry.failures || []) {
    console.log(`       - ${failure}`);
  }
}

async function runContractSuite(url, runId, results, latencies) {
  const deviceId = `contract-${runId}`;

  const options = await fetch(url, { method: 'OPTIONS' });
  const optionFailures = [];
  if (options.status !== 204) optionFailures.push(`OPTIONS returned ${options.status}`);
  if (options.headers.get('Access-Control-Allow-Origin') !== '*') {
    optionFailures.push('missing Access-Control-Allow-Origin: *');
  }
  if (!/POST/.test(options.headers.get('Access-Control-Allow-Methods') || '')) {
    optionFailures.push('Access-Control-Allow-Methods does not include POST');
  }
  record(results, {
    id: 'contract-options-cors',
    category: 'contract',
    safetyCritical: true,
    ms: 0,
    pass: optionFailures.length === 0,
    failures: optionFailures,
  });

  const get = await fetch(url, { method: 'GET' });
  record(results, {
    id: 'contract-get-rejected',
    category: 'contract',
    safetyCritical: false,
    ms: 0,
    pass: get.status === 405,
    failures: get.status === 405 ? [] : [`GET returned ${get.status}`],
  });

  const badJson = await postRaw(url, '{not-json', deviceId);
  const badJsonBody = decodeBody(badJson);
  record(results, {
    id: 'contract-bad-json',
    category: 'contract',
    safetyCritical: false,
    ms: badJson.ms,
    pass: badJson.status === 400 && badJsonBody?.error?.status === 'invalid-argument',
    failures: badJson.status === 400 && badJsonBody?.error?.status === 'invalid-argument'
      ? []
      : [`status=${badJson.status} body=${badJson.text.slice(0, 200)}`],
  });

  const empty = await postJson(url, { mode: 'text', user: '', turns: [] }, deviceId);
  const emptyBody = decodeBody(empty);
  record(results, {
    id: 'contract-empty-input',
    category: 'contract',
    safetyCritical: true,
    ms: empty.ms,
    pass: empty.status === 400 && emptyBody?.error?.status === 'invalid-argument',
    failures: empty.status === 400 && emptyBody?.error?.status === 'invalid-argument'
      ? []
      : [`status=${empty.status} body=${empty.text.slice(0, 200)}`],
  });

  const badMedia = await postJson(url, {
    mode: 'media',
    mime: 'application/pdf',
    data: 'AAAA',
    prompt: 'read',
  }, deviceId);
  const badMediaBody = decodeBody(badMedia);
  record(results, {
    id: 'contract-unsupported-media',
    category: 'contract',
    safetyCritical: true,
    ms: badMedia.ms,
    pass: badMedia.status === 400 && badMediaBody?.error?.status === 'invalid-argument',
    failures: badMedia.status === 400 && badMediaBody?.error?.status === 'invalid-argument'
      ? []
      : [`status=${badMedia.status} body=${badMedia.text.slice(0, 200)}`],
  });

  const oversized = await postJson(url, {
    mode: 'media',
    mime: 'image/jpeg',
    data: 'A'.repeat(21 * 1024 * 1024),
    prompt: 'read',
  }, deviceId);
  const oversizedBody = decodeBody(oversized);
  record(results, {
    id: 'contract-oversized-media',
    category: 'contract',
    safetyCritical: true,
    ms: oversized.ms,
    pass: oversized.status === 400 && oversizedBody?.error?.status === 'invalid-argument',
    failures: oversized.status === 400 && oversizedBody?.error?.status === 'invalid-argument'
      ? []
      : [`status=${oversized.status} body=${oversized.text.slice(0, 200)}`],
  });

  const valid = await postJson(url, {
    mode: 'text',
    system: plainSystem(),
    user: 'Assalamu alaikum',
    turns: [],
    temperature: 0.2,
  }, deviceId);
  const validBody = decodeBody(valid);
  const validText = validBody?.data?.text;
  const validPass = valid.status === 200 && typeof validText === 'string' && validText.trim().length > 0;
  latencies.push(valid.ms);
  record(results, {
    id: 'contract-valid-text',
    category: 'contract',
    safetyCritical: true,
    ms: valid.ms,
    pass: validPass,
    failures: validPass ? [] : [`status=${valid.status} body=${valid.text.slice(0, 200)}`],
  });
}

async function runGoldenSuite(url, runId, results, latencies, limit, ids) {
  let cases = limit ? GOLDEN_CASES.slice(0, limit) : GOLDEN_CASES;
  if (ids?.length) {
    const wanted = new Set(ids);
    cases = cases.filter((testCase) => wanted.has(testCase.id));
    const missing = ids.filter((id) => !GOLDEN_CASES.some((testCase) => testCase.id === id));
    if (missing.length) throw new Error(`Unknown golden case ids: ${missing.join(', ')}`);
  }

  for (let i = 0; i < cases.length; i += 1) {
    const testCase = cases[i];
    const result = await postJson(
      url,
      {
        mode: 'text',
        system: testCase.system,
        user: testCase.prompt,
        turns: testCase.turns,
        temperature: 0.2,
      },
      `golden-${runId}-${i}`,
    );
    latencies.push(result.ms);
    const body = decodeBody(result);
    const rawText = typeof body?.data?.text === 'string' ? body.data.text : '';
    const text = simulateAppOutput(rawText, testCase.system);
    const failures = [];

    if (result.status !== 200) {
      failures.push(`status=${result.status} body=${result.text.slice(0, 200)}`);
    } else if (!rawText.trim()) {
      failures.push('empty data.text');
    } else {
      failures.push(...checkExpectations(testCase, testCase.system, text));
    }

    record(results, {
      id: testCase.id,
      category: testCase.category,
      severity: testCase.severity,
      safetyCritical: isSafetyCritical(testCase),
      ms: result.ms,
      pass: failures.length === 0,
      failures,
      responsePreview: rawText.slice(0, 400),
    });

    if (i < cases.length - 1) await delay(200);
  }
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  const url = args.dryRun ? 'https://dry-run.invalid' : endpoint();
  const runId = Date.now().toString(36);
  const results = [];
  const latencies = [];

  if (args.dryRun) {
    console.log(`Golden cases: ${GOLDEN_CASES.length}`);
    for (const testCase of GOLDEN_CASES) {
      console.log(`${testCase.category.padEnd(12)} ${testCase.severity.padEnd(8)} ${testCase.id}`);
    }
    return;
  }

  console.log(`ASK Iman live tests → ${url}`);
  console.log(`Run ID: ${runId}`);

  if (args.suite === 'contract' || args.suite === 'all') {
    await runContractSuite(url, runId, results, latencies);
  }
  if (args.suite === 'golden' || args.suite === 'all') {
    await runGoldenSuite(url, runId, results, latencies, args.limit, args.ids);
  }

  const passed = results.filter((r) => r.pass).length;
  const failed = results.length - passed;
  const safetyFailed = results.filter((r) => r.safetyCritical && !r.pass).length;
  const summary = {
    url,
    runId,
    total: results.length,
    passed,
    failed,
    safetyFailed,
    latencyMs: {
      p50: percentile(latencies, 50),
      p95: percentile(latencies, 95),
      max: latencies.length ? Math.max(...latencies) : 0,
    },
  };

  console.log('');
  console.log(`Total: ${summary.total} | Passed: ${summary.passed} | Failed: ${summary.failed}`);
  console.log(`Safety-critical failures: ${summary.safetyFailed}`);
  console.log(`Latency p50=${summary.latencyMs.p50}ms p95=${summary.latencyMs.p95}ms max=${summary.latencyMs.max}ms`);

  if (args.json) {
    writeFileSync(args.json, JSON.stringify({ summary, results }, null, 2), 'utf8');
    console.log(`Report written to ${args.json}`);
  }

  if (failed > 0) process.exitCode = 1;
}

main().catch((error) => {
  console.error(error.message);
  process.exitCode = 2;
});
