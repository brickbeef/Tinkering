# Check installer URLs, zip safety, and the official installer packages.
Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not (Test-Path -LiteralPath (Join-Path $root 'windows\lib\Common.ps1'))) {
    $root = Split-Path -Parent $PSScriptRoot
}
. (Join-Path $root 'windows\lib\Common.ps1')

if (-not (Test-TdmZipEntryName 'tdm_installer.exe')) { throw 'a normal zip path was rejected' }
if (Test-TdmZipEntryName '../secret') { throw 'a parent path was accepted' }
if (Test-TdmZipEntryName '/etc/passwd') { throw 'an absolute path was accepted' }
if (Test-TdmZipEntryName 'game/../../etc/passwd') { throw 'a nested parent path was accepted' }

$okPath = Join-Path ([System.IO.Path]::GetTempPath()) 'the-dark-mod-game'
$checked = Test-TdmInstallPath $okPath
if (-not $checked) { throw 'a normal install path was rejected' }
$periodThrew = $false
try { [void](Test-TdmInstallPath (Join-Path ([System.IO.Path]::GetTempPath()) 'the.dark.mod')) } catch { $periodThrew = $true }
if (-not $periodThrew) { throw 'a path with a period was accepted' }

$readme = [System.IO.File]::ReadAllText((Join-Path $root 'README.md'))
$common = [System.IO.File]::ReadAllText((Join-Path $root 'windows\lib\Common.ps1'))
$setup = [System.IO.File]::ReadAllText((Join-Path $root 'windows\setup.ps1'))
if (-not $common.Contains($script:TdmWindowsUrl)) { throw 'Common.ps1 is missing the Windows installer URL' }
if (-not $common.Contains($script:TdmWindowsSha256)) { throw 'Common.ps1 is missing the Windows installer SHA-256' }
if (-not $readme.Contains($script:TdmWindowsUrl)) { throw 'README is missing the Windows installer URL' }
if (-not $readme.Contains($script:TdmWindowsSha256)) { throw 'README is missing the Windows installer SHA-256' }
if (-not $readme.Contains('https://update.thedarkmod.com/zipsync/tdm_installer.linux64.zip')) { throw 'README is missing the Linux installer URL' }
if (-not $setup.Contains('--unattended')) { throw 'setup.ps1 does not pass --unattended' }
if (-not $readme.Contains('New Mission')) { throw 'README does not describe the in-game mission downloader' }

if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue) -and -not (Get-Command curl -ErrorAction SilentlyContinue)) {
    throw 'curl is required for the live URL checks.'
}
$curl = 'curl.exe'
if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue)) { $curl = 'curl' }

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("tdm-test-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try {
    Write-Host 'Checking live installer URLs.'
    $windowsZip = Join-Path $tmp $script:TdmWindowsName
    $linuxZip = Join-Path $tmp 'tdm_installer.linux64.zip'
    & $curl -fL --retry 4 --retry-delay 2 -A 'the-dark-mod' -o $windowsZip $script:TdmWindowsUrl
    if ($LASTEXITCODE -ne 0) { throw "Download failed: $($script:TdmWindowsUrl)" }
    & $curl -fL --retry 4 --retry-delay 2 -A 'the-dark-mod' -o $linuxZip 'https://update.thedarkmod.com/zipsync/tdm_installer.linux64.zip'
    if ($LASTEXITCODE -ne 0) { throw 'Download failed: Linux installer zip' }
    if (-not (Test-TdmDownload -Path $windowsZip -Size $script:TdmWindowsSize -Sha256 $script:TdmWindowsSha256)) {
        throw 'Windows installer zip did not match the pinned checksum.'
    }
    $linuxSize = [int64]2258894
    $linuxSha = '7ae4be6d8d45c7ed0e1a911e2dd6e8df3c0bf5247d7f37f2ae408c822bf035f7'
    if (-not (Test-TdmDownload -Path $linuxZip -Size $linuxSize -Sha256 $linuxSha)) {
        throw 'Linux installer zip did not match the pinned checksum.'
    }

    $windowsDir = Join-Path $tmp 'windows'
    $linuxDir = Join-Path $tmp 'linux'
    Expand-TdmZip -Zip $windowsZip -Destination $windowsDir
    Expand-TdmZip -Zip $linuxZip -Destination $linuxDir
    $windowsExe = Join-Path $windowsDir $script:TdmWindowsExeName
    $linuxExe = Join-Path $linuxDir 'tdm_installer.linux64'
    if (-not (Test-Path -LiteralPath $windowsExe)) { throw 'Windows zip did not contain tdm_installer.exe' }
    if (-not (Test-Path -LiteralPath $linuxExe)) { throw 'Linux zip did not contain tdm_installer.linux64' }
    if ((Get-TdmFileHashHex -Path $windowsExe) -ne $script:TdmWindowsExeSha256) {
        throw 'tdm_installer.exe did not match the official checksum.'
    }
    $linuxExeSha = '628624890d07f206eb38ddf5e20b84c14e68126982de6fb886ea99d52b720980'
    if ((Get-TdmFileHashHex -Path $linuxExe) -ne $linuxExeSha) {
        throw 'tdm_installer.linux64 did not match the official checksum.'
    }

    $ini = Join-Path $tmp 'tdm_installer.ini'
    & $curl -fL --retry 4 --retry-delay 2 -A 'the-dark-mod' -o $ini $script:TdmConfigUrl
    if ($LASTEXITCODE -ne 0) { throw "Download failed: $($script:TdmConfigUrl)" }
    $iniText = [System.IO.File]::ReadAllText($ini)
    if ($iniText -notmatch '(?m)^\[Version release214\]') { throw 'tdm_installer.ini is missing release214' }
    $current = ''
    $default = ''
    foreach ($line in ($iniText -split '\r?\n')) {
        $trim = $line.Trim()
        if ($trim -match '^\[Version (.+)\]$') { $current = $Matches[1] }
        elseif ($trim -eq 'default=1' -and $current) { $default = $current }
    }
    if ($default -ne $script:TdmReleaseId) {
        throw "default TDM version is '$default', expected $($script:TdmReleaseId)"
    }
    Write-Host 'setup checks passed'
}
finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
