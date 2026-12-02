#!/usr/bin/env bash
# Usage:
#   tool/run.sh <device-id>    # flutter run on device
#   tool/run.sh --build        # flutter build appbundle --release
#   tool/run.sh --apk          # flutter build apk --release
#
# No API keys are passed to the app. Model calls are routed through the
# askImanModel Firebase callable; its key is a Firebase secret.
set -euo pipefail

case "${1:-}" in
  --build) flutter build appbundle --release ;;
  --apk)   flutter build apk --release ;;
  *)       flutter run -d "${1:-}" ;;
esac
