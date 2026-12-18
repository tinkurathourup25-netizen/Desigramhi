#!/usr/bin/env bash

set -Eeuo pipefail

echo "================================"
echo "       DESI AI APK BUILDER"
echo "================================"

# 1. Check required tools
for cmd in flutter unzip find; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "ERROR: $cmd is not installed"
    exit 1
  fi
done

# 2. Find Flutter project
PROJECT_DIR=""

if [[ -f "pubspec.yaml" ]]; then
  PROJECT_DIR="."
else
  ZIP_FILE="DESI-AI-Source-Root.zip"

  if [[ ! -f "$ZIP_FILE" ]]; then
    echo "ERROR: Source ZIP not found"
    exit 1
  fi

  mkdir -p .build_source
  unzip -oq "$ZIP_FILE" -d .build_source

  PUBSPEC=$(find .build_source -name pubspec.yaml \
    -not -path '*/.dart_tool/*' -print -quit)

  if [[ -z "$PUBSPEC" ]]; then
    echo "ERROR: pubspec.yaml missing in ZIP"
    exit 1
  fi

  PROJECT_DIR="$(dirname "$PUBSPEC")"
fi

cd "$PROJECT_DIR"

echo "Project: $PWD"

# 3. Verify Flutter files
if [[ ! -f "lib/main.dart" ]]; then
  echo "ERROR: lib/main.dart missing"
  exit 1
fi

# 4. Android platform
if [[ ! -d android ]]; then
  echo "Creating Android platform..."
  flutter create --platforms=android .
fi

# 5. Clean project
flutter clean

# 6. Install dependencies
flutter pub get

# 7. Analyze source
flutter analyze lib

# 8. Build APK
flutter build apk --release

# 9. Verify APK
APK="build/app/outputs/flutter-apk/app-release.apk"

if [[ ! -s "$APK" ]]; then
  echo "ERROR: APK was not generated"
  exit 1
fi

echo "================================"
echo "       BUILD SUCCESS"
echo "================================"

ls -lh "$APK"
sha256sum "$APK"

echo "APK LOCATION: $PWD/$APK"
