#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"

remove_python_cache() {
  find "$ROOT" -type d -name __pycache__ -prune -exec rm -rf -- {} + 2>/dev/null || true
  find "$ROOT" -type f \( -name '*.pyc' -o -name '*.pyo' \) -delete
}

cleanup() {
  rm -rf -- "$TMP"
  remove_python_cache
}
trap cleanup EXIT

remove_python_cache

for command in bash zsh python3; do
  command -v "$command" >/dev/null 2>&1 || {
    printf 'tests: required validator not found: %s\n' "$command" >&2
    exit 1
  }
done

mapfile -d '' -t bash_files < <(
  find "$ROOT" -type f \( -name '*.sh' -o -path "$ROOT/bin/radar" \
    -o -path "$ROOT/bin/radar-doctor" -o -path "$ROOT/bin/radar-help" \
    -o -path "$ROOT/libexec/radar-suite/wifi-role" \
    -o -path "$ROOT/libexec/radar-suite/device-radar" \) -print0
)
bash -n "${bash_files[@]}"
printf 'bash syntax: PASS\n'

mapfile -d '' -t zsh_files < <(
  find "$ROOT/libexec/radar-suite" -type f \
    \( -name '*-radar-app' -o -name '*.zsh' \) -print0
)
zsh -n "${zsh_files[@]}"
zsh -n "$ROOT/completions/_radar"
printf 'zsh syntax: PASS\n'

python3 - "$ROOT" <<'PY'
from pathlib import Path
import sys

root = Path(sys.argv[1])
files = sorted(
    path
    for path in (root / "libexec" / "radar-suite").iterdir()
    if path.is_file() and path.read_bytes().startswith(b"#!/usr/bin/env python3")
)
if not files:
    raise SystemExit("python compile: no Python engines found")
for path in files:
    compile(path.read_bytes(), str(path), "exec")
print("python compile: PASS")
PY

"$ROOT/tests/smoke/test_dispatch.sh"
"$ROOT/tests/smoke/test_portability.sh"
"$ROOT/tests/installer/test_install.sh"

"$ROOT/bin/radar-doctor" --help | grep -Fq 'Usage: radar-doctor'
set +e
"$ROOT/bin/radar-doctor" --json >"$TMP/doctor.json"
doctor_status=$?
set -e
[[ $doctor_status -eq 0 || $doctor_status -eq 1 ]]
python3 - "$TMP/doctor.json" <<'PY'
import json
from pathlib import Path
import sys

data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
assert isinstance(data["usable"], bool)
assert isinstance(data["failures"], int)
assert isinstance(data["checks"], list)
assert data["checks"]
for check in data["checks"]:
    assert set(check) == {"status", "name", "message"}
print("doctor interface: PASS")
PY

desktop_marker='@@''RADAR@@'
for template in "$ROOT"/desktop/*.desktop.in; do
  grep -Fqx '[Desktop Entry]' "$template"
  for key in Type Name Comment Exec Icon Terminal Categories; do
    grep -Eq "^${key}=.+" "$template" || {
      printf 'desktop template missing %s: %s\n' "$key" "$template" >&2
      exit 1
    }
  done
  [[ "$(grep -Fc "$desktop_marker" "$template")" -eq 1 ]]
  grep -Eq "^Exec=${desktop_marker} hub$" "$template"
  grep -Fqx 'Terminal=false' "$template"
  if command -v desktop-file-validate >/dev/null 2>&1; then
    rendered="$TMP/$(basename -- "$template" .in)"
    sed "s#${desktop_marker}#/usr/bin/true#" "$template" >"$rendered"
    desktop-file-validate "$rendered"
  fi
done
printf 'desktop templates: PASS\n'

declare -A known_groups=()
for manifest in "$ROOT"/packaging/packages-*.txt; do
  group="$(basename -- "$manifest")"
  group="${group#packages-}"
  known_groups["${group%.txt}"]=1
  while IFS= read -r package || [[ -n "$package" ]]; do
    [[ -z "$package" || "$package" == \#* ]] && continue
    [[ "$package" =~ ^[a-z0-9][a-z0-9+.-]*$ ]] || {
      printf 'invalid package name in %s: %s\n' "$manifest" "$package" >&2
      exit 1
    }
  done <"$manifest"
done

declare -A known_apps=()
while IFS='=' read -r app group_list || [[ -n "$app$group_list" ]]; do
  [[ -z "$app" || "$app" == \#* ]] && continue
  [[ "$app" =~ ^[a-z0-9-]+$ && -n "$group_list" ]]
  [[ -z "${known_apps[$app]:-}" ]] || {
    printf 'duplicate app manifest entry: %s\n' "$app" >&2
    exit 1
  }
  known_apps["$app"]=1
  IFS=',' read -r -a groups <<<"$group_list"
  for group in "${groups[@]}"; do
    [[ -n "${known_groups[$group]:-}" ]] || {
      printf 'unknown package group for %s: %s\n' "$app" "$group" >&2
      exit 1
    }
  done
done <"$ROOT/packaging/apps.conf"
for app in arp device dns mgmt miner tcpdump wifi; do
  [[ -n "${known_apps[$app]:-}" ]] || {
    printf 'missing app manifest entry: %s\n' "$app" >&2
    exit 1
  }
done
printf 'package manifests: PASS\n'

"$ROOT/tests/security/test_repository_hygiene.sh"

if find "$ROOT" \( -type d -name __pycache__ -o -type f \( -name '*.pyc' -o -name '*.pyo' \) \) \
  -print -quit | grep -q .; then
  printf 'tests: generated Python cache remains in the repository\n' >&2
  exit 1
fi

printf 'all hardware-free checks: PASS\n'
