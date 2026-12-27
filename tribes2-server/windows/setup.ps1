# Download freeware Tribes 2 when needed, apply the TribesNEXT patch,
# open the firewall for Tribes2.exe, and put start / stop / join shortcuts in the project folder.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [switch]$AcceptTos,
    [switch]$ShowPasswords
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$script:T2SetupLog = Join-Path $env:LOCALAPPDATA 'tribes2-server\setup.log'
$logDir = Split-Path -Parent $script:T2SetupLog
if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
}
try { Start-Transcript -Path $script:T2SetupLog -Append | Out-Null } catch {
    Write-Host "Could not write the setup log: $script:T2SetupLog"
}

function Write-T2SetupFailure {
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
    Write-Host "Log: $script:T2SetupLog"
}

try {
Unblock-File -LiteralPath (Join-Path $PSScriptRoot 'lib\Common.ps1') -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

function Test-T2Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-T2Admin)) {
    Write-T2Log 'Setup needs Administrator so it can install the game and add a firewall rule.'
    # Relaunch setup.cmd so the elevated window stays open on failure.
    $cmdArgs = New-Object System.Collections.Generic.List[string]
    if ($InstallPath) { $cmdArgs.Add("-InstallPath `"$InstallPath`"") }
    if ($AcceptTos) { $cmdArgs.Add('-AcceptTos') }
    if ($ShowPasswords) { $cmdArgs.Add('-ShowPasswords') }
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
    $elevated = Start-Process -FilePath (Join-Path $PSScriptRoot 'setup.cmd') -ArgumentList ($cmdArgs -join ' ') -Verb RunAs -Wait -PassThru
    if (-not $elevated) { exit 1 }
    exit $elevated.ExitCode
}

function Confirm-T2Terms {
    Write-Host @'

Tribes 2 was released as freeware by Sierra and Dynamix in 2004.
This setup downloads the installer linked from the TribesNEXT home page:

  https://www.tribesnext.com/
  https://depot.tribes2.net/legacy/tribes2gsi.exe

It then downloads the TribesNEXT patch from https://www.tribesnext.com/files/.
The game installer and the patch each have their own license, shown by
their setup programs. Installing them means you accept those licenses.

Do not use a copy from a random mirror, a forum attachment, or a review.

'@
    if ($AcceptTos) { return }
    $answer = Read-Host 'Type YES to download Tribes 2 and the TribesNEXT patch'
    if ($answer -ne 'YES') { throw 'Installation cancelled.' }
}

function Get-T2CacheDir {
    if ($env:T2_CACHE_DIR) { return $env:T2_CACHE_DIR }
    return (Join-Path (Get-T2ProjectRoot) 'cache')
}

function Find-T2Existing {
    if ($InstallPath) {
        if (Test-T2Install $InstallPath) { return $InstallPath }
        throw "$InstallPath does not contain Tribes2.exe and a base folder."
    }
    $dest = Get-T2DefaultGameDir
    if (Test-T2Install $dest) { return $dest }
    $envFile = Join-Path (Get-T2ConfigDir) 'local.env'
    if (Test-Path -LiteralPath $envFile) {
        $saved = @{}
        Read-T2ConfFile -Path $envFile -Target $saved
        if ($saved.ContainsKey('T2_INSTALL') -and $saved['T2_INSTALL'] -eq $dest -and (Test-T2Install $saved['T2_INSTALL'])) {
            return [string]$saved['T2_INSTALL']
        }
    }
    return $null
}

function Invoke-T2Installer {
    param(
        [Parameter(Mandatory = $true)][string]$Exe,
        [Parameter(Mandatory = $true)][string]$Arguments
    )
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = $Arguments
    $psi.UseShellExecute = $true
    $process = [System.Diagnostics.Process]::Start($psi)
    if (-not $process) { throw "Could not start $Exe" }
    $process.WaitForExit()
    return $process.ExitCode
}

function Invoke-T2SilentPatch {
    param(
        [Parameter(Mandatory = $true)][string]$Archive,
        [Parameter(Mandatory = $true)][string]$GameDir
    )
    # NSIS /D= is the rest of the command line and must not be quoted.
    # A space in that path is ignored by this installer, so map it to a drive letter.
    $target = $GameDir.TrimEnd('\')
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
            throw 'The game folder path contains a space, and subst could not map a drive letter.'
        }
    }
    try {
        Invoke-T2Installer -Exe $Archive -Arguments "/S /D=$target" | Out-Null
    }
    finally {
        if ($mapped) { & subst.exe "${mapped}:" /D | Out-Null }
    }
}

function Install-T2Game {
    $cache = Get-T2CacheDir
    $installer = Join-Path $cache $script:T2GameName
    Write-T2Log 'Downloading the freeware Tribes 2 installer (about 539 MB). This is the slow part.'
    Get-T2VerifiedFile -Destination $installer -Size $script:T2GameSize -Sha256 $script:T2GameSha256 -Md5 $script:T2GameMd5 -Url $script:T2GameUrl
    # Wise /X needs a directory without spaces. Windows\Temp is that directory.
    $flat = Join-Path $env:SystemRoot 'Temp\tribes2-wise'
    $stage = Join-Path $env:SystemRoot 'Temp\tribes2-game'
    if (Test-Path -LiteralPath $flat) { Remove-Item -LiteralPath $flat -Recurse -Force }
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $flat, $stage | Out-Null
    Write-T2Log 'Extracting the game (Wise /X). This does not open the setup wizard.'
    Invoke-T2Installer -Exe $installer -Arguments "/X $flat" | Out-Null
    Copy-T2WiseLayout -FlatDir $flat -GameDir $stage
    return $stage
}

function Install-T2Patch {
    param([Parameter(Mandatory = $true)][string]$GameDir)
    $patch = Get-T2PatchSpec
    $markerPath = Get-T2PatchMarkerPath $GameDir
    $current = ''
    if (Test-Path -LiteralPath $markerPath) {
        $current = (Get-Content -LiteralPath $markerPath -TotalCount 1).Trim()
    }
    if ($current -eq $patch.Id -and (Test-T2PatchPresent -Root $GameDir -Choice $patch.Choice)) {
        Write-T2Log "Patch $($patch.Id) is already installed."
        return
    }
    if ($patch.Choice -eq 'rc2a') {
        Write-T2Log 'RC2a is the patch the website calls stable. On a current PC the 2025 preview is the one TribesNEXT suggests, and it is what Linux setup expects under Wine.'
    }
    $cache = Get-T2CacheDir
    $archive = Join-Path $cache $patch.Name
    Write-T2Log "Downloading TribesNEXT patch $($patch.Id) ($($patch.Name))."
    Get-T2VerifiedFile -Destination $archive -Size $patch.Size -Sha256 $patch.Sha256 -Md5 $patch.Md5 -Url $patch.Url
    Write-T2Log "Applying the patch to $GameDir"
    Invoke-T2SilentPatch -Archive $archive -GameDir $GameDir
    if (-not (Test-T2PatchPresent -Root $GameDir -Choice $patch.Choice)) {
        throw "The patch installer did not put its files in $GameDir. Point it at that folder and run setup again."
    }
    Set-Content -LiteralPath $markerPath -Value $patch.Id -Encoding ascii
    Write-T2Log "Installed TribesNEXT patch $($patch.Id)."
}

function Install-T2Firewall {
    param([string]$ExePath)
    Read-T2ConfFile -Path (Join-Path (Get-T2ConfigDir) 'server.conf') -Target $script:ServerConf
    $port = [int](Get-T2ServerValue 'port' '28000')
    $name = 'Tribes 2 home server (UDP)'
    Get-NetFirewallRule -DisplayName $name -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    New-NetFirewallRule -DisplayName $name -Direction Inbound -Program $ExePath -Protocol UDP -LocalPort $port -Action Allow -Profile Any | Out-Null
    Write-T2Log "Firewall allows UDP $port for $ExePath only. No TCP port is opened."
}

function Install-T2Shortcut {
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

$existing = Find-T2Existing
if ($existing) {
    $destination = $existing
    Write-T2Log "Using existing install: $destination"
    $pending = Get-T2PatchSpec
    $markerPath = Get-T2PatchMarkerPath $destination
    $marked = ''
    if (Test-Path -LiteralPath $markerPath) {
        $marked = (Get-Content -LiteralPath $markerPath -TotalCount 1).Trim()
    }
    if ($marked -ne $pending.Id -or -not (Test-T2PatchPresent -Root $destination -Choice $pending.Choice)) {
        Confirm-T2Terms
    }
}
else {
    Confirm-T2Terms
    $destination = Get-T2DefaultGameDir
    Write-T2Log "Installing Tribes 2 into $destination"
    $stage = Install-T2Game
    Install-T2Patch -GameDir $stage
    if (Test-Path -LiteralPath $destination) { Remove-Item -LiteralPath $destination -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $destination | Out-Null
    & robocopy.exe $stage $destination /E /NFL /NDL /NJH /NJS /NC /NS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Could not copy the game into $destination (robocopy $LASTEXITCODE)." }
    Write-T2Log "Installed Tribes 2 at $destination"
}

if (-not (Test-T2Install $destination)) {
    throw "No Tribes 2 install at $destination."
}
Install-T2Patch -GameDir $destination
Read-T2ConfFile -Path (Join-Path (Get-T2ConfigDir) 'server.conf') -Target $script:ServerConf
Install-T2AdvBotPack -GameDir $destination

# The desktop shortcuts run as the normal user, and the server writes logs and prefs.
& icacls.exe $destination /grant 'Users:(OI)(CI)M' /T | Out-Null

$configDir = Get-T2ConfigDir
$envFile = Join-Path $configDir 'local.env'
if (Test-Path -LiteralPath $envFile) {
    Read-T2ConfFile -Path $envFile -Target $script:LocalConf
}
$script:LocalConf['T2_INSTALL'] = $destination
$script:LocalConf['T2_PATCH'] = (Get-T2PatchChoice)
Initialize-T2Passwords -Path $envFile
$script:LocalConf['T2_INSTALL'] = $destination
$script:LocalConf['T2_PATCH'] = (Get-T2PatchChoice)
Write-T2LocalEnv -Path $envFile

Read-T2ConfFile -Path (Join-Path $configDir 'server.conf') -Target $script:ServerConf
$exe = Join-Path $destination 'Tribes2.exe'
Write-T2RenderedFiles -GameDir $destination | Out-Null
Install-T2Firewall -ExePath $exe
Install-T2Shortcut -Name 'Tribes 2 Server' -ScriptName 'start-server.ps1' -IconPath $exe
Install-T2Shortcut -Name 'Stop Tribes 2' -ScriptName 'stop-server.ps1' -IconPath $exe
Install-T2Shortcut -Name 'Join Tribes 2' -ScriptName 'join-server.ps1' -IconPath $exe

if ($ShowPasswords -or (Get-T2LocalValue 'PASSWORDS_SHOWN') -ne '1') {
    Write-T2PasswordBanner -Where $envFile
    $script:LocalConf['PASSWORDS_SHOWN'] = '1'
    Write-T2LocalEnv -Path $envFile
}

Write-Host @"

Project-folder shortcuts:
  Tribes 2 Server   starts the dedicated server. Leave that window open.
  Stop Tribes 2     stops it. Closing the server window also stops it.
  Join Tribes 2     starts the game on this PC and joins 127.0.0.1.

Game folder: $destination
Settings:    $(Join-Path $configDir 'server.conf')
Log:         $script:T2SetupLog
"@
}
catch {
    Write-T2SetupFailure $_
    exit 1
}
finally {
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
}
