# Download the official Xonotic zip, configure a private bot server, open the
# firewall for the game port, and put start / stop / join shortcuts in the project folder.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [switch]$AcceptTos,
    [switch]$ShowPasswords
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$script:XonSetupLog = Join-Path $env:LOCALAPPDATA 'xonotic-server\setup.log'
$logDir = Split-Path -Parent $script:XonSetupLog
if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
}
try { Start-Transcript -Path $script:XonSetupLog -Append | Out-Null } catch {
    Write-Host "Could not write the setup log: $script:XonSetupLog"
}

function Write-XonSetupFailure {
    param($ErrorRecord)
    $line = 0
    if ($ErrorRecord.InvocationInfo -and $ErrorRecord.InvocationInfo.ScriptLineNumber) {
        $line = $ErrorRecord.InvocationInfo.ScriptLineNumber
    }
    Write-Host ''
    Write-Host "Setup failed at line $line."
    if ($ErrorRecord.InvocationInfo -and $ErrorRecord.InvocationInfo.PositionMessage) {
        Write-Host $ErrorRecord.InvocationInfo.PositionMessage
    }
    Write-Host $ErrorRecord.Exception.ToString()
    if ($ErrorRecord.ScriptStackTrace) {
        Write-Host $ErrorRecord.ScriptStackTrace
    }
    Write-Host "Log: $script:XonSetupLog"
}

try {
Unblock-File -LiteralPath (Join-Path $PSScriptRoot 'lib\Common.ps1') -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

function Test-XonAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-XonAdmin)) {
    Write-XonLog 'Setup needs Administrator so it can add a firewall rule.'
    $cmdArgs = New-Object System.Collections.Generic.List[string]
    if ($InstallPath) { $cmdArgs.Add("-InstallPath `"$InstallPath`"") }
    if ($AcceptTos) { $cmdArgs.Add('-AcceptTos') }
    if ($ShowPasswords) { $cmdArgs.Add('-ShowPasswords') }
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
    $argLine = $cmdArgs -join ' '
    if ($argLine) {
        $elevated = Start-Process -FilePath (Join-Path $PSScriptRoot 'setup.cmd') -ArgumentList $argLine -Verb RunAs -Wait -PassThru
    }
    else {
        $elevated = Start-Process -FilePath (Join-Path $PSScriptRoot 'setup.cmd') -Verb RunAs -Wait -PassThru
    }
    if (-not $elevated) { exit 1 }
    exit $elevated.ExitCode
}

function Confirm-XonTerms {
    Write-Host @'

Xonotic is free software. This setup downloads the official standalone zip
from the Xonotic download site:

  https://xonotic.org/download/
  https://dl.xonotic.org/xonotic-0.8.6.zip

The file is Xonotic 0.8.6, published 20 June 2023, still the latest stable
release. The same zip holds the Windows client and the dedicated server.
Setup checks SHA-512 and SHA-256 and does not try another site.

'@
    if ($AcceptTos) { return }
    if ([Console]::IsInputRedirected) {
        throw 'Re-run with -AcceptTos to confirm the Xonotic download.'
    }
    $answer = Read-Host 'Type YES to download Xonotic'
    if ($answer -ne 'YES') { throw 'Installation cancelled.' }
}

function Get-XonSevenZip {
    $candidates = @(
        "$env:ProgramFiles\7-Zip\7z.exe"
        "${env:ProgramFiles(x86)}\7-Zip\7z.exe"
    )
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) { return $candidate }
    }
    $cmd = Get-Command 7z.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

function Get-XonArchiveRoot {
    param([Parameter(Mandatory = $true)][string]$Stage)
    if (Test-Path -LiteralPath (Join-Path $Stage 'xonotic-dedicated.exe')) { return $Stage }
    if (Test-Path -LiteralPath (Join-Path $Stage 'xonotic.exe')) { return $Stage }
    foreach ($dir in @(Get-ChildItem -LiteralPath $Stage -Directory -ErrorAction SilentlyContinue)) {
        if (Test-Path -LiteralPath (Join-Path $dir.FullName 'xonotic-dedicated.exe')) { return $dir.FullName }
        if (Test-Path -LiteralPath (Join-Path $dir.FullName 'xonotic.exe')) { return $dir.FullName }
    }
    throw 'The Xonotic archive did not contain xonotic.exe.'
}

function Copy-XonTree {
    param(
        [Parameter(Mandatory = $true)][string]$Source,
        [Parameter(Mandatory = $true)][string]$Destination
    )
    if (Test-Path -LiteralPath $Destination) {
        $existing = @(Get-ChildItem -LiteralPath $Destination -Force -ErrorAction SilentlyContinue)
        if ($existing.Count -gt 0 -and -not (Test-XonInstall $Destination)) {
            throw "$Destination is not empty and is not a Xonotic install. Pick another -InstallPath."
        }
    }
    else {
        New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    }
    & robocopy.exe $Source $Destination /E /NFL /NDL /NJH /NJS /NC /NS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Could not copy files into $Destination (robocopy $LASTEXITCODE)." }
}

function Install-XonGame {
    param([Parameter(Mandatory = $true)][string]$Destination)
    $cache = Get-XonCacheDir
    $archive = Join-Path $cache $script:XonWindowsName
    Write-XonLog 'Downloading Xonotic (about 1182 MB). This is the slow part.'
    Get-XonVerifiedFile -Destination $archive -Size $script:XonWindowsSize -Sha512 $script:XonWindowsSha512 -Sha256 $script:XonWindowsSha256 -Url $script:XonWindowsUrl
    $stage = Join-Path $env:SystemRoot 'Temp\xonotic-setup'
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    Write-XonLog 'Extracting the Xonotic zip.'
    $seven = Get-XonSevenZip
    if ($seven) {
        & $seven x -y "-o$stage" $archive | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "7-Zip could not extract $archive (exit $LASTEXITCODE)." }
    }
    else {
        Expand-Archive -Path $archive -DestinationPath $stage -Force
    }
    $root = Get-XonArchiveRoot $stage
    Copy-XonTree -Source $root -Destination $Destination
    Remove-Item -LiteralPath $stage -Recurse -Force
}

function Install-XonFirewall {
    param([string]$ExePath)
    Read-XonConfFile -Path (Join-Path (Get-XonConfigDir) 'server.conf') -Target $script:ServerConf
    $port = [int](Get-XonServerValue 'port' '26000')
    $name = 'Xonotic server (UDP)'
    Get-NetFirewallRule -DisplayName $name -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    New-NetFirewallRule -DisplayName $name -Direction Inbound -Program $ExePath -Protocol UDP -LocalPort $port -Action Allow -Profile Any | Out-Null
    Write-XonLog "Firewall allows UDP $port for $ExePath only."
}

function Install-XonShortcut {
    param(
        [string]$Name,
        [string]$ScriptName,
        [string]$IconPath
    )
    $desktop = Split-Path -Parent $PSScriptRoot
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut((Join-Path $desktop "$Name.lnk"))
    $shortcut.TargetPath = 'powershell.exe'
    $shortcut.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $PSScriptRoot $ScriptName)`""
    $shortcut.WorkingDirectory = $PSScriptRoot
    $shortcut.WindowStyle = 1
    $shortcut.Description = $Name
    if ($IconPath -and (Test-Path -LiteralPath $IconPath)) {
        $shortcut.IconLocation = "$IconPath,0"
    }
    $shortcut.Save()
}

if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue)) {
    throw 'curl.exe is required. It is included with Windows 10 and later.'
}

if ($InstallPath) {
    $destination = [System.IO.Path]::GetFullPath($InstallPath)
}
else {
    $destination = Get-XonDefaultGameDir
}

if (Test-XonInstall $destination) {
    Write-XonLog "Using existing install: $destination"
}
else {
    if ((Test-Path -LiteralPath $destination) -and -not $InstallPath) {
        $existing = @(Get-ChildItem -LiteralPath $destination -Force -ErrorAction SilentlyContinue)
        if ($existing.Count -gt 0) {
            throw "$destination is not empty and is not a Xonotic install."
        }
    }
    Confirm-XonTerms
    Write-XonLog "Installing Xonotic into $destination"
    Install-XonGame -Destination $destination
    if (-not (Test-XonInstall $destination)) {
        throw 'The release did not contain xonotic.exe, xonotic-dedicated.exe, and the map pack.'
    }
    Write-XonLog "Installed Xonotic at $destination"
}

& icacls.exe $destination /grant 'Users:(OI)(CI)M' /T | Out-Null

$configDir = Get-XonConfigDir
$envFile = Join-Path $configDir 'local.env'
if (Test-Path -LiteralPath $envFile) {
    Read-XonConfFile -Path $envFile -Target $script:LocalConf
}
$script:LocalConf['XONOTIC_INSTALL'] = $destination
Initialize-XonPasswords -Path $envFile
$script:LocalConf['XONOTIC_INSTALL'] = $destination
Write-XonLocalEnv -Path $envFile

Read-XonConfFile -Path (Join-Path $configDir 'server.conf') -Target $script:ServerConf
Write-XonRenderedFiles -GameDir $destination | Out-Null
$serverExe = Get-XonWindowsServer $destination
$clientExe = Get-XonWindowsClient $destination
Install-XonFirewall -ExePath $serverExe
Install-XonShortcut -Name 'Xonotic Server' -ScriptName 'start-server.ps1' -IconPath $serverExe
Install-XonShortcut -Name 'Stop Xonotic' -ScriptName 'stop-server.ps1' -IconPath $serverExe
Install-XonShortcut -Name 'Join Xonotic' -ScriptName 'join-server.ps1' -IconPath $clientExe

if ($ShowPasswords -or (Get-XonLocalValue 'PASSWORDS_SHOWN') -ne '1') {
    Write-XonPasswordBanner -Where $envFile
    $script:LocalConf['PASSWORDS_SHOWN'] = '1'
    Write-XonLocalEnv -Path $envFile
}

$port = Get-XonServerValue 'port' '26000'
Write-Host @"

Project-folder shortcuts:
  Xonotic Server   starts the dedicated server. Leave that window open.
  Stop Xonotic     stops it. Closing the server window also stops it.
  Join Xonotic     starts the game and connects to $(Get-XonServerValue 'join_host' '127.0.0.1'):$port.

Bots fill the match when the server starts. Join lands in that match.
Game folder: $destination
Settings:    $(Join-Path $configDir 'server.conf')
Log:         $script:XonSetupLog
"@
}
catch {
    Write-XonSetupFailure $_
    exit 1
}
finally {
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
}
