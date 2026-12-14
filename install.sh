#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

usage() {
  cat <<'EOF'
Usage: ./install.sh MODE [OPTIONS]

Modes:
  --user             Install a self-contained user runtime
  --system           Install apt-based Debian/Ubuntu packages and system configuration
  --all              Perform both user and system installation

Selection:
  --app NAME         Select package groups for an app; user runtime stays complete
  --minimal          Select only common package dependencies
  --wifi             Include the Wi-Fi package group
  --capture          Include the packet-capture package group

Options:
  --prefix DIR       User runtime prefix (default: ~/.local)
  --dry-run          Print actions without writing or installing packages
  --yes              Approve backed-up replacements and apt prompts
  --help             Show this help

With no selection flags, all application package groups are selected.
User mode always copies every command, regardless of package selection.
EOF
}

mode=""
prefix="${HOME}/.local"
dry_run=0
assume_yes=0
minimal=0
wifi=0
capture=0
declare -a apps=()

if (($# == 0)); then
  usage
  exit 2
fi

while (($#)); do
  case "$1" in
    --user|--system|--all)
      [[ -z "$mode" ]] || { printf 'install.sh: choose only one mode\n' >&2; exit 2; }
      mode="${1#--}"
      ;;
    --app)
      (($# >= 2)) || { printf 'install.sh: --app requires a name\n' >&2; exit 2; }
      apps+=("$2"); shift
      ;;
    --minimal) minimal=1 ;;
    --wifi) wifi=1 ;;
    --capture) capture=1 ;;
    --dry-run) dry_run=1 ;;
    --prefix)
      (($# >= 2)) || { printf 'install.sh: --prefix requires a directory\n' >&2; exit 2; }
      prefix="$2"; shift
      ;;
    --yes) assume_yes=1 ;;
    --help|-h) usage; exit 0 ;;
    *) printf 'install.sh: unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done
[[ -n "$mode" ]] || { printf 'install.sh: --user, --system, or --all is required\n' >&2; usage >&2; exit 2; }
[[ "$prefix" == /* ]] || prefix="$PWD/${prefix#./}"
[[ "$prefix" != *$'\n'* && "$prefix" != *$'\r'* ]] || {
  printf 'install.sh: --prefix must not contain a newline\n' >&2
  exit 2
}

declare -A valid_apps=([arp]=1 [device]=1 [dns]=1 [mgmt]=1 [miner]=1 [tcpdump]=1 [wifi]=1)
for app in "${apps[@]}"; do
  [[ -n "${valid_apps[$app]:-}" ]] || { printf 'install.sh: unknown app: %s\n' "$app" >&2; exit 2; }
done
if ((minimal && (${#apps[@]} > 0 || wifi || capture))); then
  printf 'install.sh: --minimal cannot be combined with --app, --wifi, or --capture\n' >&2
  exit 2
fi

say_action() {
  if ((dry_run)); then printf 'DRY-RUN: %s\n' "$*"; else printf '%s\n' "$*"; fi
}

declare -a owned=() new_owned=()
backup_root=""
backup_stamp=""
is_owned() {
  local candidate="$1" item
  for item in "${owned[@]}"; do [[ "$item" != "$candidate" ]] || return 0; done
  return 1
}
record_owned() {
  local candidate="$1" item
  for item in "${new_owned[@]}"; do [[ "$item" != "$candidate" ]] || return; done
  new_owned+=("$candidate")
}
confirm_replace() {
  local target="$1" answer
  ((dry_run)) && return 0
  ((assume_yes)) && return 0
  [[ -t 0 ]] || {
    printf 'install.sh: refusing to replace non-owned file noninteractively: %s (use --yes)\n' "$target" >&2
    return 1
  }
  printf 'Replace non-owned file %s? [y/N] ' "$target" >&2
  read -r answer
  [[ "$answer" == y || "$answer" == Y || "$answer" == yes || "$answer" == YES ]]
}

backup_non_owned() {
  local target="$1" relative backup
  relative="${target#/}"
  backup="$backup_root/$backup_stamp/$relative"
  say_action "backup $target to $backup"
  if ((!dry_run)); then
    mkdir -p -- "$(dirname -- "$backup")"
    cp -a -- "$target" "$backup"
  fi
}

install_copy() {
  local source="$1" target="$2" mode_bits="$3"
  if [[ -e "$target" || -L "$target" ]]; then
    if cmp -s -- "$source" "$target" && [[ ! -L "$target" ]]; then
      is_owned "$target" && record_owned "$target"
      return
    fi
    if ! is_owned "$target"; then
      confirm_replace "$target"
      backup_non_owned "$target"
    fi
  fi
  say_action "install $target"
  if ((!dry_run)); then
    mkdir -p -- "$(dirname -- "$target")"
    install -m "$mode_bits" -- "$source" "$target"
  fi
  record_owned "$target"
}

install_link() {
  local link_target="$1" target="$2"
  if [[ -L "$target" && "$(readlink -- "$target")" == "$link_target" ]]; then
    is_owned "$target" && record_owned "$target"
    return
  fi
  if [[ -e "$target" || -L "$target" ]]; then
    if ! is_owned "$target"; then
      confirm_replace "$target"
      backup_non_owned "$target"
    fi
  fi
  say_action "link $target -> $link_target"
  if ((!dry_run)); then
    mkdir -p -- "$(dirname -- "$target")"
    ln -sfn -- "$link_target" "$target"
  fi
  record_owned "$target"
}

install_desktop() {
  local source="$1" target="$2" radar_exec="$3" content="" line escaped
  local marker='@@''RADAR@@'
  escaped="${radar_exec//\\/\\\\}"
  escaped="${escaped//\"/\\\"}"
  escaped="${escaped//\$/\\\$}"
  escaped="${escaped//\`/\\\`}"
  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" == Exec="$marker"\ * ]]; then
      line="Exec=\"$escaped\" ${line#Exec="$marker" }"
    fi
    content+="$line"$'\n'
  done <"$source"
  [[ "$content" != *"$marker"* ]] || {
    printf 'install.sh: unresolved desktop placeholder in %s\n' "$source" >&2
    return 1
  }
  if [[ -e "$target" || -L "$target" ]]; then
    if [[ ! -L "$target" ]] && cmp -s -- <(printf '%s' "$content") "$target"; then
      is_owned "$target" && record_owned "$target"
      return
    fi
    if ! is_owned "$target"; then
      confirm_replace "$target"
      backup_non_owned "$target"
    fi
  fi
  say_action "install $target"
  if ((!dry_run)); then
    mkdir -p -- "$(dirname -- "$target")"
    printf '%s' "$content" >"$target"
    chmod 0644 "$target"
  fi
  record_owned "$target"
}

install_user() {
  local state_home="${XDG_STATE_HOME:-$HOME/.local/state}"
  local config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
  local data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
  local manifest="$state_home/radar-suite/install-manifest"
  local file name target

  backup_root="$state_home/radar-suite/backups"
  backup_stamp="$(date -u +%Y%m%dT%H%M%SZ)-$$"

  if [[ -r "$manifest" ]]; then
    mapfile -t owned <"$manifest"
  fi
  new_owned=()

  install_copy "$ROOT/bin/radar" "$prefix/bin/radar" 0755
  install_copy "$ROOT/bin/radar-doctor" "$prefix/bin/radar-doctor" 0755
  install_copy "$ROOT/bin/radar-help" "$prefix/bin/radar-help" 0755
  install_copy "$ROOT/completions/_radar" "$prefix/share/zsh/site-functions/_radar" 0644
  install_copy "$ROOT/VERSION" "$prefix/share/radar-suite/VERSION" 0644
  for file in "$ROOT"/libexec/radar-suite/*; do
    name="$(basename -- "$file")"
    target="$prefix/lib/radar-suite/$name"
    if [[ -x "$file" ]]; then
      install_copy "$file" "$target" 0755
      install_link "../lib/radar-suite/$name" "$prefix/bin/$name"
    else
      install_copy "$file" "$target" 0644
    fi
  done

  target="$config_home/radar-suite/radar.conf"
  if [[ ! -e "$target" ]]; then
    say_action "install unowned user config $target"
    if ((!dry_run)); then
      mkdir -p -- "$(dirname -- "$target")"
      install -m 0644 -- "$ROOT/config/radar.conf.example" "$target"
    fi
  else
    say_action "preserve existing config $target"
  fi

  for file in "$ROOT"/desktop/*.desktop.in; do
    name="$(basename -- "$file" .in)"
    install_desktop "$file" "$data_home/applications/$name" "$prefix/bin/radar"
  done

  say_action "write manifest $manifest"
  if ((!dry_run)); then
    mkdir -p -- "$(dirname -- "$manifest")"
    : >"$manifest"
    printf '%s\n' "${new_owned[@]}" >"$manifest"
  fi
}

declare -A groups=()
select_groups() {
  local app line app_name app_groups group
  if ((${#apps[@]} == 0 && minimal == 0 && wifi == 0 && capture == 0)); then
    while IFS='=' read -r app_name app_groups; do
      [[ -n "$app_name" && "$app_name" != \#* ]] || continue
      IFS=',' read -r -a split_groups <<<"$app_groups"
      for group in "${split_groups[@]}"; do groups["$group"]=1; done
    done <"$ROOT/packaging/apps.conf"
  else
    groups[common]=1
    for app in "${apps[@]}"; do
      line="$(grep -E "^${app}=" "$ROOT/packaging/apps.conf")"
      IFS=',' read -r -a split_groups <<<"${line#*=}"
      for group in "${split_groups[@]}"; do groups["$group"]=1; done
    done
    ((wifi == 0)) || groups[wifi]=1
    ((capture == 0)) || groups[capture]=1
  fi
}

root_run() {
  if ((EUID == 0)); then "$@"; else sudo "$@"; fi
}

install_system() {
  local os_id="" os_like="" group package config_target=/etc/radar-suite/radar.conf
  local system_manifest=/var/lib/radar-suite/install-manifest
  declare -a packages=() missing=()
  if [[ -r /etc/os-release ]]; then
    os_id="$(awk -F= '$1 == "ID" {gsub(/^["\047]|["\047]$/, "", $2); print $2; exit}' /etc/os-release)"
    os_like="$(awk -F= '$1 == "ID_LIKE" {gsub(/^["\047]|["\047]$/, "", $2); print $2; exit}' /etc/os-release)"
  fi
  printf '%s %s\n' "$os_id" "$os_like" | grep -qwE 'debian|kali|ubuntu|linuxmint' || {
    printf 'install.sh: system mode supports apt-based Debian, Ubuntu, Kali, and Linux Mint\n' >&2
    return 1
  }
  command -v apt-get >/dev/null 2>&1 && command -v dpkg-query >/dev/null 2>&1 || {
    printf 'install.sh: apt-get and dpkg-query are required for system mode\n' >&2
    return 1
  }
  select_groups
  for group in "${!groups[@]}"; do
    while IFS= read -r package; do
      [[ -n "$package" && "$package" != \#* ]] || continue
      packages+=("$package")
    done <"$ROOT/packaging/packages-$group.txt"
  done
  mapfile -t packages < <(printf '%s\n' "${packages[@]}" | sort -u)
  for package in "${packages[@]}"; do
    dpkg-query -W -f='${db:Status-Abbrev}\n' "$package" 2>/dev/null | grep -q '^ii ' || missing+=("$package")
  done
  if ((${#missing[@]})); then
    say_action "install packages: ${missing[*]}"
    if ((!dry_run)); then
      if ((assume_yes)); then root_run apt-get install -y -- "${missing[@]}"; else root_run apt-get install -- "${missing[@]}"; fi
    fi
  else
    printf 'All selected system packages are already installed.\n'
  fi

  if [[ ! -e "$config_target" ]]; then
    say_action "install $config_target"
    if ((!dry_run)); then
      root_run install -d -m 0755 /etc/radar-suite /var/lib/radar-suite
      root_run install -m 0644 "$ROOT/config/radar.conf.example" "$config_target"
      printf '%s\n' "$config_target" | root_run tee "$system_manifest" >/dev/null
    fi
  else
    printf 'Preserving existing system config %s\n' "$config_target"
  fi
  printf '%s\n' 'Radio system integration is not yet automated; NetworkManager, udev, and radio modes were not changed.'
}

case "$mode" in
  user) install_user ;;
  system) install_system ;;
  all) install_user; install_system ;;
esac
