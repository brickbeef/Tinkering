# Start the game client and connect to the server on this PC.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

Read-XonServerConfig
$install = Get-XonLocalValue 'XONOTIC_INSTALL'
$exe = Get-XonWindowsClient $install
if (-not $exe) {
    throw "xonotic.exe was not found in $install. Run windows\setup.ps1."
}
Write-XonRenderedFiles -GameDir $install | Out-Null
$hostName = Get-XonServerValue 'join_host' '127.0.0.1'
$port = Get-XonServerValue 'port' '26000'
$userDir = Get-XonUserDir -GameDir $install -Name 'home-client'
Write-XonLog "Starting Xonotic. It will connect to ${hostName}:${port}."
Write-XonLog 'The match is already filled with bots.'
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $exe
$psi.Arguments = "-basedir `"$install`" -userdir `"$userDir`" +connect ${hostName}:${port}"
$psi.WorkingDirectory = $install
$psi.UseShellExecute = $true
$process = [System.Diagnostics.Process]::Start($psi)
if (-not $process) { throw "Could not start $exe" }
