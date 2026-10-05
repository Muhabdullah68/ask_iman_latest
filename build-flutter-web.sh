#!/bin/bash
set -euo pipefail

echo "=== Building Flutter Web ==="

export PATH="$HOME/flutter-sdk/bin:$PATH"

if [ ! -x "$HOME/flutter-sdk/bin/flutter" ]; then
  echo "ERROR: Flutter SDK not found. Run install-flutter.sh first."
  exit 1
fi

if [[ ! -f ".env" ]]; then
  echo "ERROR: .env file not found. Copy .env.example to .env and set GEMINI_API_KEY."
  exit 1
fi

GEMINI_API_KEY="$(grep -E '^GEMINI_API_KEY=' .env | head -n1 | cut -d'=' -f2- | tr -d '"' | tr -d ' ')"

if [[ -z "$GEMINI_API_KEY" ]]; then
  echo "ERROR: GEMINI_API_KEY is empty in .env"
  exit 1
fi

# Optional: OpenRouter text fallback key. When present it is baked in as a
# --dart-define; when absent the fallback is simply disabled at runtime.
OPENROUTER_API_KEY="$(grep -E '^OPENROUTER_API_KEY=' .env | head -n1 | cut -d'=' -f2- | tr -d '"' | tr -d ' ' || true)"

echo "Step 1: flutter pub get"
flutter pub get

echo "Step 2: flutter clean (optional but recommended)"
flutter clean || true
flutter pub get

echo "Step 3: flutter build web --release"
flutter build web --release --web-renderer canvaskit --dart-define=GEMINI_API_KEY="$GEMINI_API_KEY" --dart-define=OPENROUTER_API_KEY="$OPENROUTER_API_KEY"

echo "=== Flutter Web build complete ==="
echo "Output directory: $(pwd)/build/web"
ls -la build/web/
