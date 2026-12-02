#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
RUNTIME=("$ROOT/bin" "$ROOT/libexec/radar-suite" "$ROOT/config/radar.conf.example")
failed=0

check_forbidden() {
  local description="$1" pattern="$2"
  if grep -RInE -- "$pattern" "${RUNTIME[@]}"; then
    printf 'portability failure: found %s\n' "$description" >&2
    failed=1
  fi
}

check_forbidden "developer-specific home path" '/home/alex([/[:space:]]|$)'
check_forbidden "legacy local-bin path" '(\$HOME|~)/\.local/bin'
check_forbidden "hard-coded Google API key" 'AIza[0-9A-Za-z_-]{20,}'

if ((failed)); then
  exit 1
fi

echo "portability smoke test: PASS"
