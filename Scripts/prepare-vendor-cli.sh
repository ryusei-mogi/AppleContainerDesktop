#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTAINER_VERSION="${CONTAINER_VERSION:-0.12.1}"
REPO="${CONTAINER_REPO:-apple/container}"
ASSET="container-${CONTAINER_VERSION}-installer-signed.pkg"
VENDOR_DIR="$ROOT_DIR/Vendor/apple-container/$CONTAINER_VERSION"
PKG="$VENDOR_DIR/$ASSET"
EXPANDED="$VENDOR_DIR/expanded"
PAYLOAD="$EXPANDED/Payload"

mkdir -p "$VENDOR_DIR"

if [ ! -f "$PKG" ]; then
  if ! command -v gh >/dev/null 2>&1; then
    echo "GitHub CLI (gh) is required to download $ASSET from $REPO." >&2
    exit 1
  fi

  echo "Downloading $REPO release $CONTAINER_VERSION asset $ASSET"
  gh release download "$CONTAINER_VERSION" \
    --repo "$REPO" \
    --pattern "$ASSET" \
    --dir "$VENDOR_DIR" \
    --clobber
fi

echo "Verifying package signature"
pkgutil --check-signature "$PKG" >/dev/null

if [ ! -x "$PAYLOAD/bin/container" ]; then
  echo "Expanding $ASSET"
  rm -rf "$EXPANDED"
  pkgutil --expand-full "$PKG" "$EXPANDED"
fi

if [ ! -x "$PAYLOAD/bin/container" ]; then
  echo "Expected container executable was not found after expansion." >&2
  exit 1
fi

"$PAYLOAD/bin/container" --version
