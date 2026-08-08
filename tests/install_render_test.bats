#!/usr/bin/env bats
# Tests for the systemd unit-file renderer used by scripts/linux/install_service.sh
#
# These exercise the pure rendering function (no systemctl/docker side effects).
# Reason: the installer's rendering step corrupted unit files for ANY graphical
# session with 2+ environment variables, and for any path containing backslashes.

load render_lib
load ../scripts/linux/render.sh

@test "single display var renders one Environment= line" {
  run render_unit ":0" "" "" "/home/lissandro/monero-docker-mining"
  assert_success
  assert_output_contains "Environment=DISPLAY=:0"
  assert_output_contains "Environment=PROJECT_DIR=/home/lissandro/monero-docker-mining"
}

@test "two env vars render two distinct Environment= lines" {
  run render_unit ":0" "/home/user/.Xauthority" "" "/home/user/monero"
  assert_success
  assert_output_contains "Environment=DISPLAY=:0"
  assert_output_contains "Environment=XAUTHORITY=/home/user/.Xauthority"
}

@test "wayland-only session renders without leading blank line" {
  run render_unit "" "" "wayland-0" "/home/user/monero"
  assert_success
  assert_output_contains 'Environment=WAYLAND_DISPLAY=wayland-0'
  # No blank line immediately after [Service]/Type=simple — env block starts right away
  refute_output_contains $'\nType=simple\n\nEnvironment='
}

@test "session with no display vars renders a unit with no Environment= entries" {
  run render_unit "" "" "" "/home/user/monero"
  assert_success
  refute_output_contains 'Environment=DISPLAY'
  refute_output_contains 'Environment=WAYLAND'
  refute_output_contains 'Environment=XAUTHORITY'
  # PROJECT_DIR line is the only Environment= and is present
  assert_output_contains 'Environment=PROJECT_DIR=/home/user/monero'
}