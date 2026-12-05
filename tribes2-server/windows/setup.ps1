# Download freeware Tribes 2 when needed, apply the TribesNEXT patch,
# open the firewall for Tribes2.exe, and put start / stop / join icons on the desktop.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [switch]$AcceptTos,
    [switch]$ShowPasswords
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'lib\Common.ps1')

function Test-T2Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-T2Admin)) {
    Write-T2Log 'Setup needs Administrator so it can install the game and add a firewall rule.'
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $PSCommandPath)
    if ($InstallPath) { $argList += @('-InstallPath', $InstallPath) }
    if ($AcceptTos) { $argList += '-AcceptTos' }
    if ($ShowPasswords) { $argList += '-ShowPasswords' }
    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argList -Wait
    return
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
    return (Join-Path $env:LOCALAPPDATA 'tribes2-server\cache')
}

function Find-T2BySearch {
    param([string[]]$Roots)
    foreach ($root in $Roots) {
        if (-not $root -or -not (Test-Path -LiteralPath $root)) { continue }
        $found = Get-ChildItem -LiteralPath $root -Filter 'Tribes2.exe' -Recurse -File -ErrorAction SilentlyContinue
        foreach ($file in $found) {
            if (Test-T2Install $file.DirectoryName) { return $file.DirectoryName }
        }
    }
    return $null
}

function Find-T2Existing {
    $envFile = Join-Path (Get-T2ConfigDir) 'local.env'
    if (Test-Path -LiteralPath $envFile) {
        $saved = @{}
        Read-T2ConfFile -Path $envFile -Target $saved
        if ($saved.ContainsKey('T2_INSTALL') -and (Test-T2Install $saved['T2_INSTALL'])) {
            return [string]$saved['T2_INSTALL']
        }
    }
    if ($InstallPath -and (Test-T2Install $InstallPath)) { return $InstallPath }
    $roots = New-Object System.Collections.Generic.List[string]
    $uninstallRoots = @(
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall'
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
    )
    foreach ($key in $uninstallRoots) {
        if (-not (Test-Path $key)) { continue }
        foreach ($app in (Get-ChildItem $key -ErrorAction SilentlyContinue)) {
            try {
                $prop = Get-ItemProperty -LiteralPath $app.PSPath -ErrorAction Stop
            }
            catch { continue }
            $display = ''
            if ($prop.PSObject.Properties.Name -contains 'DisplayName' -and $prop.DisplayName) {
                $display = [string]$prop.DisplayName
            }
            if ($display -notmatch 'Tribes\s*2') { continue }
            if ($prop.PSObject.Properties.Name -contains 'InstallLocation' -and $prop.InstallLocation) {
                $roots.Add([string]$prop.InstallLocation)
            }
        }
    }
    foreach ($fixed in @(
            'C:\Dynamix'
            'C:\Sierra'
            'C:\Games'
            'C:\Program Files\Dynamix'
            'C:\Program Files\Sierra'
            'C:\Program Files\Tribes 2'
            'C:\Program Files (x86)\Dynamix'
            'C:\Program Files (x86)\Sierra'
            'C:\Program Files (x86)\Tribes 2'
        )) {
        $roots.Add($fixed)
    }
    return (Find-T2BySearch -Roots $roots)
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

function Install-T2Game {
    $cache = Get-T2CacheDir
    $installer = Join-Path $cache $script:T2GameName
    Write-T2Log 'Downloading the freeware Tribes 2 installer (about 539 MB). This is the slow part.'
    Get-T2VerifiedFile -Destination $installer -Size $script:T2GameSize -Sha256 $script:T2GameSha256 -Md5 $script:T2GameMd5 -Url $script:T2GameUrl
    Write-T2Log 'Running the game installer. Accept its default folder if it asks.'
    Invoke-T2Installer -Exe $installer -Arguments '/s' | Out-Null
    $found = Find-T2Existing
    if ($found) { return $found }
    Write-T2Log 'The silent install did not leave a game folder. The installer window is next. Use its default folder.'
    Invoke-T2Installer -Exe $installer -Arguments '' | Out-Null
    $found = Find-T2Existing
    if (-not $found) { throw 'The installer finished but Tribes2.exe was not found. Re-run setup with -InstallPath pointing at the GameData folder.' }
    return $found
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
    # NSIS /D must be last and must not be quoted, even when the path has spaces.
    Invoke-T2Installer -Exe $archive -Arguments "/S /D=$GameDir" | Out-Null
    if (-not (Test-T2PatchPresent -Root $GameDir -Choice $patch.Choice)) {
        Write-T2Log 'Silent patch install did not land in the game folder. Trying the installer window.'
        Invoke-T2Installer -Exe $archive -Arguments '' | Out-Null
    }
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
    $desktop = [Environment]::GetFolderPath('Desktop')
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

if ($InstallPath -and -not (Test-T2Install $InstallPath)) {
    throw "$InstallPath does not contain Tribes2.exe and a base folder."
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
    Write-T2Log 'No Tribes 2 install found. The freeware installer will choose its own folder.'
    $destination = Install-T2Game
    Write-T2Log "Installed Tribes 2 at $destination"
}

if (-not (Test-T2Install $destination)) {
    throw "No Tribes 2 install at $destination."
}
Install-T2Patch -GameDir $destination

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

Desktop icons:
  Tribes 2 Server   starts the dedicated server. Leave that window open.
  Stop Tribes 2     stops it. Closing the server window also stops it.
  Join Tribes 2     starts the game on this PC and joins 127.0.0.1.

Game folder: $destination
Settings:    $(Join-Path $configDir 'server.conf')
"@
