#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="AppleContainerDesktop"
APP_DIR="$ROOT_DIR/Build/$APP_NAME.app"
EXECUTABLE="$ROOT_DIR/.build/release/$APP_NAME"
ICON="$ROOT_DIR/Assets/AppIcon.icns"
CONTAINER_VERSION="0.12.1"
CONTAINER_VENDOR_DIR="$ROOT_DIR/Vendor/apple-container/$CONTAINER_VERSION"
CONTAINER_EXPANDED="$CONTAINER_VENDOR_DIR/expanded"
CONTAINER_PAYLOAD="$CONTAINER_EXPANDED/Payload"

cd "$ROOT_DIR"
swift build -c release

if [ ! -f "$ICON" ]; then
  "$ROOT_DIR/Scripts/generate-app-icon.sh"
fi

if [ ! -x "$CONTAINER_PAYLOAD/bin/container" ]; then
  CONTAINER_VERSION="$CONTAINER_VERSION" "$ROOT_DIR/Scripts/prepare-vendor-cli.sh"
fi

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$EXECUTABLE" "$APP_DIR/Contents/MacOS/$APP_NAME"
cp "$ICON" "$APP_DIR/Contents/Resources/AppIcon.icns"
ditto "$CONTAINER_PAYLOAD" "$APP_DIR/Contents/Resources/container-cli"
chmod +x "$APP_DIR/Contents/Resources/container-cli/bin/container" || true
chmod +x "$APP_DIR/Contents/Resources/container-cli/bin/container-apiserver" || true
find "$APP_DIR/Contents/Resources/container-cli/libexec" -type f -path '*/bin/*' -exec chmod +x {} \; 2>/dev/null || true

/usr/libexec/PlistBuddy -c "Clear dict" "$APP_DIR/Contents/Info.plist" >/dev/null 2>&1 || true
/usr/libexec/PlistBuddy -c "Add :CFBundleName string $APP_NAME" "$APP_DIR/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Add :CFBundleDisplayName string Apple Container Desktop" "$APP_DIR/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string local.mogir.AppleContainerDesktop" "$APP_DIR/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Add :CFBundleVersion string 4" "$APP_DIR/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Add :CFBundleShortVersionString string 0.1.3" "$APP_DIR/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Add :CFBundleExecutable string $APP_NAME" "$APP_DIR/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon" "$APP_DIR/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Add :CFBundlePackageType string APPL" "$APP_DIR/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Add :LSMinimumSystemVersion string 14.0" "$APP_DIR/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Add :NSHighResolutionCapable bool true" "$APP_DIR/Contents/Info.plist"

codesign --force --deep --sign - "$APP_DIR" >/dev/null 2>&1 || true

echo "$APP_DIR"
