#!/usr/bin/env python3
"""Idle monitor for the Monero Docker miner.

Pauses the miner container while the user is active and unpauses it after
the configured idle threshold, so mining only runs when the PC is idle.

Config (env vars; PROJECT_DIR .env supplies IDLE_THRESHOLD_MINUTES):
  PROJECT_DIR            - path to the monero-docker-mining project (required)
  IDLE_THRESHOLD_MINUTES - minutes of inactivity before mining (default 5)
  POLL_INTERVAL_SECONDS  - idle check frequency (default 5)
"""
import json
import os
import subprocess
import sys
import time
from pathlib import Path

DEFAULT_THRESHOLD_MIN = 5
DEFAULT_POLL_SECONDS = 5

# X11 first, GNOME-Wayland fallback (also works on Xwayland)
IDLE_X11 = ["xprintidle"]
IDLE_WAYLAND = [
    "dbus-send", "--session", "--print-reply",
    "--dest=org.gnome.Mutter.IdleMonitor",
    "/org/gnome/Mutter/IdleMonitor/Core",
    "org.gnome.Mutter.IdleMonitor.GetIdletime",
]


def load_env_file(path: Path) -> dict:
    """Parse a simple KEY=VALUE .env file (no quotes/expansion)."""
    result = {}
    if not path.exists():
        return result
    for line in path.read_text().splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, _, value = line.partition("=")
        result[key.strip()] = value.strip()
    return result


def get_idle_ms() -> int:
    """Return idle time in ms. Raises RuntimeError if no backend works."""
    for cmd in (IDLE_X11, IDLE_WAYLAND):
        try:
            out = subprocess.run(cmd, capture_output=True, text=True, timeout=5)
        except (OSError, subprocess.TimeoutExpired):
            continue
        for token in out.stdout.split():
            if token.isdigit():
                return int(token)
    raise RuntimeError(
        "could not detect idle time — install xprintidle (X11) or use GNOME Wayland"
    )


def compose_state(project_dir: str) -> str:
    """Return xmrig container state: running|paused|exited|created|'' ."""
    try:
        out = subprocess.run(
            ["docker", "compose", "ps", "--format", "json"],
            cwd=project_dir, capture_output=True, text=True, timeout=30,
        )
    except (OSError, subprocess.TimeoutExpired):
        return ""
    try:
        rows = json.loads(out.stdout)
    except json.JSONDecodeError:
        return ""
    for row in rows if isinstance(rows, list) else [rows]:
        if row.get("Service") == "xmrig":
            return str(row.get("State", "")).lower()
    return ""


def docker_compose(action: str, project_dir: str) -> subprocess.CompletedProcess:
    return subprocess.run(
        ["docker", "compose", action],
        cwd=project_dir, capture_output=True, text=True, timeout=60,
    )


def main() -> int:
    project_dir = os.environ.get("PROJECT_DIR")
    if not project_dir:
        print("ERROR: PROJECT_DIR is not set", file=sys.stderr)
        return 2

    env = load_env_file(Path(project_dir) / ".env")
    threshold_min = int(os.environ.get(
        "IDLE_THRESHOLD_MINUTES",
        env.get("IDLE_THRESHOLD_MINUTES", str(DEFAULT_THRESHOLD_MIN)),
    ))
    poll_sec = float(os.environ.get("POLL_INTERVAL_SECONDS", DEFAULT_POLL_SECONDS))
    threshold_ms = threshold_min * 60 * 1000

    print(f"[idle-monitor] threshold={threshold_min}min poll={poll_sec}s "
          f"project={project_dir}", flush=True)

    last_action = None
    while True:
        try:
            idle_ms = get_idle_ms()
        except RuntimeError as exc:
            print(f"[idle-monitor] {exc}", file=sys.stderr, flush=True)
            time.sleep(poll_sec)
            continue

        state = compose_state(project_dir)
        action = None
        if state == "running" and idle_ms < threshold_ms:
            action = "pause"           # user is active -> stop mining
        elif state == "paused" and idle_ms >= threshold_ms:
            action = "unpause"         # idle long enough -> start mining

        if action and action != last_action:
            result = docker_compose(action, project_dir)
            if result.returncode == 0:
                print(f"[idle-monitor] idle={idle_ms}ms state={state} -> {action}",
                      flush=True)
            else:
                print(f"[idle-monitor] {action} failed: {result.stderr.strip()}",
                      file=sys.stderr, flush=True)
            last_action = action
        elif state not in ("running", "paused"):
            last_action = None         # user stopped/started manually; re-evaluate
        time.sleep(poll_sec)


if __name__ == "__main__":
    sys.exit(main())
