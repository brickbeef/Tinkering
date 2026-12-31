# Check zip safety, launch arguments, pinned URLs, and live downloads.
Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not (Test-Path -LiteralPath (Join-Path $root 'windows\lib\Common.ps1'))) {
    $root = Split-Path -Parent $PSScriptRoot
}
. (Join-Path $root 'windows\lib\Common.ps1')

if (-not (Test-GzdZipEntryName 'gzdoom.exe')) { throw 'a normal zip path was rejected' }
if (Test-GzdZipEntryName '../secret') { throw 'a parent path was accepted' }
if (Test-GzdZipEntryName '/etc/passwd') { throw 'an absolute path was accepted' }
if (Test-GzdZipEntryName 'game/../../etc/passwd') { throw 'a nested parent path was accepted' }

$readme = [System.IO.File]::ReadAllText((Join-Path $root 'README.md'))
$common = [System.IO.File]::ReadAllText((Join-Path $root 'windows\lib\Common.ps1'))
$setup = [System.IO.File]::ReadAllText((Join-Path $root 'windows\setup.ps1'))
if (-not $common.Contains($script:GzdWindowsUrl)) { throw 'Common.ps1 is missing the GZDoom URL' }
if (-not $common.Contains($script:GzdWindowsSha256)) { throw 'Common.ps1 is missing the GZDoom SHA-256' }
if (-not $readme.Contains($script:GzdWindowsUrl)) { throw 'README is missing the GZDoom URL' }
if (-not $readme.Contains($script:GzdFdUrl)) { throw 'README is missing the Freedoom URL' }
if (-not $setup.Contains('Space Hulk Deathwing TC')) { throw 'setup.ps1 does not create the Space Hulk shortcut' }
if (-not $setup.Contains('$SpaceHulkDir')) { throw 'setup.ps1 is missing -SpaceHulkDir' }
if (-not $setup.Contains('Install-GzdSquadAi')) { throw 'setup.ps1 does not pack the squad AI addon' }
if (-not $setup.Contains('Install-GzdObsidian')) { throw 'setup.ps1 does not install Obsidian' }
if (-not $setup.Contains('Space Hulk - Random Mission')) { throw 'setup.ps1 does not create the Random Mission shortcut' }
if (-not $common.Contains($script:GzdObsidianUrl)) { throw 'Common.ps1 is missing the Obsidian URL' }
if (-not $common.Contains($script:GzdObsidianSha256)) { throw 'Common.ps1 is missing the Obsidian SHA-256' }

$launch = [System.IO.File]::ReadAllText((Join-Path $root 'windows\launch-spacehulk.ps1'))
if (-not $launch.Contains('$NoSquadAI')) { throw 'launch-spacehulk.ps1 is missing -NoSquadAI' }
if (-not $launch.Contains('$Warp')) { throw 'launch-spacehulk.ps1 is missing -Warp' }
if (-not $launch.Contains('$GenerateHulk')) { throw 'launch-spacehulk.ps1 is missing -GenerateHulk' }
if (-not $launch.Contains('$Seed')) { throw 'launch-spacehulk.ps1 is missing -Seed' }

$obsidianCfg = Join-Path $root 'config\obsidian-spacehulk.txt'
if (-not (Test-Path -LiteralPath $obsidianCfg)) { throw 'obsidian-spacehulk.txt is missing' }
$obsidianText = [System.IO.File]::ReadAllText($obsidianCfg)
foreach ($need in @('game = doom2', 'theme = tech', 'float_mons', 'hallways = heaps', 'big_rooms = few', 'length = few')) {
    if (-not $obsidianText.Contains($need)) { throw "Obsidian config is missing $need" }
}

$squadSrc = Join-Path $root 'mods\spacehulk_squad_ai'
$squadFiles = @(
    'zscript.txt',
    'mapinfo.txt',
    'keyconf.txt',
    'cvarinfo.txt',
    'menudef.txt',
    'SNDINFO',
    'zscript\astartes.zs',
    'zscript\bosses.zs',
    'zscript\classes.zs',
    'zscript\commands.zs',
    'zscript\cultists.zs',
    'zscript\factions_extra.zs',
    'zscript\guard_allies.zs',
    'zscript\hud.zs',
    'zscript\mission.zs',
    'zscript\safe_terminators.zs',
    'zscript\spitter.zs',
    'zscript\squad_ai.zs',
    'zscript\tactics.zs',
    'zscript\tools.zs',
    'zscript\vox.zs',
    'zscript\weapons_extra.zs',
    'sounds\vox\syl_a.wav'
)
foreach ($need in $squadFiles) {
    if (-not (Test-Path -LiteralPath (Join-Path $squadSrc $need))) { throw "Squad AI source is missing $need" }
}

$cvars = [System.IO.File]::ReadAllText((Join-Path $squadSrc 'cvarinfo.txt'))
$expectedCvars = @(
    'sh_squad_size',
    'sh_squad_regen',
    'sh_squad_chatter',
    'sh_enemy_ai',
    'sh_fallback_spit_only',
    'sh_spitter_chance',
    'sh_squad_hud',
    'sh_mission_director',
    'sh_mission_mode',
    'sh_swarm_level',
    'sh_enemy_faction',
    'sh_force_type',
    'sh_chapter',
    'sh_loadout',
    'sh_melee_loadout',
    'sh_req_perk',
    'sh_operation_stages',
    'sh_campaign_sector',
    'sh_power_outages',
    'sh_guard_allies',
    'sh_dynamic_events',
    'sh_vet_ranks',
    'sh_squad_vox',
    'sh_auspex_ping',
    'sh_unlimited_reserve',
    'sh_door_weld_hp',
    'sh_keybind_hint',
    'sh_auspex_audio',
    'sh_helmet_cam',
    'sh_vox_feed',
    'sh_mutator',
    'sh_hulk_ambience',
    'sh_ai_director',
    'sh_squad_stance',
    'sh_boss_intensity',
    'sh_custom_chapter',
    'sh_custom_armor_rgb',
    'sh_custom_trim_rgb',
    'sh_chapter_classic',
    'sh_chapter_label',
    'sh_wpn_dmg_plasma',
    'sh_wpn_rof_plasma',
    'sh_wpn_mag_plasma',
    'sh_wpn_dmg_narthecium',
    'sh_wpn_rof_narthecium',
    'sh_wpn_mag_narthecium',
    'sh_wpn_dmg_forcesword',
    'sh_wpn_rof_forcesword',
    'sh_wpn_mag_forcesword',
    'sh_wpn_dmg_shield',
    'sh_wpn_rof_shield',
    'sh_wpn_mag_shield',
    'sh_wpn_dmg_bolter',
    'sh_wpn_rof_bolter',
    'sh_wpn_mag_bolter',
    'sh_wpn_dmg_cannon',
    'sh_wpn_rof_cannon',
    'sh_wpn_mag_cannon',
    'sh_wpn_dmg_flamer',
    'sh_wpn_rof_flamer',
    'sh_wpn_mag_flamer',
    'sh_wpn_dmg_melta',
    'sh_wpn_rof_melta',
    'sh_wpn_mag_melta'
)
foreach ($need in $expectedCvars) {
    if (-not $cvars.Contains($need)) { throw "cvarinfo.txt is missing $need" }
    if (-not $readme.Contains($need)) { throw "README.md is missing CVar $need" }
}
if (-not $readme.Contains('https://github.com/basteez/mumble-speech')) { throw 'README is missing the mumble-speech credit' }

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("gzd-test-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try {
    $game = Join-Path $tmp 'game'
    New-Item -ItemType Directory -Force -Path $game | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $game 'maps') | Out-Null
    Set-Content -LiteralPath (Join-Path $game 'gzdoom.exe') -Value 'stub' -Encoding ascii
    $uzdoomDir = Join-Path $game 'uzdoom'
    New-Item -ItemType Directory -Force -Path $uzdoomDir | Out-Null
    $uzdoomExe = Join-Path $uzdoomDir 'uzdoom.exe'
    Set-Content -LiteralPath $uzdoomExe -Value 'stub' -Encoding ascii
    if ((Get-GzdSpaceHulkExe $game) -ne $uzdoomExe) {
        throw 'Get-GzdSpaceHulkExe did not prefer uzdoom\uzdoom.exe when present'
    }

    Set-Content -LiteralPath (Join-Path $game 'freedoom2.wad') -Value 'stub' -Encoding ascii
    Set-Content -LiteralPath (Join-Path $game $script:GzdShTestName) -Value 'stub' -Encoding ascii
    Set-Content -LiteralPath (Join-Path $game $script:GzdShTexName) -Value 'stub' -Encoding ascii
    Set-Content -LiteralPath (Join-Path $game $script:GzdNashPk3Name) -Value 'stub' -Encoding ascii
    Set-Content -LiteralPath (Join-Path (Join-Path $game 'maps') 'oatb.wad') -Value 'stub' -Encoding ascii
    Set-Content -LiteralPath (Join-Path (Join-Path $game 'maps') 'sargasso.wad') -Value 'stub' -Encoding ascii
    $generatedDir = Join-Path (Join-Path $game 'maps') 'generated'
    New-Item -ItemType Directory -Force -Path $generatedDir | Out-Null
    Set-Content -LiteralPath (Join-Path $generatedDir 'spacehulk_run.wad') -Value 'stub' -Encoding ascii

    $hulk = Get-GzdLaunchArgs -GameDir $game -Mode spacehulk
    $testIndex = [array]::IndexOf($hulk, (Join-Path $game $script:GzdShTestName))
    $squadPk3 = Get-GzdSquadAiPk3Path $game
    $squadIndex = [array]::IndexOf($hulk, $squadPk3)
    $texIndex = [array]::IndexOf($hulk, (Join-Path $game $script:GzdShTexName))
    $nashIndex = [array]::IndexOf($hulk, (Join-Path $game $script:GzdNashPk3Name))
    if ($testIndex -lt 0 -or $squadIndex -lt 0 -or $texIndex -lt 0 -or $nashIndex -lt 0) { throw 'Space Hulk launch is missing a required file' }
    if (-not ($testIndex -lt $squadIndex -and $squadIndex -lt $texIndex -and $texIndex -lt $nashIndex)) { throw 'Space Hulk load order is wrong' }
    if (-not (Test-GzdSquadAiPk3Layout $squadPk3)) { throw 'spacehulk_squad_ai.pk3 is missing root lumps' }
    if ($hulk -notcontains 'MAP03') { throw 'Space Hulk default launch does not warp to MAP03' }

    $hulkNoSquad = Get-GzdLaunchArgs -GameDir $game -Mode spacehulk -Extras @('nosquadai')
    if ($hulkNoSquad -contains $squadPk3) { throw 'NoSquadAI launch still loaded spacehulk_squad_ai.pk3' }
    $testIndex = [array]::IndexOf($hulkNoSquad, (Join-Path $game $script:GzdShTestName))
    $texIndex = [array]::IndexOf($hulkNoSquad, (Join-Path $game $script:GzdShTexName))
    if ($testIndex -lt 0 -or $texIndex -lt 0 -or -not ($testIndex -lt $texIndex)) { throw 'NoSquadAI launch order is wrong' }

    $hulkSargasso = Get-GzdLaunchArgs -GameDir $game -Mode spacehulk -MapPack sargasso
    $nashIndex = [array]::IndexOf($hulkSargasso, (Join-Path $game $script:GzdNashPk3Name))
    $wadIndex = [array]::IndexOf($hulkSargasso, (Join-Path (Join-Path $game 'maps') 'sargasso.wad'))
    if ($wadIndex -lt $nashIndex) { throw 'Space Hulk extra maps must load after NashGore' }
    if ($hulkSargasso -notcontains 'MAP04') { throw 'Sargasso launch does not warp to MAP04' }

    $hulkGenerated = Get-GzdLaunchArgs -GameDir $game -Mode spacehulk -MapPack generated
    $generatedWad = Join-Path $generatedDir 'spacehulk_run.wad'
    if ($hulkGenerated -notcontains $generatedWad) { throw 'Generated launch is missing spacehulk_run.wad' }
    if ($hulkGenerated -notcontains 'MAP01') { throw 'Generated launch does not warp to MAP01' }
    $squadIndex = [array]::IndexOf($hulkGenerated, $squadPk3)
    $genIndex = [array]::IndexOf($hulkGenerated, $generatedWad)
    if ($genIndex -lt $squadIndex) { throw 'Generated wad must load after the squad AI pk3' }

    Remove-Item -LiteralPath $generatedWad -Force
    $generatedPk3 = Join-Path $generatedDir 'spacehulk_run.pk3'
    Set-Content -LiteralPath $generatedPk3 -Value 'stub' -Encoding ascii
    $hulkGeneratedPk3 = Get-GzdLaunchArgs -GameDir $game -Mode spacehulk -MapPack generated
    if ($hulkGeneratedPk3 -notcontains $generatedPk3) { throw 'Generated launch is missing spacehulk_run.pk3' }
    if ($hulkGeneratedPk3 -contains $generatedWad) { throw 'Generated pk3 launch still requested the missing wad' }
    $genPk3Index = [array]::IndexOf($hulkGeneratedPk3, $generatedPk3)
    if ($genPk3Index -lt $squadIndex) { throw 'Generated pk3 must load after the squad AI pk3' }

    if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue) -and -not (Get-Command curl -ErrorAction SilentlyContinue)) {
        throw 'curl is required for the live URL checks.'
    }
    $curl = 'curl.exe'
    if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue)) { $curl = 'curl' }

    Write-Host 'Checking live GZDoom, Freedoom, Drive, and idgames URLs.'
    $gz = Join-Path $tmp $script:GzdWindowsName
    & $curl -fL --retry 4 --retry-delay 2 -A 'gzdoom' -o $gz $script:GzdWindowsUrl
    if ($LASTEXITCODE -ne 0) { throw "Download failed: $($script:GzdWindowsUrl)" }
    if (-not (Test-GzdDownload -Path $gz -Size $script:GzdWindowsSize -Sha256 $script:GzdWindowsSha256)) {
        throw 'GZDoom Windows zip did not match the pinned checksum.'
    }
    $fd = Join-Path $tmp $script:GzdFdName
    & $curl -fL --retry 4 --retry-delay 2 -A 'gzdoom' -o $fd $script:GzdFdUrl
    if ($LASTEXITCODE -ne 0) { throw "Download failed: $($script:GzdFdUrl)" }
    if (-not (Test-GzdDownload -Path $fd -Size $script:GzdFdSize -Sha256 $script:GzdFdSha256)) {
        throw 'Freedoom zip did not match the pinned checksum.'
    }
    $ddz = Join-Path $tmp $script:GzdDarkPk3Name
    & $curl -fL --retry 4 --retry-delay 2 -A 'gzdoom' -o $ddz $script:GzdDarkPk3Url
    if ($LASTEXITCODE -ne 0) { throw "Download failed: $($script:GzdDarkPk3Url)" }
    if (-not (Test-GzdDownload -Path $ddz -Size $script:GzdDarkPk3Size -Sha256 $script:GzdDarkPk3Sha256)) {
        throw 'DarkDoomZ pk3 did not match the pinned checksum.'
    }
    $sh = Join-Path $tmp $script:GzdShTestName
    & $curl -fL --retry 4 --retry-delay 2 -A 'Mozilla/5.0' -o $sh (Get-GzdDriveUrl $script:GzdShTestId)
    if ($LASTEXITCODE -ne 0) { throw 'Download failed: spacehulktest.pk3' }
    if (-not (Test-GzdDownload -Path $sh -Size $script:GzdShTestSize -Sha256 $script:GzdShTestSha256)) {
        throw 'spacehulktest.pk3 did not match the pinned checksum.'
    }
    $sht = Join-Path $tmp $script:GzdShTexName
    & $curl -fL --retry 4 --retry-delay 2 -A 'Mozilla/5.0' -o $sht (Get-GzdDriveUrl $script:GzdShTexId)
    if ($LASTEXITCODE -ne 0) { throw 'Download failed: spacehulktextures.pk3' }
    if (-not (Test-GzdDownload -Path $sht -Size $script:GzdShTexSize -Sha256 $script:GzdShTexSha256)) {
        throw 'spacehulktextures.pk3 did not match the pinned checksum.'
    }
    $oatb = Join-Path $tmp 'oatb.zip'
    $oatbUrl = (Get-GzdIdgamesUrls $script:GzdMapPacks.oatb.Path)[0]
    & $curl -fL --retry 4 --retry-delay 2 -A 'gzdoom' -o $oatb $oatbUrl
    if ($LASTEXITCODE -ne 0) { throw "Download failed: $oatbUrl" }
    if (-not (Test-GzdDownload -Path $oatb -Size $script:GzdMapPacks.oatb.Size -Sha256 $script:GzdMapPacks.oatb.Sha256)) {
        throw 'oatb.zip did not match the pinned checksum.'
    }
    Write-Host 'setup checks passed'
}
finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
