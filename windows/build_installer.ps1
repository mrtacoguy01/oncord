# SPDX-License-Identifier: GPL-3.0-or-later
# Builds dist\oncord-installer.exe, the installer people download: its window with PyInstaller as a plain folder, then
# one file with NSIS. First: pip install -r tools\ci\installer.txt, and NSIS (tools\ci\nsis.ps1)
$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent $PSScriptRoot)

python tools\ci\licences.py build\licences
if ($LASTEXITCODE) { exit $LASTEXITCODE }
pyinstaller --noconfirm windows\installer-app.spec
if ($LASTEXITCODE) { exit $LASTEXITCODE }
Copy-Item windows\installer-app.nsi, windows\app.ico dist\
$version = (Get-Content VERSION).Trim()
& "C:\Program Files (x86)\NSIS\makensis.exe" "/DVERSION=$version" "/DNUMBERS=$($version.Split('-')[0]).0" dist\installer-app.nsi
if ($LASTEXITCODE) { exit $LASTEXITCODE }
powershell -ExecutionPolicy Bypass -File tests\windows\installer_app.ps1 dist
if ($LASTEXITCODE) { exit $LASTEXITCODE }
