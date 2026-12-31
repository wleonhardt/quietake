#!/usr/bin/env bash
# Every host check of AGENTS.md in one command, about a minute and a half.
# Flutter and Dart commands stay serial in the checkout; the Go and Python
# checks do not touch Flutter's state, so they run beside them.
#
#   tool/check.sh                      # everything
#   tool/check.sh test/vault_test.dart # format, analyze and only these host tests
#
# FLUTTER_HOME picks an SDK when the `flutter` on the path is another version.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ -n "${FLUTTER_HOME:-}" ]; then export PATH="$FLUTTER_HOME/bin:$PATH"; fi
WANTED=$(sed -n "s/^  FLUTTER_VERSION: '\(.*\)'$/\1/p" .github/workflows/ci.yml)
FOUND=$(flutter --version --machine | sed -n 's/.*"frameworkVersion": "\([^"]*\)".*/\1/p')
if [ "$FOUND" != "$WANTED" ]; then
  echo "Flutter $WANTED is required, found ${FOUND:-none}. Set FLUTTER_HOME." >&2
  exit 2
fi

LOGS=$(mktemp -d)
trap 'rm -rf "$LOGS"' EXIT
GO='' PY=''
if [ "$#" -eq 0 ]; then
  (cd recover && test -z "$(gofmt -l .)" && go vet ./... && go test ./...) >"$LOGS/go" 2>&1 &
  GO=$!
  python3 -m unittest discover -s tool -p '*_test.py' >"$LOGS/python" 2>&1 &
  PY=$!
fi

FAILED=0
step() {
  local name="$1"
  shift
  if "$@"; then echo "ok   $name"; else echo "FAIL $name"; FAILED=1; fi
}
# The default is half the cores; two stay free for the checks beside it.
CORES=$(getconf _NPROCESSORS_ONLN)
JOBS=$((CORES > 4 ? CORES - 2 : CORES))
step format dart format --output=none --set-exit-if-changed .
step analyze flutter analyze --no-pub
step tests flutter test --no-pub --reporter failures-only -j "$JOBS" "$@"
if [ -n "$GO" ]; then
  step interop dart run tool/check_interop.dart
  step recover wait "$GO"
  step tooling wait "$PY"
  if [ "$FAILED" -ne 0 ]; then cat "$LOGS/go" "$LOGS/python"; fi
fi
exit "$FAILED"
