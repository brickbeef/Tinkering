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

$launchArgs = Get-GzdLaunchArgs -GameDir $install -Mode spacehulk -MapPack $MapPack -Extras $extras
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
$workDir = Split-Path -Parent $exe
Start-Process -FilePath $exe -WorkingDirectory $workDir -ArgumentList ($quoted -join ' ') | Out-Null
