# SPDX-License-Identifier: GPL-3.0-or-later
# What windows\build_installer.ps1 made: it says what it is, opens its window once, and leaves nothing behind. It
# presses no button.
# powershell -File tests\windows\installer_app.ps1 dist
param([Parameter(Mandatory)][string]$Dist)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$version = (Get-Content "$root\VERSION").Trim()
$one = (Resolve-Path "$Dist\oncord-installer.exe").Path
$folder = "$Dist\oncord-installer"
$app = "$env:LOCALAPPDATA\oncord-installer"

foreach ($f in $one, "$folder\oncord-installer.exe") {
    $says = (Get-Item $f).VersionInfo
    if ($says.ProductName -ne "oncord" -or $says.CompanyName -ne "orqz" -or $says.ProductVersion -ne $version -or
        $says.OriginalFilename -ne "oncord-installer.exe" -or $says.FileDescription -ne "oncord installer" -or
        $says.Comments -notmatch "github.com/orqz/oncord") {
        throw "$f doesn't say what it is: $($says | Format-List | Out-String)"
    }
}
foreach ($f in "installer\ui.html", "assets\logo.svg", "assets\icon-256.png", "licences\LICENSE.txt", "licences\THIRD-PARTY.txt", "VERSION") {
    if (-not (Test-Path "$folder\_internal\$f")) { throw "$f is missing" }
}
# the simple window, for a Windows without WebView2
if (-not (Get-ChildItem "$folder\_internal\_tkinter.pyd", "$folder\_internal\tcl8*.dll", "$folder\_internal\tcl9*.dll" -ErrorAction SilentlyContinue)) {
    throw "Tk is missing: this Python has none"
}
function Its-Programs { @(Get-Process oncord-installer -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$app\*" }) }
function Wait-For($what, $check) {
    for ($i = 0; $i -lt 120; $i++) { if (& $check) { return }; Start-Sleep -Milliseconds 500 }
    throw "waited for: $what"
}
if (Its-Programs) { throw "an installer is open already" }

$p = Start-Process -PassThru $one "status"
$null = $p.Handle   # or ExitCode stays empty
if (-not $p.WaitForExit(60000)) { throw "status didn't end" }
if ($p.ExitCode) { throw "the installer doesn't start: exit $($p.ExitCode)" }
if (Test-Path $app) { throw "$app is still there" }

$p = Start-Process -PassThru $one
$null = $p.Handle
Wait-For "the window" { Its-Programs | Where-Object { $_.MainWindowTitle -eq "oncord Installer" } }
$window = Its-Programs | Where-Object { $_.MainWindowTitle -eq "oncord Installer" } | Select-Object -First 1
if ($window.MainWindowTitle -cne "oncord Installer") { Write-Warning "no WebView2 here: this is the simple window" }
$second = Start-Process -PassThru $one
if (-not $second.WaitForExit(20000)) { throw "a second one didn't end" }
if (@(Its-Programs).Count -ne 1) { throw "a second window opened" }
Start-Sleep 5   # until it has drawn itself
# oncord's uninstaller removes the folder if it can rename it. While the window is open it can't
$renamed = $true
try { [IO.Directory]::Move($app, "$app.old") } catch { $renamed = $false }
if ($renamed) { throw "the folder of an open installer could be renamed" }
$window.CloseMainWindow() | Out-Null
if (-not $p.WaitForExit(30000)) { throw "the installer didn't end with its window" }
if ($p.ExitCode) { throw "its window ended with $($p.ExitCode)" }
if (Test-Path $app) { throw "left behind: $((Get-ChildItem -Recurse $app).FullName)" }

$all = Get-ChildItem -Recurse -File $folder
Write-Host "installer ok: one file of $([math]::Round((Get-Item $one).Length / 1MB, 1)) MB, while it's open $($all.Count) files, $([math]::Round(($all | Measure-Object Length -Sum).Sum / 1MB, 1)) MB"
