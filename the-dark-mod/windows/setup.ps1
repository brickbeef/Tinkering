# Download the official The Dark Mod installer, install the game unattended
# into the local game folder, and put a The Dark Mod shortcut in the project folder.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [switch]$AcceptTos
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$script:TdmSetupLog = Join-Path $env:LOCALAPPDATA 'the-dark-mod\setup.log'
$logDir = Split-Path -Parent $script:TdmSetupLog
if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
}
try { Start-Transcript -Path $script:TdmSetupLog -Append | Out-Null } catch {
    Write-Host "Could not write the setup log: $script:TdmSetupLog"
}

function Write-TdmSetupFailure {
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
    Write-Host "Log: $script:TdmSetupLog"
}

try {
Unblock-File -LiteralPath (Join-Path $PSScriptRoot 'lib\Common.ps1') -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

function Confirm-TdmTerms {
    Write-Host @'

The Dark Mod is a free standalone game from https://www.thedarkmod.com
(release 2.14, 20 March 2026). Setup downloads the official installer
from thedarkmod.com and runs it with --unattended.

  https://www.thedarkmod.com/downloads/
  https://update.thedarkmod.com/zipsync/tdm_installer.exe.zip

The installer zip is about 1.2 MB. The game download is about 5.1 GB.
Setup checks the SHA-256 of the installer zip. The installer then
downloads the official game packages. It does not try another site.
Do not run this setup as Administrator. The installer warns against that.

'@
    if ($AcceptTos) { return }
    if ([Console]::IsInputRedirected) {
        throw 'Re-run with -AcceptTos to confirm The Dark Mod download.'
    }
    $answer = Read-Host 'Type YES to download The Dark Mod'
    if ($answer -ne 'YES') { throw 'Installation cancelled.' }
}

function Install-TdmShortcut {
    param(
        [string]$Name,
        [string]$ExePath
    )
    $desktop = Split-Path -Parent $PSScriptRoot
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut((Join-Path $desktop "$Name.lnk"))
    $shortcut.TargetPath = $ExePath
    $shortcut.WorkingDirectory = (Split-Path -Parent $ExePath)
    $shortcut.WindowStyle = 1
    $shortcut.Description = $Name
    $shortcut.IconLocation = "$ExePath,0"
    $shortcut.Save()
}

function Install-TdmGame {
    param([Parameter(Mandatory = $true)][string]$Destination)
    $cache = Get-TdmCacheDir
    $zip = Join-Path $cache $script:TdmWindowsName
    Write-TdmLog "Downloading the official The Dark Mod installer (about 1.2 MB)."
    Get-TdmVerifiedFile -Destination $zip -Size $script:TdmWindowsSize -Sha256 $script:TdmWindowsSha256 -Url $script:TdmWindowsUrl
    Write-TdmLog "Extracting the installer into $Destination"
    Expand-TdmZip -Zip $zip -Destination $Destination
    $installer = Join-Path $Destination $script:TdmWindowsExeName
    if (-not (Test-Path -LiteralPath $installer)) {
        throw "The installer zip did not contain $($script:TdmWindowsExeName)."
    }
    $exeHash = Get-TdmFileHashHex -Path $installer
    if ($exeHash -ne $script:TdmWindowsExeSha256) {
        throw "tdm_installer.exe did not match the official checksum."
    }
    Unblock-File -LiteralPath $installer -ErrorAction SilentlyContinue
    Write-TdmLog "Running $($script:TdmWindowsExeName) --unattended. The game download is about 5.1 GB."
    $process = Start-Process -FilePath $installer -ArgumentList '--unattended' -WorkingDirectory $Destination -Wait -PassThru
    if (-not $process) { throw "Could not start $installer" }
    if ($process.ExitCode -ne 0) {
        $installerLog = Get-TdmInstallerLog $Destination
        if ($installerLog) {
            throw "tdm_installer.exe exited with code $($process.ExitCode). See $installerLog"
        }
        throw "tdm_installer.exe exited with code $($process.ExitCode)."
    }
    if (-not (Test-TdmInstall $Destination)) {
        throw "The installer finished, but $($script:TdmGameExeName) is missing from $Destination."
    }
}

if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue)) {
    throw 'curl.exe is required. It is included with Windows 10 and later.'
}

if ($InstallPath) {
    $destination = Test-TdmInstallPath $InstallPath
}
else {
    $destination = Test-TdmInstallPath (Get-TdmDefaultGameDir)
}

$gameReady = Test-TdmInstall $destination
if (-not $gameReady) {
    if (Test-Path -LiteralPath $destination) {
        $existing = @(Get-ChildItem -LiteralPath $destination -Force -ErrorAction SilentlyContinue)
        $installerPresent = Test-Path -LiteralPath (Join-Path $destination $script:TdmWindowsExeName)
        if ($existing.Count -gt 0 -and -not $installerPresent -and -not (Test-TdmEngine $destination)) {
            throw "$destination is not empty and is not a Dark Mod install. Pick another -InstallPath."
        }
    }
    Confirm-TdmTerms
}
if (-not (Test-Path -LiteralPath $destination)) {
    New-Item -ItemType Directory -Force -Path $destination | Out-Null
}

if (-not $gameReady) {
    Write-TdmLog "Installing The Dark Mod $($script:TdmReleaseLabel) into $destination"
    Install-TdmGame -Destination $destination
}
else {
    Write-TdmLog "Using existing The Dark Mod at $destination"
}

$marker = Join-Path $destination 'the-dark-mod-release.txt'
Set-Content -LiteralPath $marker -Value $script:TdmReleaseId -Encoding ascii

$envFile = Join-Path (Get-TdmConfigDir) 'local.env'
$script:LocalConf['TDM_INSTALL'] = $destination
Write-TdmLocalEnv -Path $envFile

$exe = Get-TdmEngineExe $destination
Install-TdmShortcut -Name 'The Dark Mod' -ExePath $exe

Write-Host @"

Project-folder shortcut:
  The Dark Mod   starts the game.

Community missions: in the game, open New Mission, then download a mission.
Each mission is usually 10 MB to 400 MB.

Game folder: $destination
Installer:   $(Join-Path $destination $script:TdmWindowsExeName)
Log:         $script:TdmSetupLog
"@
}
catch {
    Write-TdmSetupFailure $_
    exit 1
}
finally {
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
}
