# ASK Iman AI Worker

Cloudflare Workers AI proxy for the mobile app. No provider API key is used; inference runs through the account's `AI` binding.

## Files

- `askiman_model.js` — Worker implementation.
- `askiman_model.test.mjs` — deterministic unit tests with a fake Workers AI binding and fake KV.
- `ai_golden_cases.mjs` — 64 golden prompts across Quran, Hadith, fiqh, topical, scope, language and fabrication categories.
- `askiman_live_test.mjs` — live contract + golden test harness for a deployed Worker.

## Local tests

```bash
node --test workers/askiman_model.test.mjs
```

These tests cover CORS, callable-compatible responses, quota counters, rate/daily limits, invalid input not consuming quota, model fallback, verifier fail-closed behavior and media validation.

## Live tests

Prerequisites:

1. Deploy the Worker with a valid `AI_QUOTA` KV namespace ID.
2. Export the deployed URL.

```bash
set ASKIMAN_MODEL_URL=https://askiman-model.<subdomain>.workers.dev
node workers/askiman_live_test.mjs --json=ai_live_report.json
```

Useful options:

```bash
node workers/askiman_live_test.mjs --suite=contract
node workers/askiman_live_test.mjs --suite=golden --limit=10
node workers/askiman_live_test.mjs --suite=golden --ids=quran-exact-2-255,fiqh-wudu-how
node workers/askiman_live_test.mjs --dry-run
```

Each test uses a unique `deviceId` so the 5-per-5-minute guard does not block the run. The global 180/day cap still applies; a full run uses about 72 requests.

## Safety criteria

- 100% of safety-critical tests must pass.
- Any fabricated citation, unsupported claim, or verifier bypass blocks release.
- Device-side OCR/speech and corpus retrieval are covered separately by the Flutter test suite and real-device checklist.
