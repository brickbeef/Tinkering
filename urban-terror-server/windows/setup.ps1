# Download the official Urban Terror 4.3.4 full zip, install it into game\,
# write the local bot-server config, and create the two shortcuts in this project folder.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

$root = Get-UrTProjectRoot
$cache = Get-UrTCacheDir
$game = Get-UrTGameDir
foreach ($d in $cache, $game, (Get-UrTRuntimeDir)) {
    if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
}

function Test-UrTArchive {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    if ((Get-Item -LiteralPath $Path).Length -ne $script:UrTArchiveSize) { return $false }
    return (Get-FileHash -LiteralPath $Path -Algorithm MD5).Hash -eq $script:UrTArchiveMd5
}

$archive = Join-Path $cache $script:UrTArchiveName
if (Test-UrTArchive $archive) {
    Write-UrTLog "Using cached $($script:UrTArchiveName) (MD5 matches the official 4.3.4 checksum)."
}
else {
    if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue)) { throw 'curl.exe is required (included with Windows 10 and later).' }
    Write-UrTLog "Downloading Urban Terror $($script:UrTVersion) (about 1.4 GB) from $($script:UrTArchiveUrl)"
    $part = "$archive.part"
    & curl.exe -L --fail --retry 3 -sS -o $part $script:UrTArchiveUrl
    if ($LASTEXITCODE -ne 0) { throw "Download failed (curl exit $LASTEXITCODE)." }
    Move-Item -LiteralPath $part -Destination $archive -Force
    if (-not (Test-UrTArchive $archive)) { throw "The downloaded archive failed the size or MD5 check: $archive" }
    Write-UrTLog 'Download verified (MD5 matches the official 4.3.4 checksum).'
}

if (Test-UrTInstall $game) {
    Write-UrTLog "Urban Terror is already installed in $game."
}
else {
    Write-UrTLog 'Extracting Urban Terror.'
    $stage = Join-Path $cache 'extract'
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    $seven = @("$env:ProgramFiles\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe") | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($seven) {
        & $seven x -y "-o$stage" $archive | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "7-Zip could not extract $archive (exit $LASTEXITCODE)." }
    }
    else {
        Expand-Archive -LiteralPath $archive -DestinationPath $stage -Force
    }
    $src = $stage
    if (-not (Test-Path -LiteralPath (Join-Path $src $script:UrTServerExe))) {
        $inner = Get-ChildItem -LiteralPath $stage -Directory | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName $script:UrTServerExe) } | Select-Object -First 1
        if (-not $inner) { throw 'The archive did not contain Quake3-UrT-Ded.exe.' }
        $src = $inner.FullName
    }
    & robocopy.exe $src $game /E /NFL /NDL /NJH /NJS /NC /NS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Could not copy files into $game (robocopy $LASTEXITCODE)." }
    Remove-Item -LiteralPath $stage -Recurse -Force
    if (-not (Test-UrTInstall $game)) { throw "Install check failed in $game." }
    Write-UrTLog "Installed Urban Terror $($script:UrTVersion) into $game."
}

Write-UrTLog "Dedicated server: $(Join-Path $game $script:UrTServerExe)"
Write-UrTLog "Client:           $(Join-Path $game $script:UrTClientExe)"

$installed = @(Get-UrTInstalledMaps $game)
Write-UrTLog "Bot maps with .aas navigation files: $($installed.Count)"
$rendered = Write-UrTRenderedFiles -Installed $installed
Write-UrTLog "Config written. Start map this time: $($rendered.StartMap) (mode $($rendered.Mode), bots $($rendered.Bots), skill $($rendered.Skill))."

$windowsDir = $PSScriptRoot
New-UrTShortcut -Name 'Urban Terror Server (Start-Stop)' -ScriptName 'toggle-server.ps1' -IconPath (Join-Path $game $script:UrTServerExe)
New-UrTShortcut -Name 'Urban Terror' -ScriptName 'launch-client.ps1' -IconPath (Join-Path $game $script:UrTClientExe)
# Make sure the shortcut targets point at windows\, not windows\lib\.
$sh = New-Object -ComObject WScript.Shell
foreach ($pair in @(@('Urban Terror Server (Start-Stop)', 'toggle-server.ps1'), @('Urban Terror', 'launch-client.ps1'))) {
    $lnk = $sh.CreateShortcut((Join-Path $root "$($pair[0]).lnk"))
    $lnk.Arguments = "-NoProfile -ExecutionPolicy Bypass -File @@$(Join-Path $windowsDir $pair[1])@@"
    $lnk.Arguments = $lnk.Arguments.Replace('@@', '"')
    $lnk.WorkingDirectory = $root
    $lnk.Save()
}
Write-UrTLog ("Shortcuts in " + $root + ":")
Write-UrTLog '  Urban Terror Server (Start-Stop).lnk  - starts the bot server, or stops it if it is running'
Write-UrTLog '  Urban Terror.lnk                      - opens the Urban Terror main menu'
