#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: ./uninstall.sh MODE [OPTIONS]

Modes:
  --user             Remove the user installation
  --system           Remove manifest-owned system configuration
  --all              Perform both removals

Options:
  --dry-run          Print removals without writing
  --yes              Skip the confirmation prompt
  --help             Show this help

Only paths recorded in installation manifests are removed. Reports and
pre-existing configuration are never removed.
EOF
}

mode=""
dry_run=0
assume_yes=0
if (($# == 0)); then usage; exit 2; fi
while (($#)); do
  case "$1" in
    --user|--system|--all)
      [[ -z "$mode" ]] || { printf 'uninstall.sh: choose only one mode\n' >&2; exit 2; }
      mode="${1#--}"
      ;;
    --dry-run) dry_run=1 ;;
    --yes) assume_yes=1 ;;
    --help|-h|help) usage; exit 0 ;;
    *) printf 'uninstall.sh: unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done
[[ -n "$mode" ]] || { printf 'uninstall.sh: a mode is required\n' >&2; usage >&2; exit 2; }

if ((!assume_yes && !dry_run)); then
  [[ -t 0 ]] || { printf 'uninstall.sh: confirmation required in noninteractive mode (use --yes)\n' >&2; exit 1; }
  printf 'Remove manifest-owned %s installation paths? [y/N] ' "$mode" >&2
  read -r answer
  [[ "$answer" == y || "$answer" == Y || "$answer" == yes || "$answer" == YES ]] || exit 1
fi

remove_path() {
  local path="$1"
  if ((dry_run)); then
    printf 'DRY-RUN: remove %s\n' "$path"
  else
    rm -f -- "$path"
  fi
}

prune_dir() {
  local dir="$1"
  if ((dry_run)); then
    printf 'DRY-RUN: prune empty directory %s\n' "$dir"
  else
    rmdir --ignore-fail-on-non-empty -- "$dir" 2>/dev/null || true
  fi
}

uninstall_user() {
  local state_home="${XDG_STATE_HOME:-$HOME/.local/state}"
  local config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
  local protected_config="$config_home/radar-suite/radar.conf"
  local manifest="$state_home/radar-suite/install-manifest"
  local path dir
  declare -a paths=() dirs=()
  if [[ ! -r "$manifest" ]]; then
    printf 'No readable user install manifest at %s; nothing removed.\n' "$manifest"
    return
  fi
  mapfile -t paths <"$manifest"
  for path in "${paths[@]}"; do
    [[ -n "$path" && "$path" = /* ]] || continue
    if [[ "$path" == "$protected_config" ]]; then
      printf 'Preserving user config %s\n' "$path"
      continue
    fi
    remove_path "$path"
    dir="$(dirname -- "$path")"
    dirs+=("$dir")
  done
  remove_path "$manifest"
  dirs+=("$(dirname -- "$manifest")")
  mapfile -t dirs < <(printf '%s\n' "${dirs[@]}" | awk 'NF' | sort -r -u)
  for dir in "${dirs[@]}"; do prune_dir "$dir"; done
}

root_run() {
  if ((EUID == 0)); then "$@"; else sudo "$@"; fi
}

uninstall_system() {
  local manifest=/var/lib/radar-suite/install-manifest path
  declare -a paths=()
  if [[ ! -r "$manifest" ]]; then
    printf 'No readable system install manifest at %s; nothing removed.\n' "$manifest"
    return
  fi
  mapfile -t paths <"$manifest"
  for path in "${paths[@]}"; do
    [[ -n "$path" && "$path" = /* ]] || continue
    if ((dry_run)); then printf 'DRY-RUN: remove %s\n' "$path"; else root_run rm -f -- "$path"; fi
  done
  if ((dry_run)); then
    printf 'DRY-RUN: remove %s\n' "$manifest"
    printf 'DRY-RUN: prune empty system-owned directories\n'
  else
    root_run rm -f -- "$manifest"
    root_run rmdir --ignore-fail-on-non-empty /etc/radar-suite /var/lib/radar-suite 2>/dev/null || true
  fi
  printf '%s\n' 'System packages were not removed.'
}

case "$mode" in
  user) uninstall_user ;;
  system) uninstall_system ;;
  all) uninstall_user; uninstall_system ;;
esac
