"""Install/uninstall the XMRig idle monitor Windows service.

Usage (as Administrator):
  python install_service.py install
  python install_service.py start
  python install_service.py stop
  python install_service.py remove

Reads PROJECT_DIR (defaults to the project root two levels up) and
IDLE_THRESHOLD_MINUTES (default 5), writes them to the config file, then
delegates to idle_monitor.py's service command handling.
"""
import json
import os
import subprocess
import sys
from pathlib import Path

import idle_monitor  # same directory

CONFIG_PATH = idle_monitor.CONFIG_PATH
PROJECT_DIR = os.environ.get(
    "PROJECT_DIR", str(Path(__file__).resolve().parents[2]))
THRESHOLD_MIN = os.environ.get("IDLE_THRESHOLD_MINUTES", "5")


def write_config():
    CONFIG_PATH.parent.mkdir(parents=True, exist_ok=True)
    CONFIG_PATH.write_text(json.dumps(
        {"project_dir": PROJECT_DIR, "IDLE_THRESHOLD_MINUTES": int(THRESHOLD_MIN)},
        indent=2,
    ))


def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: python install_service.py {install|start|stop|remove|debug}")
        return 1
    write_config()
    cmd = [sys.executable, str(Path(__file__).with_name("idle_monitor.py"))] + sys.argv[1:]
    print("Running:", " ".join(cmd))
    return subprocess.call(cmd)


if __name__ == "__main__":
    sys.exit(main())
