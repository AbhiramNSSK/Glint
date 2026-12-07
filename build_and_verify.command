#!/bin/bash
set -euo pipefail

# Locate ADOBERIVAL project directory
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
if [ -f "$SCRIPT_DIR/pubspec.yaml" ]; then
  PROJECT_DIR="$SCRIPT_DIR"
elif [ -f "$HOME/Desktop/ADOBERIVAL/pubspec.yaml" ]; then
  PROJECT_DIR="$HOME/Desktop/ADOBERIVAL"
else
  echo "ERROR: Could not find ADOBERIVAL/pubspec.yaml."
  echo "Place this file inside your ADOBERIVAL folder and double-click it again."
  exit 1
fi

cd "$PROJECT_DIR"
echo "=== ADOBERIVAL Full Build & Verification ($PROJECT_DIR) ==="

# 1. Promote latest Stage 5 router & Stage 4 CMakeLists if present
[ -f lib/app_stage5.dart ] && mv -f lib/app_stage5.dart lib/app.dart
[ -f native/CMakeLists_stage4.txt ] && mv -f native/CMakeLists_stage4.txt native/CMakeLists.txt

# 2. Compile unified C++17 native engine (Stages 2–4)
echo "[1/5] Compiling C++17 native engine..."
mkdir -p native/build
clang++ -std=c++17 -O3 -Wall -Wextra -Wno-unused-parameter -shared -fPIC \
  native/docsuite_native.cpp \
  native/docsuite_stage3.cpp \
  native/docsuite_stage4.cpp \
  -o native/build/libdocsuite_native.dylib
ls -lh native/build/libdocsuite_native.dylib

# 3. Verify Zero OCR / ML artifacts
echo "[2/5] Checking Zero OCR/ML gate..."
FORBIDDEN=$(find . -maxdepth 5 -type f \( -name "*.tflite" -o -name "*.onnx" -o -name "*.mlmodel" -o -name "*.traineddata" -o -path "*tessdata*" \) 2>/dev/null || true)
if [ -n "$FORBIDDEN" ]; then
  echo "GATE FAILED: Forbidden ML artifacts detected:"
  echo "$FORBIDDEN"
  exit 1
fi
echo "PASS: Zero OCR/ML artifacts."

# 4. Run Stages 1–5 Flutter test suite
echo "[3/5] Running Flutter tests (Stages 1–5)..."
flutter pub get
TEST_FILES=""
for f in test/stage1_test.dart test/stage2_test.dart test/stage3_test.dart test/stage4_test.dart test/stage5_test.dart; do
  [ -f "$f" ] && TEST_FILES="$TEST_FILES $f"
done
# shellcheck disable=SC2086
flutter test $TEST_FILES

# 5. Build arm64-v8a Release APK & enforce <28 MB gate
echo "[4/5] Building arm64-v8a Release APK..."
[ -d android ] || flutter create --platforms=android --org com.docsuite .
flutter build apk --release --target-platform android-arm64 --split-per-abi

APK="build/app/outputs/flutter-apk/app-arm64-v8a-release.apk"
SIZE_BYTES=$(stat -f%z "$APK")
MAX_BYTES=$((28 * 1024 * 1024))
SIZE_MB=$(awk "BEGIN {printf \"%.2f\", $SIZE_BYTES / (1024*1024)}")
echo "[5/5] APK Size: ${SIZE_MB} MB (limit: 28.00 MB)"
if [ "$SIZE_BYTES" -ge "$MAX_BYTES" ]; then
  echo "GATE FAILED: APK exceeds 28 MB limit."
  exit 1
fi

cp -f "$APK" "$HOME/Desktop/ADOBERIVAL-arm64-v8a.apk"
echo "SUCCESS! APK copied to: $HOME/Desktop/ADOBERIVAL-arm64-v8a.apk"
open -R "$HOME/Desktop/ADOBERIVAL-arm64-v8a.apk"
