#!/bin/bash
set -euo pipefail

echo "=== Building Flutter Web ==="

export PATH="$HOME/flutter-sdk/bin:$PATH"

if [ ! -x "$HOME/flutter-sdk/bin/flutter" ]; then
  echo "ERROR: Flutter SDK not found. Run install-flutter.sh first."
  exit 1
fi

# No provider keys are baked into the build. Model credentials are stored as
# Firebase secrets and used only by the askImanModel Cloud Function.

echo "Step 1: flutter pub get"
flutter pub get

echo "Step 2: flutter clean (optional but recommended)"
flutter clean || true
flutter pub get

echo "Step 3: flutter build web --release"
flutter build web --release

echo "Step 4: split hadith corpus into small pages for the website"
node tools/split_hadith.js build/web/hadith

echo "Step 4b: split the verified Quran text into one file per surah"
node tools/split_quran.js build/web/quran-text

echo "Step 5: 404 page (the app itself, served with a real 404 status)"
cp build/web/index.html build/web/404.html

echo "=== Flutter Web build complete ==="
echo "Output directory: $(pwd)/build/web"
ls -la build/web/
