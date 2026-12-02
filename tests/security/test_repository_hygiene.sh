#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
failed=0
declare -a files=()

if git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  mapfile -d '' -t relative_files < <(git -C "$ROOT" ls-files -z)
  for file in "${relative_files[@]}"; do
    files+=("$ROOT/$file")
  done
else
  mapfile -d '' -t files < <(
    find "$ROOT" -path "$ROOT/.git" -prune -o -type f -print0
  )
fi

report_matches() {
  local description="$1" pattern="$2"
  local output
  output="$(grep -IEn -- "$pattern" "${files[@]}" 2>/dev/null || true)"
  if [[ -n "$output" ]]; then
    printf 'repository hygiene failure: %s\n%s\n' "$description" "$output" >&2
    failed=1
  fi
}

private_header='-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----'
github_prefix='g''h[pousr]_'
github_fine_grained='github_''pat_'
aws_prefix='A''(KIA|SIA)'
google_prefix='A''Iza'
developer_home='/home/''alex([/[:space:]]|$)'
desktop_marker='@@''RADAR@@'

report_matches "private key material" "$private_header"
report_matches "GitHub token" "${github_prefix}[A-Za-z0-9]{36,}"
report_matches "GitHub fine-grained token" "${github_fine_grained}[A-Za-z0-9_]{40,}"
report_matches "AWS access key" "${aws_prefix}[A-Z0-9]{16}"
report_matches "Google API key" "${google_prefix}[A-Za-z0-9_-]{35}"
report_matches "developer-specific home path" "$developer_home"

for file in "${files[@]}"; do
  [[ "$file" == "$ROOT"/desktop/*.desktop.in ]] && continue
  if grep -IFn -- "$desktop_marker" "$file" >/dev/null 2>&1; then
    printf 'repository hygiene failure: unresolved desktop placeholder in %s\n' \
      "${file#"$ROOT"/}" >&2
    failed=1
  fi
done

while IFS= read -r -d '' artifact; do
  printf 'repository hygiene failure: generated artifact: %s\n' \
    "${artifact#"$ROOT"/}" >&2
  failed=1
done < <(
  find "$ROOT" -path "$ROOT/.git" -prune -o \
    \( -type d \( -name report -o -name reports -o -name '*-reports' \
      -o -name capture -o -name captures -o -name '*-captures' -o -name cache \
      -o -name __pycache__ -o -name .pytest_cache -o -name .mypy_cache \
      -o -name .ruff_cache -o -name .cache \) \
    -o -type f \( -name '*.pcap' -o -name '*.pcapng' -o -name '*.pyc' \
      -o -name '*.pyo' -o -name '*.log' -o -name '*.sqlite' \
      -o -name '*.sqlite3' -o -name '*.db' \) \) -print0
)

((failed == 0)) || exit 1
printf 'repository hygiene: PASS\n'
