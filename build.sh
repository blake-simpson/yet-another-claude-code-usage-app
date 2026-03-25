#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="ClaudeUsage"
APP_BUNDLE="${SCRIPT_DIR}/${APP_NAME}.app"
CONTENTS_DIR="${APP_BUNDLE}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"

echo "Building ${APP_NAME} in release mode..."
swift build -c release

BIN_PATH=$(swift build -c release --show-bin-path)
BINARY="${BIN_PATH}/${APP_NAME}"

if [ ! -f "${BINARY}" ]; then
    echo "Error: Binary not found at ${BINARY}"
    exit 1
fi

echo "Creating app bundle at ${APP_BUNDLE}..."
rm -rf "${APP_BUNDLE}"
mkdir -p "${MACOS_DIR}"
mkdir -p "${CONTENTS_DIR}/Resources"

cp "${BINARY}" "${MACOS_DIR}/${APP_NAME}"
cp "${SCRIPT_DIR}/Info.plist" "${CONTENTS_DIR}/Info.plist"
cp "${SCRIPT_DIR}/AppIcon.icns" "${CONTENTS_DIR}/Resources/AppIcon.icns"

echo "Ad-hoc code signing..."
codesign --force --sign - "${APP_BUNDLE}"

echo ""
echo "Build complete: ${APP_BUNDLE}"
echo "Run with: open ${APP_BUNDLE}"
