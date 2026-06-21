#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="AppleContainerDesktop"
VERSION="${VERSION:-0.1.2}"
APP_DIR="$ROOT_DIR/Build/$APP_NAME.app"
ZIP_PATH="$ROOT_DIR/Build/$APP_NAME-$VERSION.zip"

"$ROOT_DIR/Scripts/build-app.sh"

rm -f "$ZIP_PATH"
cd "$ROOT_DIR/Build"
ditto -c -k --keepParent "$APP_NAME.app" "$ZIP_PATH"

echo "$ZIP_PATH"
