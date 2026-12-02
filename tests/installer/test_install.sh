#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

export HOME="$TMP/home"
export XDG_CONFIG_HOME="$TMP/config"
export XDG_DATA_HOME="$TMP/data"
export XDG_STATE_HOME="$TMP/state"
PREFIX="$TMP/prefix"
mkdir -p "$HOME"

set +e
"$ROOT/install.sh" >"$TMP/no-args.out" 2>&1
status=$?
set -e
[[ $status -eq 2 ]]
[[ "$(find "$HOME" -mindepth 1 -print -quit)" == "" ]]

"$ROOT/install.sh" --user --prefix "$PREFIX" --dry-run >"$TMP/dry-run.out"
[[ "$(find "$HOME" -mindepth 1 -print -quit)" == "" ]]
[[ ! -e "$PREFIX" && ! -e "$XDG_CONFIG_HOME" && ! -e "$XDG_STATE_HOME" ]]

mkdir -p "$XDG_CONFIG_HOME/radar-suite"
printf 'MGMT_IF=preserved0\n' >"$XDG_CONFIG_HOME/radar-suite/radar.conf"
mkdir -p "$PREFIX/bin"
printf 'original conflicting radar\n' >"$PREFIX/bin/radar"

conflict_before="$(sha256sum "$PREFIX/bin/radar")"
"$ROOT/install.sh" --user --prefix "$PREFIX" --dry-run --yes >"$TMP/conflict-dry-run.out"
grep -q 'DRY-RUN: backup .*prefix/bin/radar' "$TMP/conflict-dry-run.out"
[[ "$conflict_before" == "$(sha256sum "$PREFIX/bin/radar")" ]]
[[ ! -e "$XDG_STATE_HOME/radar-suite/backups" ]]

"$ROOT/install.sh" --user --prefix "$PREFIX" --yes
[[ -x "$PREFIX/bin/radar" ]]
[[ -x "$PREFIX/bin/radar-doctor" ]]
PATH="$PREFIX/bin:$PATH" command -v radar >/dev/null
PATH="$PREFIX/bin:$PATH" command -v radar-doctor >/dev/null
PATH="$PREFIX/bin:$PATH" radar --help >/dev/null
PATH="$PREFIX/bin:$PATH" radar-doctor --help >/dev/null
[[ -L "$PREFIX/bin/arp-radar" ]]
[[ -L "$PREFIX/bin/arp-radar-app" ]]
[[ -L "$PREFIX/bin/wifi-role" ]]
[[ "$(readlink "$PREFIX/bin/arp-radar")" == ../lib/radar-suite/arp-radar ]]
[[ "$(<"$XDG_CONFIG_HOME/radar-suite/radar.conf")" == MGMT_IF=preserved0 ]]
[[ -f "$XDG_DATA_HOME/applications/network-radar-suite-wifi.desktop" ]]
grep -Fqx "Exec=\"$PREFIX/bin/radar\" wifi" \
  "$XDG_DATA_HOME/applications/network-radar-suite-wifi.desktop"
desktop_marker='@@''RADAR@@'
! grep -Fq "$desktop_marker" "$XDG_DATA_HOME/applications/network-radar-suite-wifi.desktop"
! grep -Eq 'Exec=.*(\$\{|`)' "$XDG_DATA_HOME/applications/network-radar-suite-wifi.desktop"
[[ -f "$XDG_STATE_HOME/radar-suite/install-manifest" ]]
! grep -Fqx "$XDG_CONFIG_HOME/radar-suite/radar.conf" \
  "$XDG_STATE_HOME/radar-suite/install-manifest"
backup_file="$(find "$XDG_STATE_HOME/radar-suite/backups" -type f -name radar -print -quit)"
[[ -n "$backup_file" ]]
[[ "$(<"$backup_file")" == "original conflicting radar" ]]

first_manifest="$(sha256sum "$XDG_STATE_HOME/radar-suite/install-manifest")"
"$ROOT/install.sh" --user --prefix "$PREFIX" --yes
second_manifest="$(sha256sum "$XDG_STATE_HOME/radar-suite/install-manifest")"
[[ "$first_manifest" == "$second_manifest" ]]

cat >"$PREFIX/lib/radar-suite/arp-radar-app" <<'EOF'
#!/usr/bin/env bash
printf 'installed runtime\n'
EOF
chmod +x "$PREFIX/lib/radar-suite/arp-radar-app"
[[ "$(PATH="$PREFIX/bin:$PATH" radar arp)" == "installed runtime" ]]

mkdir -p "$HOME/arp-reports"
printf 'keep me\n' >"$HOME/arp-reports/report.txt"
"$ROOT/uninstall.sh" --user --dry-run --yes >/dev/null
[[ -x "$PREFIX/bin/radar" ]]
"$ROOT/uninstall.sh" --user --yes
[[ ! -e "$PREFIX/bin/radar" ]]
[[ ! -e "$PREFIX/lib/radar-suite/arp-radar" ]]
[[ -f "$XDG_CONFIG_HOME/radar-suite/radar.conf" ]]
[[ "$(<"$HOME/arp-reports/report.txt")" == "keep me" ]]
[[ "$(<"$backup_file")" == "original conflicting radar" ]]

export HOME="$TMP/home-created-config"
export XDG_CONFIG_HOME="$TMP/config-created"
export XDG_DATA_HOME="$TMP/data-created"
export XDG_STATE_HOME="$TMP/state-created"
PREFIX="$TMP/prefix-created"
mkdir -p "$HOME"

"$ROOT/install.sh" --user --prefix "$PREFIX" --yes >/dev/null
created_config="$XDG_CONFIG_HOME/radar-suite/radar.conf"
[[ -f "$created_config" ]]
! grep -Fqx "$created_config" "$XDG_STATE_HOME/radar-suite/install-manifest"
printf 'MGMT_IF=user-modified0\n' >"$created_config"
"$ROOT/uninstall.sh" --user --yes >/dev/null
[[ -f "$created_config" ]]
[[ "$(<"$created_config")" == MGMT_IF=user-modified0 ]]
[[ ! -e "$PREFIX/bin/radar" ]]

echo "installer test: PASS"
