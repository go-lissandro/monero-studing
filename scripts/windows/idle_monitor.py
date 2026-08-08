"""Windows service: pause/resume the Monero Docker miner on user idle.

Runs as a pywin32 Windows service named XMRigIdleMonitor.
Config: %ProgramData%\XMRigIdleMonitor\config.json (written by the
installer) with keys project_dir and IDLE_THRESHOLD_MINUTES; env vars override.

Use `python idle_monitor.py debug` to run in the foreground for testing.
"""
import json
import os
import subprocess
import time
from pathlib import Path

import servicemanager
import win32api
import win32event
import win32service
import win32serviceutil

CONFIG_PATH = Path(os.environ.get(
    "XMRIG_IDLE_CONFIG",
    r"C:\ProgramData\XMRigIdleMonitor\config.json",
))


def load_config() -> dict:
    cfg = {}
    try:
        cfg = json.loads(CONFIG_PATH.read_text())
    except (OSError, json.JSONDecodeError):
        pass
    env = Path(cfg.get("project_dir", os.environ.get("PROJECT_DIR", ""))) / ".env"
    try:
        for line in env.read_text().splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, _, v = line.partition("=")
                cfg[k.strip()] = v.strip()
    except OSError:
        pass
    return cfg


def compose_state(project_dir: str) -> str:
    try:
        out = subprocess.run(
            ["docker", "compose", "ps", "--format", "json"],
            cwd=project_dir, capture_output=True, text=True, timeout=30,
        )
        rows = json.loads(out.stdout)
    except (OSError, subprocess.TimeoutExpired, json.JSONDecodeError):
        return ""
    for row in rows if isinstance(rows, list) else [rows]:
        if row.get("Service") == "xmrig":
            return str(row.get("State", "")).lower()
    return ""


class XMRigIdleMonitorService(win32serviceutil.ServiceFramework):
    _svc_name_ = "XMRigIdleMonitor"
    _svc_display_name_ = "Monero XMRig Idle Monitor"
    _svc_description_ = ("Pauses/resumes the Monero Docker miner based on "
                         "user idle time.")

    def __init__(self, args):
        super().__init__(args)
        self.hWaitStop = win32event.CreateEvent(None, 0, 0, None)
        self._stop = False

    def SvcStop(self):
        self.ReportServiceStatus(win32service.SERVICE_STOP_PENDING)
        win32event.SetEvent(self.hWaitStop)
        self._stop = True

    def SvcRun(self):
        servicemanager.LogMsg(servicemanager.EVENTLOG_INFORMATION_TYPE,
                              servicemanager.PYS_SERVICE_STARTED,
                              (self._svc_name_, ""))
        self.main()

    def _log(self, msg: str, error: bool = False):
        if error:
            servicemanager.LogErrorMsg(msg)
        else:
            servicemanager.LogInfoMsg(msg)

    def main(self):
        cfg = load_config()
        project_dir = cfg.get("project_dir", "")
        threshold_ms = int(cfg.get("IDLE_THRESHOLD_MINUTES",
                                   os.environ.get("IDLE_THRESHOLD_MINUTES", "5"))) * 60000
        poll_ms = int(float(cfg.get("POLL_INTERVAL_SECONDS",
                                    os.environ.get("POLL_INTERVAL_SECONDS", "5"))) * 1000)
        self._log(f"XMRig idle monitor started: threshold={threshold_ms/60000:.0f}min "
                  f"project={project_dir or '(PROJECT_DIR not set)'}")
        last_action = None
        while not self._stop:
            idle_ms = win32api.GetTickCount() - win32api.GetLastInputInfo()
            state = compose_state(project_dir)
            action = None
            if state == "running" and idle_ms < threshold_ms:
                action = "pause"            # user active -> stop mining
            elif state == "paused" and idle_ms >= threshold_ms:
                action = "unpause"          # idle -> start mining
            if action and action != last_action:
                try:
                    r = subprocess.run(["docker", "compose", action], cwd=project_dir,
                                       capture_output=True, text=True, timeout=60)
                except (OSError, subprocess.TimeoutExpired) as exc:
                    self._log(f"docker compose {action} failed: {exc}", error=True)
                else:
                    if r.returncode == 0:
                        self._log(f"idle={idle_ms}ms state={state} -> {action}")
                    else:
                        self._log(f"docker compose {action} failed: {r.stderr.strip()}",
                                  error=True)
                last_action = action
            elif state not in ("running", "paused"):
                last_action = None
            win32event.WaitForSingleObject(self.hWaitStop, max(poll_ms, 1000))


if __name__ == "__main__":
    win32serviceutil.HandleCommandLine(XMRigIdleMonitorService)
