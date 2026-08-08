# Installs the XMRig idle monitor Windows service. Run in an ADMIN PowerShell.
#   powershell -ExecutionPolicy Bypass -File .\install_service.ps1
param(
    [string]$ProjectDir = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
)
$ErrorActionPreference = 'Stop'

if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    throw "Python 3 not found — install from https://www.python.org/downloads/ (check 'Add to PATH')."
}

Write-Host "Installing pywin32..."
python -m pip install --user pywin32
if ($LASTEXITCODE -ne 0) { throw "pip install pywin32 failed." }

$env:PROJECT_DIR = $ProjectDir
Write-Host "Installing service (project: $ProjectDir)..."
python (Join-Path $PSScriptRoot 'install_service.py') install
if ($LASTEXITCODE -ne 0) { throw "Service install failed." }
python (Join-Path $PSScriptRoot 'install_service.py') start

Write-Host "Done. Manage with:"
Write-Host "  sc query XMRigIdleMonitor"
Write-Host "  python scripts\windows\install_service.py stop"
Write-Host "  python scripts\windows\install_service.py remove"
