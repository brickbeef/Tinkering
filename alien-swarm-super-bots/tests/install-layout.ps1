# Install and uninstall against a fake game folder. Does not start the game.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$work = Join-Path ([System.IO.Path]::GetTempPath()) ('super-bots-' + [guid]::NewGuid().ToString('N'))
$game = Join-Path $work 'Alien Swarm Reactive Drop'
New-Item -ItemType Directory -Force -Path (Join-Path $game 'reactivedrop\addons') | Out-Null
Set-Content -LiteralPath (Join-Path $game 'reactivedrop\GameInfo.txt') -Value '"GameInfo"' -Encoding ascii

try {
    & (Join-Path $root 'install-super-bots.ps1') -InstallPath $game
    $addon = Join-Path $game 'reactivedrop\addons\alien-swarm-super-bots\addoninfo.txt'
    if (-not (Test-Path -LiteralPath $addon)) {
        throw "Install did not copy addoninfo.txt"
    }
    $list = Join-Path $game 'reactivedrop\addonlist.txt'
    if (-not (Select-String -LiteralPath $list -Pattern 'alien-swarm-super-bots' -Quiet)) {
        throw "Install did not enable the addon in addonlist.txt"
    }
    & (Join-Path $root 'uninstall-super-bots.ps1') -InstallPath $game
    if (Test-Path -LiteralPath (Join-Path $game 'reactivedrop\addons\alien-swarm-super-bots')) {
        throw "Uninstall left the addon folder behind"
    }
    Write-Host 'install-layout ok'
}
finally {
    if (Test-Path -LiteralPath $work) {
        Remove-Item -LiteralPath $work -Recurse -Force
    }
}
