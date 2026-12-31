# Launch Space Hulk: Deathwing TC with Freedoom Phase 2 on UZDoom.
[CmdletBinding()]
param(
    [ValidateSet('testhulk', 'generated', 'freedoom2', 'oatb', 'd2twid', 'doomedinspace', 'sargasso')]
    [string]$MapPack = 'testhulk',
    [switch]$NoNashGore,
    [switch]$DarkDoomZ,
    [switch]$NoDarkDoomZ,
    [switch]$Warp,
    [switch]$NoSquadAI,
    [switch]$GenerateHulk,
    [string]$Seed = ''
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

trap {
    $errText = ($_ | Out-String).Trim()
    try { Write-LauncherLog -GameDir $install -Level 'ERROR' -Message ('launch-spacehulk.ps1 error: ' + $errText) } catch { }
    Write-Error $errText
    break
}

$install = Get-GzdSavedInstall
$exe = Get-GzdSpaceHulkExe $install
if (-not $exe) {
    throw "UZDoom/GZDoom is not installed at $install. Run windows\setup.ps1."
}
if (-not $NoSquadAI) {
    Install-GzdSquadAi -GameDir $install | Out-Null
}
$extras = @()
if ($NoNashGore) { $extras += 'nonashgore' }
if ($NoSquadAI) { $extras += 'nosquadai' }
if ($GenerateHulk) {
    Invoke-GzdGenerateHulk -GameDir $install -Seed $Seed | Out-Null
    $MapPack = 'generated'
    if (-not $NoDarkDoomZ) { $extras += 'darkdoomz' }
}
elseif ($DarkDoomZ) {
    $extras += 'darkdoomz'
}

$engineLogPath = New-SHEngineLogPath -GameDir $install
$engineErrPath = ($engineLogPath -replace '\.log$', '.err.log')
$launchArgs = Get-GzdLaunchArgs -GameDir $install -Mode spacehulk -MapPack $MapPack -Extras $extras -EngineLog $engineLogPath
if (-not $Warp) {
    $kept = New-Object System.Collections.Generic.List[string]
    $skipMapName = $false
    foreach ($item in @($launchArgs)) {
        if ($skipMapName) {
            $skipMapName = $false
            continue
        }
        if ($item -eq '+map') {
            $skipMapName = $true
            continue
        }
        $kept.Add($item)
    }
    $launchArgs = @($kept)
}
$quoted = foreach ($item in $launchArgs) {
    if ($item -match '\s') { '"' + $item + '"' } else { $item }
}
Write-GzdLog "Starting Space Hulk: Deathwing TC ($MapPack)"
Write-LauncherLog -GameDir $install -Message ("Direct launch ({0}) engine log {1}" -f $MapPack, $engineLogPath)
$workDir = Split-Path -Parent $exe
Start-Process -FilePath $exe -WorkingDirectory $workDir -ArgumentList ($quoted -join ' ') -RedirectStandardOutput $engineLogPath -RedirectStandardError $engineErrPath | Out-Null
