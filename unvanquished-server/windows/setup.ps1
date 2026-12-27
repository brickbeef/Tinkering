# Download the official Unvanquished universal zip, configure a private
# LAN bot server, open the firewall for the game port, and put start /
# stop / join shortcuts in the project folder.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [switch]$AcceptTos,
    [switch]$ShowPasswords
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$script:UnvSetupLog = Join-Path $env:LOCALAPPDATA 'unvanquished-server\setup.log'
$logDir = Split-Path -Parent $script:UnvSetupLog
if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
}
try { Start-Transcript -Path $script:UnvSetupLog -Append | Out-Null } catch {
    Write-Host "Could not write the setup log: $script:UnvSetupLog"
}

function Write-UnvSetupFailure {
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
    Write-Host "Log: $script:UnvSetupLog"
}

try {
Unblock-File -LiteralPath (Join-Path $PSScriptRoot 'lib\Common.ps1') -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

function Test-UnvAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-UnvAdmin)) {
    Write-UnvLog 'Setup needs Administrator so it can add a firewall rule.'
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

function Confirm-UnvTerms {
    Write-Host @'

Unvanquished is free software. This setup downloads the official 0.56.2
universal zip, the standalone release that contains the Windows engine
and the game packages:

  https://unvanquished.net/download/
  https://dl.unvanquished.net/release/unvanquished_0.56.2.zip

The file is unvanquished_0.56.2.zip, published 12 May 2026.
Setup checks SHA-256 and SHA-512 and does not try another site.

'@
    if ($AcceptTos) { return }
    if ([Console]::IsInputRedirected) {
        throw 'Re-run with -AcceptTos to confirm the Unvanquished download.'
    }
    $answer = Read-Host 'Type YES to download Unvanquished'
    if ($answer -ne 'YES') { throw 'Installation cancelled.' }
}

function Get-UnvSevenZip {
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

function Expand-UnvZip {
    param(
        [Parameter(Mandatory = $true)][string]$Archive,
        [Parameter(Mandatory = $true)][string]$Destination
    )
    if (-not (Test-Path -LiteralPath $Destination)) {
        New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    }
    $seven = Get-UnvSevenZip
    if ($seven) {
        & $seven x -y "-o$Destination" $Archive | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "7-Zip could not extract $Archive (exit $LASTEXITCODE)." }
    }
    else {
        Expand-Archive -Path $Archive -DestinationPath $Destination -Force
    }
}

function Get-UnvArchiveRoot {
    param([Parameter(Mandatory = $true)][string]$Stage)
    $direct = Join-Path $Stage $script:UnvReleaseDir
    if (Test-Path -LiteralPath $direct) { return $direct }
    if (Test-Path -LiteralPath (Join-Path $Stage $script:UnvWindowsEngine)) { return $Stage }
    foreach ($dir in @(Get-ChildItem -LiteralPath $Stage -Directory -ErrorAction SilentlyContinue)) {
        if (Test-Path -LiteralPath (Join-Path $dir.FullName $script:UnvWindowsEngine)) { return $dir.FullName }
    }
    throw "The Unvanquished archive did not contain $script:UnvWindowsEngine."
}

function Copy-UnvTree {
    param(
        [Parameter(Mandatory = $true)][string]$Source,
        [Parameter(Mandatory = $true)][string]$Destination
    )
    if (Test-Path -LiteralPath $Destination) {
        $existing = @(Get-ChildItem -LiteralPath $Destination -Force -ErrorAction SilentlyContinue)
        if ($existing.Count -gt 0 -and -not (Test-UnvEngine $Destination) -and -not (Test-UnvInstall $Destination)) {
            throw "$Destination is not empty and is not an Unvanquished install. Pick another -InstallPath."
        }
    }
    else {
        New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    }
    & robocopy.exe $Source $Destination /E /NFL /NDL /NJH /NJS /NC /NS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Could not copy files into $Destination (robocopy $LASTEXITCODE)." }
}

function Install-UnvGame {
    param([Parameter(Mandatory = $true)][string]$Destination)
    $cache = Get-UnvCacheDir
    $archive = Join-Path $cache $script:UnvZipName
    Write-UnvLog 'Downloading Unvanquished for Windows (about 598 MB). This is the slow part.'
    Get-UnvVerifiedFile -Destination $archive -Size $script:UnvZipSize -Sha256 $script:UnvZipSha256 -Sha512 $script:UnvZipSha512 -Url $script:UnvZipUrl
    $stage = Join-Path $env:SystemRoot 'Temp\unvanquished-setup'
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    Write-UnvLog 'Extracting the universal zip.'
    Expand-UnvZip -Archive $archive -Destination $stage
    $root = Get-UnvArchiveRoot $stage
    $engineZip = Join-Path $root $script:UnvWindowsEngine
    if (-not (Test-Path -LiteralPath $engineZip)) {
        throw "The release did not contain $script:UnvWindowsEngine."
    }
    $pkg = Join-Path $root 'pkg'
    if (-not (Test-Path -LiteralPath $pkg)) {
        throw 'The release did not contain the pkg folder.'
    }
    if (-not (Test-Path -LiteralPath $Destination)) {
        New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    }
    Write-UnvLog 'Extracting the Windows engine.'
    Expand-UnvZip -Archive $engineZip -Destination $Destination
    Write-UnvLog 'Copying the game packages.'
    Copy-UnvTree -Source $pkg -Destination (Join-Path $Destination 'pkg')
    Remove-Item -LiteralPath $stage -Recurse -Force
}

function Install-UnvFirewall {
    param([string]$ExePath)
    Read-UnvConfFile -Path (Join-Path (Get-UnvConfigDir) 'server.conf') -Target $script:ServerConf
    $port = [int](Get-UnvServerValue 'port' '27960')
    $name = 'Unvanquished server (UDP)'
    Get-NetFirewallRule -DisplayName $name -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    New-NetFirewallRule -DisplayName $name -Direction Inbound -Program $ExePath -Protocol UDP -LocalPort $port -Action Allow -Profile Any | Out-Null
    Write-UnvLog "Firewall allows UDP $port for $ExePath only."
}

function Install-UnvShortcut {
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
    $destination = Get-UnvDefaultGameDir
}

if (Test-UnvInstall $destination) {
    Write-UnvLog "Using existing install: $destination"
}
else {
    if ((Test-Path -LiteralPath $destination) -and -not $InstallPath) {
        $existing = @(Get-ChildItem -LiteralPath $destination -Force -ErrorAction SilentlyContinue)
        if ($existing.Count -gt 0 -and -not (Test-UnvEngine $destination)) {
            throw "$destination is not empty and is not an Unvanquished install."
        }
    }
    Confirm-UnvTerms
    Write-UnvLog "Installing Unvanquished into $destination"
    Install-UnvGame -Destination $destination
    if (-not (Test-UnvInstall $destination)) {
        throw "The release did not contain daemon.exe, daemonded.exe, and the game packages."
    }
    Write-UnvLog "Installed Unvanquished at $destination"
}

& icacls.exe $destination /grant 'Users:(OI)(CI)M' /T | Out-Null

$configDir = Get-UnvConfigDir
$envFile = Join-Path $configDir 'local.env'
if (Test-Path -LiteralPath $envFile) {
    Read-UnvConfFile -Path $envFile -Target $script:LocalConf
}
$script:LocalConf['UNV_INSTALL'] = $destination
Initialize-UnvPasswords -Path $envFile
$script:LocalConf['UNV_INSTALL'] = $destination
Write-UnvLocalEnv -Path $envFile

Read-UnvConfFile -Path (Join-Path $configDir 'server.conf') -Target $script:ServerConf
Install-UnvCommunityMaps -GameDir $destination
Write-UnvRenderedFiles -GameDir $destination | Out-Null
Write-UnvClientFiles -GameDir $destination
$serverExe = Get-UnvWindowsServer $destination
$clientExe = Get-UnvWindowsClient $destination
Install-UnvFirewall -ExePath $serverExe
Install-UnvShortcut -Name 'Unvanquished Server' -ScriptName 'start-server.ps1' -IconPath $serverExe
Install-UnvShortcut -Name 'Stop Unvanquished' -ScriptName 'stop-server.ps1' -IconPath $serverExe
Install-UnvShortcut -Name 'Join Unvanquished' -ScriptName 'join-server.ps1' -IconPath $clientExe

if ($ShowPasswords -or (Get-UnvLocalValue 'PASSWORDS_SHOWN') -ne '1') {
    Write-UnvPasswordBanner -Where $envFile
    $script:LocalConf['PASSWORDS_SHOWN'] = '1'
    Write-UnvLocalEnv -Path $envFile
}

$port = Get-UnvServerValue 'port' '27960'
Write-Host @"

Project-folder shortcuts:
  Unvanquished Server   starts the dedicated server. Leave that window open.
  Stop Unvanquished     stops it. Closing the server window also stops it.
  Join Unvanquished     starts the game and connects to $(Get-UnvServerValue 'join_host' '127.0.0.1'):$port.

Bots fill Humans and Aliens after the first map loads. Join lands in that match.
Game folder: $destination
Settings:    $(Join-Path $configDir 'server.conf')
Log:         $script:UnvSetupLog
"@
}
catch {
    Write-UnvSetupFailure $_
    exit 1
}
finally {
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
}
