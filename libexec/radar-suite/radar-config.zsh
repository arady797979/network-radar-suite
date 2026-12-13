# Shared configuration loader for Network Radar Suite launchers.
# This file is sourced by zsh launchers and intentionally has no shebang.

_radar_user_config="${XDG_CONFIG_HOME:-$HOME/.config}/radar-suite/radar.conf"
_radar_config=""

if [[ -n "${RADAR_CONFIG:-}" ]]; then
  _radar_config="$RADAR_CONFIG"
elif [[ -r "$_radar_user_config" ]]; then
  _radar_config="$_radar_user_config"
elif [[ -r /etc/radar-suite/radar.conf ]]; then
  _radar_config="/etc/radar-suite/radar.conf"
fi

if [[ -n "$_radar_config" ]]; then
  if [[ ! -r "$_radar_config" ]]; then
    print -u2 "radar: configuration is not readable: $_radar_config"
    return 1
  fi
  source "$_radar_config"
fi

_radar_autodetect_mgmt() {
  local dev=""
  if (( $+commands[ip] )); then
    dev="$(ip -4 route show default 2>/dev/null | awk '{for (i=1;i<=NF;i++) if ($i=="dev") {print $(i+1); exit}}')"
  fi
  if [[ -z "$dev" || ! -d "/sys/class/net/$dev" ]]; then
    dev="$(print -rl -- /sys/class/net/*(N:t) | grep -vx lo | head -n 1)"
  fi
  print -r -- "$dev"
}

_radar_autodetect_mon() {
  local mgmt="$1" iface
  for iface in /sys/class/net/*(N:t); do
    [[ -e "/sys/class/net/$iface/wireless" ]] || continue
    [[ "$iface" == "$mgmt" ]] && continue
    print -r -- "$iface"
    return 0
  done
}

# Interface names are host-specific (wlan0, wlp3s0, wlx..., enp...).
# Empty or unset values mean "detect": primary-route interface for MGMT_IF,
# first other wireless adapter for MON_IF.
if [[ -z "${MGMT_IF:-}" ]]; then
  MGMT_IF="$(_radar_autodetect_mgmt)"
fi
if [[ -z "${MON_IF:-}" ]]; then
  MON_IF="$(_radar_autodetect_mon "$MGMT_IF")"
fi
export MGMT_IF MON_IF
if [[ -n "${RADAR_REPORT_ROOT:-}" ]]; then
  export RADAR_REPORT_ROOT
fi

unset _radar_user_config _radar_config
unset -f _radar_autodetect_mgmt _radar_autodetect_mon
return 0
