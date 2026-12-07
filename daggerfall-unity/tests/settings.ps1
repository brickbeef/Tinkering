# Check the settings.ini writer without downloading the game.
Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not (Test-Path -LiteralPath (Join-Path $root 'windows\lib\Common.ps1'))) {
    $root = Split-Path -Parent $PSScriptRoot
}
. (Join-Path $root 'windows\lib\Common.ps1')

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("dfu-test-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try {
    $game = Join-Path $tmp 'game'
    Write-DFUSettings -GameDir $game
    $ini = Join-Path $game 'PortableAppdata\settings.ini'
    if (-not (Test-Path -LiteralPath (Join-Path $game 'Portable.txt'))) {
        throw 'Portable.txt was not created'
    }
    $text = [System.IO.File]::ReadAllText($ini)
    if ($text -notmatch '(?m)^MyDaggerfallPath=daggerfall\r?$') { throw "path was not set: $text" }
    if ($text -notmatch '(?m)^ShowOptionsAtStart=True\r?$') { throw 'ShowOptionsAtStart was not set' }

    $existing = "[Daggerfall]`r`nMyDaggerfallPath=`r`nMyDaggerfallUnitySavePath=saves`r`n`r`n[Video]`r`nResolutionWidth=1280`r`n`r`n[GUI]`r`nShowOptionsAtStart=False`r`nOtherGui=1`r`n"
    [System.IO.File]::WriteAllText($ini, $existing)
    Write-DFUSettings -GameDir $game
    $text = [System.IO.File]::ReadAllText($ini)
    if ($text -notmatch '(?m)^MyDaggerfallPath=daggerfall\r?$') { throw 'existing path was not updated' }
    if ($text -notmatch '(?m)^MyDaggerfallUnitySavePath=saves\r?$') { throw 'existing save path was lost' }
    if ($text -notmatch '(?m)^ResolutionWidth=1280\r?$') { throw 'existing video setting was lost' }
    if ($text -notmatch '(?m)^ShowOptionsAtStart=False\r?$') { throw 'an existing ShowOptionsAtStart value was overwritten' }
    if ($text -notmatch '(?m)^OtherGui=1\r?$') { throw 'an existing GUI value was lost' }
    if (-not (Test-DFUZipEntryName 'arena2/MAPS.BSA')) { throw 'a normal zip path was rejected' }
    if (Test-DFUZipEntryName '../secret') { throw 'a parent path was accepted' }
    if (Test-DFUZipEntryName '/etc/passwd') { throw 'an absolute path was accepted' }
    if (Test-DFUZipEntryName 'arena2/../../etc/passwd') { throw 'a nested parent path was accepted' }
    Write-Host 'settings checks passed'
}
finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
