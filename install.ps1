# Install pdf-remove-text on Windows, for the current user (no administrator rights).
#
#   powershell -ExecutionPolicy Bypass -File install.ps1             install or upgrade
#   powershell -ExecutionPolicy Bypass -File install.ps1 -Uninstall  remove it
#
# It creates a private Python environment in %LOCALAPPDATA%\pdf-remove-text, a
# `pdf-remove-text` command (pdf-remove-text.cmd) there, and adds that folder to the user PATH.
param([switch]$Uninstall)
$ErrorActionPreference = 'Stop'

$Here   = Split-Path -Parent $MyInvocation.MyCommand.Path
$Prefix = Join-Path $env:LOCALAPPDATA 'pdf-remove-text'
$Cmd    = Join-Path $Prefix 'pdf-remove-text.cmd'

function Fail($msg) { Write-Host $msg -ForegroundColor Red; exit 1 }
function Get-UserPath { [Environment]::GetEnvironmentVariable('Path', 'User') }
function Set-UserPath($p) { [Environment]::SetEnvironmentVariable('Path', $p, 'User') }

if ($Uninstall) {
    if (Test-Path $Prefix) { Remove-Item -Recurse -Force $Prefix }
    $parts = (Get-UserPath) -split ';' | Where-Object { $_ -and $_ -ne $Prefix }
    Set-UserPath ($parts -join ';')
    Write-Host "Removed $Prefix and its PATH entry"
    exit 0
}

# Find Python 3.9+: the 'py' launcher first (python.org installs), then python / python3.
$Py = $null
foreach ($c in @(@('py', '-3'), @('python'), @('python3'))) {
    $exe = $c[0]; $args0 = @($c | Select-Object -Skip 1)
    if (Get-Command $exe -ErrorAction SilentlyContinue) {
        & $exe @args0 -c 'import sys; sys.exit(sys.version_info < (3, 9))' 2>$null
        if ($LASTEXITCODE -eq 0) { $Py = $c; break }
    }
}
if (-not $Py) {
    Fail "Python 3.9 or newer is needed. Install it from https://www.python.org/downloads/ or with:  winget install Python.Python.3.12"
}
$exe = $Py[0]; $args0 = @($Py | Select-Object -Skip 1)
Write-Host "Using $(& $exe @args0 --version)"

New-Item -ItemType Directory -Force -Path $Prefix | Out-Null
& $exe @args0 -m venv (Join-Path $Prefix 'venv')
if ($LASTEXITCODE -ne 0) { Fail 'Could not create a Python virtual environment.' }
$VPy = Join-Path $Prefix 'venv\Scripts\python.exe'
& $VPy -m pip install --quiet --upgrade pip
& $VPy -m pip install --quiet -r (Join-Path $Here 'requirements.txt')
if ($LASTEXITCODE -ne 0) { Fail 'Installing PyMuPDF failed.' }
Copy-Item -Force (Join-Path $Here 'pdf_remove_text.py') $Prefix

Set-Content -Encoding ASCII -Path $Cmd -Value @"
@echo off
"$VPy" -W ignore "$Prefix\pdf_remove_text.py" %*
"@

& $Cmd --help | Out-Null
Write-Host "Installed: $Cmd"

if (((Get-UserPath) -split ';') -notcontains $Prefix) {
    Set-UserPath (((Get-UserPath), $Prefix | Where-Object { $_ }) -join ';')
    Write-Host "Added $Prefix to your user PATH."
    Write-Host "Terminals that are already open don't see it yet. Either close the terminal app completely and"
    Write-Host "reopen it (in Windows Terminal or VS Code a new tab is not enough), or run this in the current one:"
    Write-Host '  $env:Path = [Environment]::GetEnvironmentVariable(''Path'',''Machine'') + '';'' + [Environment]::GetEnvironmentVariable(''Path'',''User'')' -ForegroundColor Cyan
    Write-Host "Then:  pdf-remove-text --help"
} else {
    Write-Host 'Ready: run  pdf-remove-text --help'
}
