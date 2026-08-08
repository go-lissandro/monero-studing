#!/usr/bin/env bash
# Installs the idle monitor as a systemd *user* service.
# Usage: ./install_service.sh   (run from your graphical session)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="${PROJECT_DIR:-$(cd "$SCRIPT_DIR/../.." && pwd)}"
TEMPLATE="$SCRIPT_DIR/xmrig-idle.service"
UNIT="$HOME/.config/systemd/user/xmrig-idle.service"

command -v python3  >/dev/null || { echo "ERROR: python3 not found";       exit 1; }
command -v docker   >/dev/null || { echo "ERROR: docker not found";         exit 1; }
command -v systemctl >/dev/null || { echo "ERROR: systemd not found";       exit 1; }
[ -f "$PROJECT_DIR/.env" ] || { echo "ERROR: $PROJECT_DIR/.env missing — cp .env.example .env first"; exit 1; }

if ! command -v xprintidle >/dev/null 2>&1; then
    echo "WARNING: xprintidle not found (X11 idle detection)."
    echo "  Debian/Ubuntu: sudo apt install xprintidle"
    echo "  Fedora:        sudo dnf install xprintidle"
    echo "  Arch:          sudo pacman -S xprintidle"
    echo "  GNOME Wayland is detected automatically (no package needed)."
fi

# Carry the graphical session's display vars into the user unit
ENV_VARS=""
[ -n "${DISPLAY:-}" ]        && ENV_VARS="Environment=DISPLAY=$DISPLAY"
[ -n "${XAUTHORITY:-}" ]     && ENV_VARS="$ENV_VARS
Environment=XAUTHORITY=$XAUTHORITY"
[ -n "${WAYLAND_DISPLAY:-}" ] && ENV_VARS="$ENV_VARS
Environment=WAYLAND_DISPLAY=$WAYLAND_DISPLAY"

mkdir -p "$HOME/.config/systemd/user"
# Escape sed replacement strings (protect against &, |, \, newline in paths)
escaped_project_dir=$(printf '%s\n' "$PROJECT_DIR" | sed 's/[&|\\]/\\&/g')
escaped_env_vars=$(printf '%s\n' "$ENV_VARS" | sed 's/[&|\\]/\\&/g')
sed -e "s|__PROJECT_DIR__|$escaped_project_dir|g" \
    -e "s|__ENV_VARS__|$escaped_env_vars|g" \
    "$TEMPLATE" > "$UNIT"

systemctl --user daemon-reload
systemctl --user enable --now xmrig-idle.service

echo "Installed. Commands:"
echo "  systemctl --user status xmrig-idle    # status"
echo "  systemctl --user restart xmrig-idle   # restart (e.g. after .env change)"
echo "  systemctl --user stop xmrig-idle      # stop monitoring"