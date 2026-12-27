# Download ET: Legacy and the freeware Enemy Territory game data, configure a
# private Omni-bot server, open the firewall for the game port, and put
# start / stop / join shortcuts in the project folder.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [switch]$AcceptTos,
    [switch]$ShowPasswords
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$script:EtSetupLog = Join-Path $env:LOCALAPPDATA 'et-legacy-server\setup.log'
$logDir = Split-Path -Parent $script:EtSetupLog
if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
}
try { Start-Transcript -Path $script:EtSetupLog -Append | Out-Null } catch {
    Write-Host "Could not write the setup log: $script:EtSetupLog"
}

function Write-EtSetupFailure {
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
    Write-Host "Log: $script:EtSetupLog"
}

try {
Unblock-File -LiteralPath (Join-Path $PSScriptRoot 'lib\Common.ps1') -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

function Test-EtAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-EtAdmin)) {
    Write-EtLog 'Setup needs Administrator so it can add a firewall rule.'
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

function Confirm-EtTerms {
    Write-Host @'

ET: Legacy is free software. This setup downloads the official Windows zip
from etlegacy.com, and the freeware Enemy Territory game data from Splash
Damage, the studio that made the game:

  https://www.etlegacy.com/download
  https://www.splashdamage.com/games/wolfenstein-enemy-territory/

The ET: Legacy file is the 2.86.2 Win32 zip, published 11 October 2026.
The game data is WolfET_2_60b_custom.exe from Splash Damage's own CDN.
Setup checks SHA-256 and does not try another site.

'@
    if ($AcceptTos) { return }
    if ([Console]::IsInputRedirected) {
        throw 'Re-run with -AcceptTos to confirm the ET: Legacy and Enemy Territory downloads.'
    }
    $answer = Read-Host 'Type YES to download ET: Legacy and Enemy Territory'
    if ($answer -ne 'YES') { throw 'Installation cancelled.' }
}

function Get-EtSevenZip {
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

function Get-EtArchiveRoot {
    param([Parameter(Mandatory = $true)][string]$Stage)
    if (Test-Path -LiteralPath (Join-Path $Stage 'etl.exe')) { return $Stage }
    foreach ($dir in @(Get-ChildItem -LiteralPath $Stage -Directory -ErrorAction SilentlyContinue)) {
        if (Test-Path -LiteralPath (Join-Path $dir.FullName 'etl.exe')) { return $dir.FullName }
    }
    throw "The ET: Legacy archive did not contain etl.exe."
}

function Copy-EtTree {
    param(
        [Parameter(Mandatory = $true)][string]$Source,
        [Parameter(Mandatory = $true)][string]$Destination
    )
    if (Test-Path -LiteralPath $Destination) {
        $existing = @(Get-ChildItem -LiteralPath $Destination -Force -ErrorAction SilentlyContinue)
        if ($existing.Count -gt 0 -and -not (Test-EtEngine $Destination) -and -not (Test-EtInstall $Destination)) {
            throw "$Destination is not empty and is not an ET: Legacy install. Pick another -InstallPath."
        }
    }
    else {
        New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    }
    & robocopy.exe $Source $Destination /E /NFL /NDL /NJH /NJS /NC /NS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Could not copy files into $Destination (robocopy $LASTEXITCODE)." }
}

function Install-EtEngine {
    param([Parameter(Mandatory = $true)][string]$Destination)
    $cache = Get-EtCacheDir
    $archive = Join-Path $cache $script:EtWindowsName
    Write-EtLog 'Downloading ET: Legacy for Windows (about 68 MB).'
    Get-EtVerifiedFile -Destination $archive -Size $script:EtWindowsSize -Sha256 $script:EtWindowsSha256 -Url $script:EtWindowsUrl
    $stage = Join-Path $env:SystemRoot 'Temp\et-legacy-setup'
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    Write-EtLog 'Extracting the ET: Legacy zip.'
    $seven = Get-EtSevenZip
    if ($seven) {
        & $seven x -y "-o$stage" $archive | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "7-Zip could not extract $archive (exit $LASTEXITCODE)." }
    }
    else {
        Expand-Archive -Path $archive -DestinationPath $stage -Force
    }
    $root = Get-EtArchiveRoot $stage
    Copy-EtTree -Source $root -Destination $Destination
    Remove-Item -LiteralPath $stage -Recurse -Force
}

function Invoke-EtSilentNsis {
    param(
        [Parameter(Mandatory = $true)][string]$Exe,
        [Parameter(Mandatory = $true)][string]$Destination
    )
    $target = $Destination.TrimEnd('\')
    $mapped = $null
    if ($target.Contains(' ')) {
        foreach ($letter in @('T', 'U', 'V', 'W', 'S', 'R')) {
            if (Test-Path -LiteralPath "${letter}:\") { continue }
            & subst.exe "${letter}:" $target | Out-Null
            if ($LASTEXITCODE -ne 0) { continue }
            $mapped = $letter
            $target = "${letter}:\"
            break
        }
        if (-not $mapped) {
            throw 'The extract path contains a space, and subst could not map a drive letter for the NSIS installer.'
        }
    }
    try {
        Write-EtLog "Running the Splash Damage installer silently into $target"
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $Exe
        $psi.Arguments = "/S /D=$target"
        $psi.UseShellExecute = $true
        $process = [System.Diagnostics.Process]::Start($psi)
        if (-not $process) { throw "Could not start $Exe" }
        $process.WaitForExit()
        if ($process.ExitCode -ne 0) {
            throw "The Enemy Territory installer exited with code $($process.ExitCode)."
        }
    }
    finally {
        if ($mapped) { & subst.exe "${mapped}:" /D | Out-Null }
    }
}

function Copy-EtPaks {
    param(
        [Parameter(Mandatory = $true)][string]$SourceEtmain,
        [Parameter(Mandatory = $true)][string]$Destination
    )
    $destEtmain = Join-Path $Destination 'etmain'
    if (-not (Test-Path -LiteralPath $destEtmain)) {
        New-Item -ItemType Directory -Force -Path $destEtmain | Out-Null
    }
    foreach ($name in @('pak0.pk3', 'pak1.pk3', 'pak2.pk3')) {
        $from = Join-Path $SourceEtmain $name
        if (-not (Test-Path -LiteralPath $from)) { throw "The Enemy Territory installer did not contain etmain\$name." }
        Copy-Item -LiteralPath $from -Destination (Join-Path $destEtmain $name) -Force
    }
    if (-not (Test-EtPaks $Destination)) {
        throw 'The extracted pak files did not match the official Enemy Territory checksums.'
    }
}

function Install-EtAssets {
    param([Parameter(Mandatory = $true)][string]$Destination)
    $cache = Get-EtCacheDir
    $archive = Join-Path $cache $script:EtAssetsName
    Write-EtLog 'Downloading Enemy Territory game data from Splash Damage (about 258 MB). This is the slow part.'
    Get-EtVerifiedFile -Destination $archive -Size $script:EtAssetsSize -Sha256 $script:EtAssetsSha256 -Url $script:EtAssetsUrl
    $stage = Join-Path $env:SystemRoot 'Temp\et-legacy-assets'
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    $seven = Get-EtSevenZip
    if ($seven) {
        Write-EtLog 'Extracting pak0.pk3, pak1.pk3, and pak2.pk3 with 7-Zip. This does not open the installer.'
        & $seven x -y "-o$stage" $archive 'etmain\pak0.pk3' 'etmain\pak1.pk3' 'etmain\pak2.pk3' | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "7-Zip could not extract the Enemy Territory pak files (exit $LASTEXITCODE)." }
        Copy-EtPaks -SourceEtmain (Join-Path $stage 'etmain') -Destination $Destination
        Remove-Item -LiteralPath $stage -Recurse -Force
        return
    }
    Write-EtLog '7-Zip is not installed. Running the official NSIS installer with /S.'
    Invoke-EtSilentNsis -Exe $archive -Destination $stage
    Copy-EtPaks -SourceEtmain (Join-Path $stage 'etmain') -Destination $Destination
    Remove-Item -LiteralPath $stage -Recurse -Force
}

function Install-EtFirewall {
    param([string]$ExePath)
    Read-EtConfFile -Path (Join-Path (Get-EtConfigDir) 'server.conf') -Target $script:ServerConf
    $port = [int](Get-EtServerValue 'port' '27960')
    $name = 'ET Legacy server (UDP)'
    Get-NetFirewallRule -DisplayName $name -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    New-NetFirewallRule -DisplayName $name -Direction Inbound -Program $ExePath -Protocol UDP -LocalPort $port -Action Allow -Profile Any | Out-Null
    Write-EtLog "Firewall allows UDP $port for $ExePath only."
}

function Install-EtShortcut {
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
    $destination = Get-EtDefaultGameDir
}

$needEngine = -not (Test-EtEngine $destination)
$needPaks = -not (Test-EtPaks $destination)
if (-not $needEngine -and -not $needPaks) {
    Write-EtLog "Using existing install: $destination"
}
else {
    if ((Test-Path -LiteralPath $destination) -and -not $InstallPath -and $needEngine) {
        $existing = @(Get-ChildItem -LiteralPath $destination -Force -ErrorAction SilentlyContinue)
        if ($existing.Count -gt 0 -and -not (Test-EtEngine $destination)) {
            throw "$destination is not empty and is not an ET: Legacy install."
        }
    }
    Confirm-EtTerms
    Write-EtLog "Installing ET: Legacy into $destination"
    if ($needEngine) { Install-EtEngine -Destination $destination }
    if (-not (Test-EtEngine $destination)) {
        throw "The release did not contain etl.exe, etlded.exe, and Omni-bot."
    }
    if ($needPaks) { Install-EtAssets -Destination $destination }
    if (-not (Test-EtInstall $destination)) {
        throw "The install is missing the original Enemy Territory pak files."
    }
    Write-EtLog "Installed ET: Legacy at $destination"
}

& icacls.exe $destination /grant 'Users:(OI)(CI)M' /T | Out-Null

$configDir = Get-EtConfigDir
$envFile = Join-Path $configDir 'local.env'
if (Test-Path -LiteralPath $envFile) {
    Read-EtConfFile -Path $envFile -Target $script:LocalConf
}
$script:LocalConf['ET_INSTALL'] = $destination
Initialize-EtPasswords -Path $envFile
$script:LocalConf['ET_INSTALL'] = $destination
Write-EtLocalEnv -Path $envFile

Read-EtConfFile -Path (Join-Path $configDir 'server.conf') -Target $script:ServerConf
Write-EtRenderedFiles -GameDir $destination | Out-Null
$serverExe = Get-EtWindowsServer $destination
$clientExe = Get-EtWindowsClient $destination
Install-EtFirewall -ExePath $serverExe
Install-EtShortcut -Name 'ET Legacy Server' -ScriptName 'start-server.ps1' -IconPath $serverExe
Install-EtShortcut -Name 'Stop ET Legacy' -ScriptName 'stop-server.ps1' -IconPath $serverExe
Install-EtShortcut -Name 'Join ET Legacy' -ScriptName 'join-server.ps1' -IconPath $clientExe

if ($ShowPasswords -or (Get-EtLocalValue 'PASSWORDS_SHOWN') -ne '1') {
    Write-EtPasswordBanner -Where $envFile
    $script:LocalConf['PASSWORDS_SHOWN'] = '1'
    Write-EtLocalEnv -Path $envFile
}

$port = Get-EtServerValue 'port' '27960'
Write-Host @"

Project-folder shortcuts:
  ET Legacy Server   starts the dedicated server. Leave that window open.
  Stop ET Legacy     stops it. Closing the server window also stops it.
  Join ET Legacy     starts the game and connects to $(Get-EtServerValue 'join_host' '127.0.0.1'):$port.

Omni-bot fills the match when the server starts. Join lands in that match.
Game folder: $destination
Settings:    $(Join-Path $configDir 'server.conf')
Log:         $script:EtSetupLog
"@
}
catch {
    Write-EtSetupFailure $_
    exit 1
}
finally {
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
}
