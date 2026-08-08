#!/usr/bin/env bash
# Shared renderer for the xmrig-idle systemd unit.
# Sourced by install_service.sh and the bats tests.
#
# WHY NOT sed replacement: sed "s|__X__|$replacement|g" cannot carry literal
# newlines or backslashes inside the replacement text. A multi-line ENV_VARS
# (any graphical session with 2+ display vars) aborts with "s' not terminated",
# and backslashes in values (e.g. C:\... paths) are re-interpreted by sed as
# control sequences. This renderer builds the unit with printf/awk instead.

# render_unit <display> <xauthority> <wayland_display> <project_dir>  ->  stdout unit
render_unit() {
  local display="$1" xauthority="$2" wayland_display="$3" project_dir="$4"

  # Line template for one Environment= entry.
  local env_lines=""
  [[ -n "$display" ]]         && env_lines+=$'Environment=DISPLAY='"$display"$'\n'
  [[ -n "$xauthority" ]]      && env_lines+=$'Environment=XAUTHORITY='"$xauthority"$'\n'
  [[ -n "$wayland_display" ]] && env_lines+=$'Environment=WAYLAND_DISPLAY='"$wayland_display"$'\n'

  printf '[Unit]\n'
  printf 'Description=Monero XMRig idle monitor (pause/resume miner)\n'
  printf 'After=network-online.target\n'
  printf 'Wants=network-online.target\n'
  printf '\n'
  printf '[Service]\n'
  printf 'Type=simple\n'
  printf '%s' "$env_lines"          # may be empty -> no Environment= lines
  printf 'Environment=PROJECT_DIR=%s\n' "$project_dir"
  printf 'ExecStart=/usr/bin/python3 %s/scripts/linux/idle_monitor.py\n' "$project_dir"
  printf 'Restart=always\n'
  printf 'RestartSec=5\n'
  printf '\n'
  printf '[Install]\n'
  printf 'WantedBy=default.target\n'
}