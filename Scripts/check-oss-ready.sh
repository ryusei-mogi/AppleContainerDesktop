#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

required_files=(
  "README.md"
  "LICENSE"
  "NOTICE"
  "CONTRIBUTING.md"
  "SECURITY.md"
  "CODE_OF_CONDUCT.md"
  "SUPPORT.md"
  "CHANGELOG.md"
  "ROADMAP.md"
  "PUBLISHING.md"
  "docs/ARCHITECTURE.md"
  "docs/CLI_COVERAGE.md"
  "docs/INSTALL.md"
  "docs/QUICK_START.md"
  "docs/TROUBLESHOOTING.md"
  "docs/FAQ.md"
  "docs/PRIVACY.md"
  "docs/KNOWN_LIMITATIONS.md"
  "docs/SIGNING_AND_NOTARIZATION.md"
  "docs/RELEASE_PROCESS.md"
  ".editorconfig"
  "CODEOWNERS"
  ".github/dependabot.yml"
  ".github/ISSUE_TEMPLATE/bug_report.yml"
  ".github/ISSUE_TEMPLATE/feature_request.yml"
  ".github/PULL_REQUEST_TEMPLATE.md"
  ".github/workflows/ci.yml"
  ".github/workflows/release-artifact.yml"
  "Scripts/prepare-vendor-cli.sh"
  "Scripts/generate-app-icon.sh"
  "Scripts/generate-app-icon.swift"
  "Scripts/build-app.sh"
  "Scripts/release-zip.sh"
  "Scripts/smoke-gui-refresh.sh"
  "Assets/AppIcon.png"
  "Assets/AppIcon.icns"
)

for file in "${required_files[@]}"; do
  if [ ! -f "$file" ]; then
    echo "Missing required OSS file: $file" >&2
    exit 1
  fi
done

for script in Scripts/*.sh; do
  if [ ! -x "$script" ]; then
    echo "Script is not executable: $script" >&2
    exit 1
  fi
done

if find Vendor/apple-container -type f -name '*.pkg' -print -quit 2>/dev/null | grep -q .; then
  if ! git check-ignore -q Vendor/apple-container/*/*.pkg 2>/dev/null; then
    echo "Vendor package files exist but are not ignored by git." >&2
    exit 1
  fi
fi

if find Vendor/apple-container -type d -name expanded -print -quit 2>/dev/null | grep -q .; then
  if ! git check-ignore -q Vendor/apple-container/*/expanded/ 2>/dev/null; then
    echo "Expanded vendor payloads exist but are not ignored by git." >&2
    exit 1
  fi
fi

swift package dump-package >/dev/null
swift test

echo "OSS readiness checks passed."
