# Download Cube 2: Sauerbraten, configure a private bot server, open the
# firewall for the game ports, and put start / stop / join shortcuts in the project folder.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [switch]$AcceptTos,
    [switch]$ShowPasswords
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$script:SauerSetupLog = Join-Path $env:LOCALAPPDATA 'sauerbraten-server\setup.log'
$logDir = Split-Path -Parent $script:SauerSetupLog
if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
}
try { Start-Transcript -Path $script:SauerSetupLog -Append | Out-Null } catch {
    Write-Host "Could not write the setup log: $script:SauerSetupLog"
}

function Write-SauerSetupFailure {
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
    Write-Host "Log: $script:SauerSetupLog"
}

try {
Unblock-File -LiteralPath (Join-Path $PSScriptRoot 'lib\Common.ps1') -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

function Test-SauerAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-SauerAdmin)) {
    Write-SauerLog 'Setup needs Administrator so it can add a firewall rule.'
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

function Confirm-SauerTerms {
    Write-Host @'

Cube 2: Sauerbraten is free software. This setup downloads the official
Windows release from SourceForge:

  https://sourceforge.net/projects/sauerbraten/files/sauerbraten/2020_11_29/sauerbraten_2020_12_21_windows.exe

The file is the 21 December 2020 build, the latest stable Windows release.
Setup checks its SHA-256 and does not try another site.

'@
    if ($AcceptTos) { return }
    if ([Console]::IsInputRedirected) {
        throw 'Re-run with -AcceptTos to confirm the Sauerbraten download.'
    }
    $answer = Read-Host 'Type YES to download Sauerbraten'
    if ($answer -ne 'YES') { throw 'Installation cancelled.' }
}

function Get-SauerSevenZip {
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

function Invoke-SauerSilentNsis {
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
            throw 'The install path contains a space, and subst could not map a drive letter for the NSIS installer.'
        }
    }
    try {
        Write-SauerLog "Running the NSIS installer silently into $target"
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $Exe
        $psi.Arguments = "/S /D=$target"
        $psi.UseShellExecute = $true
        $process = [System.Diagnostics.Process]::Start($psi)
        if (-not $process) { throw "Could not start $Exe" }
        $process.WaitForExit()
        if ($process.ExitCode -ne 0) {
            throw "The Sauerbraten installer exited with code $($process.ExitCode)."
        }
    }
    finally {
        if ($mapped) { & subst.exe "${mapped}:" /D | Out-Null }
    }
}

function Install-SauerGame {
    param([Parameter(Mandatory = $true)][string]$Destination)
    $cache = Get-SauerCacheDir
    $archive = Join-Path $cache $script:SauerWindowsName
    Write-SauerLog 'Downloading Sauerbraten for Windows (about 926 MB). This is the slow part.'
    Get-SauerVerifiedFile -Destination $archive -Size $script:SauerWindowsSize -Sha256 $script:SauerWindowsSha256 -Url $script:SauerWindowsUrl
    $seven = Get-SauerSevenZip
    if ($seven) {
        $stage = Join-Path $env:SystemRoot 'Temp\sauerbraten-setup'
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $stage | Out-Null
        Write-SauerLog 'Extracting the release with 7-Zip. This does not open the installer.'
        & $seven x -y "-o$stage" $archive
        if ($LASTEXITCODE -ne 0) { throw "7-Zip could not extract $archive (exit $LASTEXITCODE)." }
        if (Test-Path -LiteralPath $Destination) {
            $existing = @(Get-ChildItem -LiteralPath $Destination -Force -ErrorAction SilentlyContinue)
            if ($existing.Count -gt 0 -and -not (Test-SauerInstall $Destination)) {
                Remove-Item -LiteralPath $stage -Recurse -Force
                throw "$Destination is not empty and is not a Sauerbraten install. Pick another -InstallPath."
            }
        }
        else {
            New-Item -ItemType Directory -Force -Path $Destination | Out-Null
        }
        & robocopy.exe $stage $Destination /E /NFL /NDL /NJH /NJS /NC /NS /NP | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "Could not copy the game into $Destination (robocopy $LASTEXITCODE)." }
        Remove-Item -LiteralPath $stage -Recurse -Force
        return
    }
    Write-SauerLog '7-Zip is not installed. Running the official NSIS installer with /S.'
    if (Test-Path -LiteralPath $Destination) {
        $existing = @(Get-ChildItem -LiteralPath $Destination -Force -ErrorAction SilentlyContinue)
        if ($existing.Count -gt 0 -and -not (Test-SauerInstall $Destination)) {
            throw "$Destination is not empty and is not a Sauerbraten install. Pick another -InstallPath."
        }
    }
    else {
        New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    }
    Invoke-SauerSilentNsis -Exe $archive -Destination $Destination
}

function Install-SauerFirewall {
    param([string]$ExePath)
    Read-SauerConfFile -Path (Join-Path (Get-SauerConfigDir) 'server.conf') -Target $script:ServerConf
    $port = [int](Get-SauerServerValue 'port' '28785')
    $ports = @($port, ($port + 1))
    $name = 'Sauerbraten server (UDP)'
    Get-NetFirewallRule -DisplayName $name -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    New-NetFirewallRule -DisplayName $name -Direction Inbound -Program $ExePath -Protocol UDP -LocalPort $ports -Action Allow -Profile Any | Out-Null
    Write-SauerLog "Firewall allows UDP $($ports -join ', ') for $ExePath only."
}

function Install-SauerShortcut {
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
    $destination = Get-SauerDefaultGameDir
}

if (Test-SauerInstall $destination) {
    Write-SauerLog "Using existing install: $destination"
}
else {
    if ((Test-Path -LiteralPath $destination) -and -not $InstallPath) {
        $existing = @(Get-ChildItem -LiteralPath $destination -Force -ErrorAction SilentlyContinue)
        if ($existing.Count -gt 0) {
            throw "$destination is not empty and is not a Sauerbraten install."
        }
    }
    Confirm-SauerTerms
    Write-SauerLog "Installing Sauerbraten into $destination"
    Install-SauerGame -Destination $destination
    if (-not (Test-SauerInstall $destination)) {
        throw "The release did not contain sauerbraten.exe and packages\base."
    }
    Write-SauerLog "Installed Sauerbraten at $destination"
}

& icacls.exe $destination /grant 'Users:(OI)(CI)M' /T | Out-Null

$configDir = Get-SauerConfigDir
$envFile = Join-Path $configDir 'local.env'
if (Test-Path -LiteralPath $envFile) {
    Read-SauerConfFile -Path $envFile -Target $script:LocalConf
}
$script:LocalConf['SAUER_INSTALL'] = $destination
Initialize-SauerPasswords -Path $envFile
$script:LocalConf['SAUER_INSTALL'] = $destination
Write-SauerLocalEnv -Path $envFile

Read-SauerConfFile -Path (Join-Path $configDir 'server.conf') -Target $script:ServerConf
Write-SauerRenderedFiles -GameDir $destination | Out-Null
$exe = Get-SauerWindowsExe $destination
Install-SauerFirewall -ExePath $exe
Install-SauerShortcut -Name 'Sauerbraten Server' -ScriptName 'start-server.ps1' -IconPath $exe
Install-SauerShortcut -Name 'Stop Sauerbraten' -ScriptName 'stop-server.ps1' -IconPath $exe
Install-SauerShortcut -Name 'Join Sauerbraten' -ScriptName 'join-server.ps1' -IconPath $exe

if ($ShowPasswords -or (Get-SauerLocalValue 'PASSWORDS_SHOWN') -ne '1') {
    Write-SauerPasswordBanner -Where $envFile
    $script:LocalConf['PASSWORDS_SHOWN'] = '1'
    Write-SauerLocalEnv -Path $envFile
}

$port = Get-SauerServerValue 'port' '28785'
Write-Host @"

Project-folder shortcuts:
  Sauerbraten Server   starts the dedicated server. Leave that window open.
  Stop Sauerbraten     stops it. Closing the server window also stops it.
  Join Sauerbraten     starts the game and connects to $(Get-SauerServerValue 'join_host' '127.0.0.1'):$port.

An empty server has no bots. They appear after Join loads the map.
Game folder: $destination
Settings:    $(Join-Path $configDir 'server.conf')
Log:         $script:SauerSetupLog
"@
}
catch {
    Write-SauerSetupFailure $_
    exit 1
}
finally {
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
}
