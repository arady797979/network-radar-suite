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

export MGMT_IF="${MGMT_IF:-wlan0}"
export MON_IF="${MON_IF:-wlan1}"
if [[ -n "${RADAR_REPORT_ROOT:-}" ]]; then
  export RADAR_REPORT_ROOT
fi

unset _radar_user_config _radar_config
return 0
