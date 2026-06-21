#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="AppleContainerDesktop"
APP_DIR="$ROOT_DIR/Build/$APP_NAME.app"
WAIT_SECONDS="${SMOKE_WAIT_SECONDS:-10}"

if [ ! -x "$APP_DIR/Contents/MacOS/$APP_NAME" ]; then
  "$ROOT_DIR/Scripts/build-app.sh" >/dev/null
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/acd-smoke.XXXXXX")"
TRACE_LOG="$TMP_DIR/cli-trace.log"
APP_STDOUT="$TMP_DIR/app.stdout"
APP_STDERR="$TMP_DIR/app.stderr"
TEST_APP="$TMP_DIR/$APP_NAME.app"

cleanup() {
  if [ "${APP_PID:-}" ]; then
    kill "$APP_PID" >/dev/null 2>&1 || true
    wait "$APP_PID" >/dev/null 2>&1 || true
  fi
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

ditto "$APP_DIR" "$TEST_APP"
CLI_DIR="$TEST_APP/Contents/Resources/container-cli/bin"
mv "$CLI_DIR/container" "$CLI_DIR/container.real"

cat >"$CLI_DIR/container" <<'WRAPPER'
#!/usr/bin/env bash
set -euo pipefail

LOG_PATH="${APPLE_CONTAINER_DESKTOP_CLI_TRACE:?missing trace log path}"
line="$(printf '%s\t' "$(date '+%Y-%m-%dT%H:%M:%S%z')"; printf '%q ' "$0" "$@")"
printf '%s\n' "$line" >> "$LOG_PATH"

exec "$(dirname "$0")/container.real" "$@"
WRAPPER
chmod +x "$CLI_DIR/container"

APPLE_CONTAINER_DESKTOP_CLI_TRACE="$TRACE_LOG" \
  "$TEST_APP/Contents/MacOS/$APP_NAME" >"$APP_STDOUT" 2>"$APP_STDERR" &
APP_PID=$!
sleep "$WAIT_SECONDS"
kill "$APP_PID" >/dev/null 2>&1 || true
wait "$APP_PID" >/dev/null 2>&1 || true
APP_PID=""

if [ ! -s "$TRACE_LOG" ]; then
  echo "GUI smoke failed: no container CLI calls were recorded." >&2
  exit 1
fi

if [ -s "$APP_STDERR" ]; then
  echo "GUI smoke failed: app wrote to stderr." >&2
  sed -n '1,40p' "$APP_STDERR" >&2
  exit 1
fi

if grep -Eq '(^|[[:space:]])machine([[:space:]]|$)|container-machine|Plugin .*not found' "$TRACE_LOG"; then
  echo "GUI smoke failed: unavailable machine command/plugin was used." >&2
  sed -n '1,80p' "$TRACE_LOG" >&2
  exit 1
fi

if awk '
  /--format[[:space:]]+json/ && /--(quiet|verbose)/ { found = 1 }
  END { exit found ? 0 : 1 }
' "$TRACE_LOG"; then
  echo "GUI smoke failed: --format json was combined with --quiet or --verbose." >&2
  sed -n '1,80p' "$TRACE_LOG" >&2
  exit 1
fi

echo "GUI smoke checks passed."
echo "Recorded container CLI calls:"
awk -F '\t' '{ print $2 }' "$TRACE_LOG" | sed -n '1,40p'
