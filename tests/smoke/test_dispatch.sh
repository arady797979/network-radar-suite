#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
RADAR="$ROOT/bin/radar"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/libexec" "$TMP/install/bin"
LOG="$TMP/calls.log"

make_fake() {
  local name="$1"
  cat >"$TMP/libexec/$name" <<'EOF'
#!/usr/bin/env bash
printf '%s|%s\n' "$(basename "$0")" "$*" >>"$RADAR_TEST_LOG"
exit "${RADAR_TEST_EXIT:-0}"
EOF
  chmod +x "$TMP/libexec/$name"
}

for app in arp-radar-app device-radar-app dns-radar-app mgmt-radar-app \
  miner-radar-app tcpdump-radar-app wifi-radar-app wifi-role; do
  make_fake "$app"
done

export RADAR_LIBEXEC="$TMP/libexec"
export RADAR_TEST_LOG="$LOG"

declare -A routes=(
  [arp]=arp-radar-app
  [device]=device-radar-app
  [dns]=dns-radar-app
  [mgmt]=mgmt-radar-app
  [miner]=miner-radar-app
  [tcpdump]=tcpdump-radar-app
  [wifi]=wifi-radar-app
)

for command in "${!routes[@]}"; do
  : >"$LOG"
  "$RADAR" "$command"
  [[ "$(<"$LOG")" == "${routes[$command]}|" ]]
done

: >"$LOG"
"$RADAR" status
[[ "$(<"$LOG")" == "wifi-role|status" ]]

: >"$LOG"
printf '1\n' | "$RADAR" menu >/dev/null
[[ "$(<"$LOG")" == "arp-radar-app|" ]]

set +e
RADAR_TEST_EXIT=37 "$RADAR" arp
status=$?
set -e
[[ $status -eq 37 ]] || {
  printf 'expected exit 37, got %s\n' "$status" >&2
  exit 1
}

"$RADAR" --help >"$TMP/help.out"
grep -q 'Network Radar Suite' "$TMP/help.out"
grep -q 'tcpdump' "$TMP/help.out"
grep -q 'radar-help' "$TMP/help.out"
"$RADAR" --version | grep -q '^radar 0\.3\.0$'
"$RADAR" version | grep -q '^radar 0\.3\.0$'

cp "$RADAR" "$TMP/install/bin/radar"
cat >"$TMP/install/bin/radar-doctor" <<'EOF'
#!/usr/bin/env bash
printf 'doctor\n' >>"$RADAR_TEST_LOG"
exit 23
EOF
chmod +x "$TMP/install/bin/radar" "$TMP/install/bin/radar-doctor"
set +e
"$TMP/install/bin/radar" doctor
status=$?
set -e
[[ $status -eq 23 ]]
[[ "$(<"$LOG")" == *doctor ]]

before="$(sha256sum "$ROOT/bin/radar" "$ROOT/VERSION")"
"$RADAR" --help >/dev/null
"$RADAR" --version >/dev/null
after="$(sha256sum "$ROOT/bin/radar" "$ROOT/VERSION")"
[[ "$before" == "$after" ]] || {
  echo "dispatcher mutated runtime files" >&2
  exit 1
}

echo "dispatch smoke test: PASS"
