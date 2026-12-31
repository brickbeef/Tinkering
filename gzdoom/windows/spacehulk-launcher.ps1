# Battlefront-style Space Hulk 40k Campaign & Skirmish Launcher for UZDoom + Obsidian v20.
[CmdletBinding()]
param(
    [switch]$GenerateOnly,
    [switch]$DryRun,
    [ValidateSet('Campaign', 'Skirmish')]
    [string]$Mode = 'Campaign',
    [ValidateRange(1, 9)]
    [int]$SectorIndex = 1,
    [ValidateRange(0, 6)]
    [int]$MissionMode = 0,
    [ValidateSet('Space Hulk Corridors', 'Darktide Cathedral', 'Reactor Vertical', 'Mixed Hulk', 'Hive Underdeck', 'Landing Bay', 'Cathedral Nave', 'Sump & Coolant Tunnels', 'Promethium Foundry', 'Breached Void Deck', 'Warp-Tainted Basilica', 'Ork Scrap-Hulk', 'Hive Spire Fortress', 'Random Biome')]
    [string]$Architecture = 'Space Hulk Corridors',
    [ValidateRange(0, 2)]
    [int]$ForceType = 0,
    [ValidateRange(0, 4)]
    [int]$EnemyFaction = 0,
    [ValidateRange(0, 4)]
    [int]$Chapter = 0,
    [ValidateRange(0, 5)]
    [int]$Loadout = 0,
    [ValidateRange(0, 5)]
    [int]$MeleeLoadout = 0,
    [switch]$GuardAllies,
    [switch]$NoDynamicEvents,
    [string]$VetRanks = '',
    [ValidateRange(1, 3)]
    [int]$SwarmIntensity = 2,
    [ValidateSet('Pitch Black', 'Dim Gothic', 'Classic Lit')]
    [string]$Lighting = 'Dim Gothic',
    [ValidateRange(0, 4)]
    [int]$ReqPerk = 0,
    [ValidateSet(1, 3, 4)]
    [int]$OperationStages = 1,
    [switch]$NoPowerOutages,
    [string]$Seed = '',
    [switch]$ReplayLastSeed,
    [int]$FavoriteIndex = 0,
    [switch]$SaveLastSeedFavorite,
    [string]$FavoriteLabel = '',
    [ValidateRange(0, 4)]
    [int]$Mutator = 0,
    [ValidateSet('Auto', 'Compact', 'Standard', 'Large', 'Massive')]
    [string]$MapSizeOverride = 'Auto',
    [ValidateSet('Default', 'Pitch Black', 'Grimdark', 'Standard', 'Bright')]
    [string]$LightingMood = 'Default',
    [ValidateRange(1, 5)]
    [int]$SquadSize = 3,
    [ValidateRange(0, 2)]
    [int]$SquadStance = 0,
    [bool]$AiDirector = $true,
    [ValidateRange(0, 1)]
    [int]$BossIntensity = 0,
    [string]$PlayerClass = 'Tactical Terminator'
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')
if ((Get-SHPlayerClasses) -notcontains $PlayerClass) {
    throw ("Invalid -PlayerClass '{0}'. Valid classes: {1}" -f $PlayerClass, ((Get-SHPlayerClasses) -join ', '))
}
$script:SHAssetPickerUiLib = Join-Path $PSScriptRoot 'lib\AssetPickerUI.ps1'
if (Test-Path -LiteralPath $script:SHAssetPickerUiLib) { . $script:SHAssetPickerUiLib }

trap {
    $errText = ($_ | Out-String).Trim()
    Write-LauncherLog -Level 'ERROR' -Message ('Launcher error: ' + $errText + ' (line ' + $_.InvocationInfo.ScriptLineNumber + ')')
    if (-not ($GenerateOnly -or $DryRun)) {
        try {
            Add-Type -AssemblyName System.Windows.Forms
            [System.Windows.Forms.MessageBox]::Show(('The Space Hulk launcher hit an error:' + [Environment]::NewLine + [Environment]::NewLine + $errText + [Environment]::NewLine + [Environment]::NewLine + 'Details were saved to game\logs\launcher.log.'), 'Space Hulk Launcher Error', 'OK', 'Error') | Out-Null
        } catch { }
    }
    else {
        [Console]::Error.WriteLine('LAUNCHER_ERROR: ' + $errText)
    }
    break
}
Write-LauncherLog -Message ('Launcher started (pid {0})' -f $PID)


$script:MissionModes = @(
    @{ Id = 0; Name = 'Random Rotation (0)'; Short = 'Random Rotation' }
    @{ Id = 1; Name = 'Evac / Extraction (1)'; Short = 'Evac / Extraction' }
    @{ Id = 2; Name = 'Purge Nests (2)'; Short = 'Purge Nests' }
    @{ Id = 3; Name = 'Relic Recovery (3)'; Short = 'Relic Recovery' }
    @{ Id = 4; Name = 'Holdout / Last Stand (4)'; Short = 'Holdout / Last Stand' }
    @{ Id = 5; Name = 'Sector Assault - Battlefront (5)'; Short = 'Sector Assault' }
    @{ Id = 6; Name = 'Garrison Siege - Large Battle (6)'; Short = 'Garrison Siege' }
)

$script:ForceTypes = @(
    @{ Id = 0; Name = 'Terminator Squad (Heavy Boarding)'; Short = 'Terminator Squad' }
    @{ Id = 1; Name = 'Astartes Strike Force (Agile Marines)'; Short = 'Astartes Strike Force' }
    @{ Id = 2; Name = 'Combined Arms (Terminators + Tactical Marines)'; Short = 'Combined Arms' }
)

$script:EnemyFactions = @(
    @{ Id = 0; Name = 'Pure Genestealers (Classic Hulk)'; Short = 'Pure Genestealers' }
    @{ Id = 1; Name = 'Cult Uprising (Neophytes, Acolytes & Magi)'; Short = 'Cult Uprising' }
    @{ Id = 2; Name = 'Mixed Brood (50/50 Genestealers + Cultists)'; Short = 'Mixed Brood' }
    @{ Id = 3; Name = 'Chaos Warband (Traitor Marines, Cultists & Chaos Lord)'; Short = 'Chaos Warband' }
    @{ Id = 4; Name = 'Ork Boarding Party (Boyz, Nobz & Ork Warboss)'; Short = 'Ork Boarding Party' }
    @{ Id = 5; Name = 'Exterminatus (Chaos, Orks & Mixed Brood Combined)'; Short = 'Exterminatus' }
)


$script:Chapters = @(
    @{ Id = 0; Name = 'Dark Angels (Forest Green / Bone)'; Short = 'Dark Angels' }
    @{ Id = 1; Name = 'Blood Angels (Crimson / Gold)'; Short = 'Blood Angels' }
    @{ Id = 2; Name = 'Ultramarines (Cobalt Blue / Gold)'; Short = 'Ultramarines' }
    @{ Id = 3; Name = 'Space Wolves (Frost Grey / Yellow)'; Short = 'Space Wolves' }
    @{ Id = 4; Name = 'Black Templars (Obsidian Black / White)'; Short = 'Black Templars' }
)

$script:Loadouts = @(
    @{ Id = 0; Name = 'Class Default (Keep Weapon)'; Short = 'Class Default' }
    @{ Id = 1; Name = 'Heavy Assault (Assault Cannon)'; Short = 'Heavy Assault' }
    @{ Id = 2; Name = 'Purge (Heavy Flamer)'; Short = 'Purge' }
    @{ Id = 3; Name = 'Spearhead (Bolter + Cannon)'; Short = 'Spearhead' },
    @{ Id = 4; Name = 'Plasma Gun (SH_PlasmaGun)'; Short = 'Plasma Gun' },
    @{ Id = 5; Name = 'Melta Gun (SH_MeltaGun)'; Short = 'Melta Gun' }
)

function Test-IsWarfrontArch {
    param([string]$ArchName)
    return ($ArchName -in @('Hive Underdeck', 'Landing Bay', 'Cathedral Nave'))
}

$script:RequisitionPerks = @(
    @{ Id = 0; Name = 'None (Standard Issue)'; Short = 'None' }
    @{ Id = 1; Name = 'Reinforced Squad (+1 Allied Marine/Term)'; Short = 'Reinforced Squad' }
    @{ Id = 2; Name = 'Orbital Auspex (1.5x Radar + Early Alert)'; Short = 'Orbital Auspex' }
    @{ Id = 3; Name = 'Master-Crafted Weapons (+25% Dmg & Supp)'; Short = 'Master-Crafted' }
    @{ Id = 4; Name = 'Enhanced Narthecium (Fast Heal + Auto-Stimm)'; Short = 'Enhanced Narthecium' }
)

$script:SwarmPresets = @(
    @{ Level = 1; Name = 'Standard (1x)'; FloatMons = '6.0' }
    @{ Level = 2; Name = 'Relentless (2x-3x, Default)'; FloatMons = '10.0' }
    @{ Level = 3; Name = 'Overwhelming (3x+, 850 cap)'; FloatMons = '10.0' }
)

$script:ArchitecturePresets = Get-GzdArchitecturePresets
$script:ArchitectureNames = @($script:ArchitecturePresets.Keys) + @('Random Biome')

$script:LightingPresets = @{
    'Pitch Black' = @{
        float_overall_lighting_mult = '0.50'
        float_minimum_brightness    = '16'
        float_maximum_brightness    = '64'
    }
    'Dim Gothic' = @{
        float_overall_lighting_mult = '0.5'
        float_minimum_brightness    = '32'
        float_maximum_brightness    = '96'
    }
    'Classic Lit' = @{
        float_overall_lighting_mult = '0.85'
        float_minimum_brightness    = '80'
        float_maximum_brightness    = '160'
    }
}

$script:CampaignSectors = @(
    @{
        Index        = 1
        Theater      = 'THEATER I - SPACE HULK BOARDING'
        Title        = '1. Docking Bay'
        Code         = 'SEC-01 // OUTER HULL'
        MissionMode  = 2
        Architecture = 'Space Hulk Corridors'
        ForceType    = 0
        EnemyFaction = 0
        SwarmLevel   = 1
        Lighting     = 'Dim Gothic'
        Briefing     = 'Breach the outer docking bay and burn out the initial Genestealer brood nests before the boarding torpedo is overrun.'
    }
    @{
        Index        = 2
        Theater      = 'THEATER I - SPACE HULK BOARDING'
        Title        = '2. Apothecarium & Labs'
        Code         = 'SEC-02 // BIO-DECK'
        MissionMode  = 3
        Architecture = 'Space Hulk Corridors'
        ForceType    = 0
        EnemyFaction = 0
        SwarmLevel   = 2
        Lighting     = 'Dim Gothic'
        Briefing     = 'Recover lost gene-seed vaults and Chapter relics from the ruined medbay corridors while watching your rear against stalking packs.'
    }
    @{
        Index        = 3
        Theater      = 'THEATER I - SPACE HULK BOARDING'
        Title        = '3. Macro-Cargo Hold'
        Code         = 'SEC-03 // FREIGHT SPINE'
        MissionMode  = 4
        Architecture = 'Mixed Hulk'
        ForceType    = 0
        EnemyFaction = 0
        SwarmLevel   = 2
        Lighting     = 'Dim Gothic'
        Briefing     = 'Lock down the cargo transit node, weld the flank bulkheads, and survive escalating xenos waves pouring out of the container bays.'
    }
    @{
        Index        = 4
        Theater      = 'THEATER I - SPACE HULK BOARDING'
        Title        = '4. Plasma Reactor Deck'
        Code         = 'SEC-04 // CORE CONDUIT'
        MissionMode  = 1
        Architecture = 'Reactor Vertical'
        ForceType    = 0
        EnemyFaction = 2
        SwarmLevel   = 3
        Lighting     = 'Pitch Black'
        Briefing     = 'Navigate vertical reactor catwalks in near-total darkness and hold the extraction bay against mixed Genestealer and Cultist saboteurs.'
    }
    @{
        Index        = 5
        Theater      = 'THEATER I - SPACE HULK BOARDING'
        Title        = '5. Cathedral Bridge'
        Code         = 'SEC-05 // COMMAND NAVE'
        MissionMode  = 4
        Architecture = 'Darktide Cathedral'
        ForceType    = 0
        EnemyFaction = 2
        SwarmLevel   = 3
        Lighting     = 'Pitch Black'
        Briefing     = 'Final boarding purge of the gothic command cathedral. Seal the bulkheads, break the brood command, and unlock the planetary warfront.'
    }
    @{
        Index        = 6
        Theater      = 'THEATER II - HIVE && SPACEPORT WARFRONT'
        Title        = '6. Underdeck Breach'
        Code         = 'WAR-06 // HIVE UNDERDECK'
        MissionMode  = 5
        Architecture = 'Hive Underdeck'
        ForceType    = 1
        EnemyFaction = 1
        SwarmLevel   = 2
        Lighting     = 'Dim Gothic'
        Briefing     = 'Deploy as an agile Astartes Strike Force into the wide Hive Underdeck. Push through fortified Cultist gunlines and capture every strongpoint.'
    }
    @{
        Index        = 7
        Theater      = 'THEATER II - HIVE && SPACEPORT WARFRONT'
        Title        = '7. Starport Landing Pad'
        Code         = 'WAR-07 // LANDING BAY'
        MissionMode  = 6
        Architecture = 'Landing Bay'
        ForceType    = 2
        EnemyFaction = 2
        SwarmLevel   = 2
        Lighting     = 'Classic Lit'
        Briefing     = 'Lead a Combined Arms force of Terminators and allied Tactical Marines to hold the open Starport Landing Bay against 5 massive Mixed Brood siege waves.'
    }
    @{
        Index        = 8
        Theater      = 'THEATER II - HIVE && SPACEPORT WARFRONT'
        Title        = '8. Basilica Sanctum'
        Code         = 'WAR-08 // CATHEDRAL NAVE'
        MissionMode  = 5
        Architecture = 'Cathedral Nave'
        ForceType    = 2
        EnemyFaction = 1
        SwarmLevel   = 3
        Lighting     = 'Dim Gothic'
        Briefing     = 'Storm the vaulted Basilica Sanctum with Combined Arms squads, shattering Cult Magus strongpoints across the massive gothic nave.'
    }
    @{
        Index        = 9
        Theater      = 'THEATER II - HIVE && SPACEPORT WARFRONT'
        Title        = '9. Spire Overlord Citadel'
        Code         = 'WAR-09 // OVERLORD CITADEL'
        MissionMode  = 6
        Architecture = 'Cathedral Nave'
        ForceType    = 2
        EnemyFaction = 2
        SwarmLevel   = 3
        Lighting     = 'Dim Gothic'
        Briefing     = 'Final planetary stand. Command Terminators and Tactical Marines in the Spire Citadel against an Overwhelming Mixed Brood siege.'
    }
)

function Get-MissionModeLabel {
    param([int]$Id)
    foreach ($m in $script:MissionModes) { if ($m.Id -eq $Id) { return $m.Short } }
    return "Mode $Id"
}

function Get-ForceTypeLabel {
    param([int]$Id)
    foreach ($f in $script:ForceTypes) { if ($f.Id -eq $Id) { return $f.Short } }
    return "Force $Id"
}

function Get-EnemyFactionLabel {
    param([int]$Id)
    foreach ($e in $script:EnemyFactions) { if ($e.Id -eq $Id) { return $e.Short } }
    return "Faction $Id"
}

function Get-SwarmPreset {
    param([int]$Level)
    foreach ($s in $script:SwarmPresets) { if ($s.Level -eq $Level) { return $s } }
    return $script:SwarmPresets[1]
}

function Get-CampaignStatePath {
    param([string]$GameDir)
    $stateDir = Join-Path $GameDir 'state'
    if (-not (Test-Path -LiteralPath $stateDir)) { New-Item -ItemType Directory -Force -Path $stateDir | Out-Null }
    return (Join-Path $stateDir 'campaign.json')
}

function Get-LastRunLogPath {
    param([string]$GameDir)
    $stateDir = Join-Path $GameDir 'state'
    if (-not (Test-Path -LiteralPath $stateDir)) { New-Item -ItemType Directory -Force -Path $stateDir | Out-Null }
    return (Join-Path $stateDir 'last_run.log')
}

function Read-CampaignState {
    param([string]$GameDir)
    $path = Get-CampaignStatePath -GameDir $GameDir
    $default = [ordered]@{
        purged            = @()
        active            = 1
        requisitionPoints = 0
        activePerk        = 0
        chapter           = 0
        loadout           = 0
        squadRoster       = [ordered]@{}
        underAttack           = @()
        counterAttacksEnabled = $true
        pendingDeployment     = $null
        playerClass           = 'Tactical Terminator'
    }
    if (-not (Test-Path -LiteralPath $path)) { return $default }
    try {
        $raw = Get-Content -LiteralPath $path -Raw
        $parsed = $raw | ConvertFrom-Json
        $purgedList = @()
        if ($null -ne $parsed.purged) {
            foreach ($p in @($parsed.purged)) {
                $v = [int]$p
                if ($v -ge 1 -and $v -le $script:CampaignSectors.Count) { $purgedList += $v }
            }
        }
        $purgedUnique = @($purgedList | Sort-Object -Unique)
        $activeSec = if ($null -ne $parsed.active) { [int]$parsed.active } else { 1 }
        $rp = if ($null -ne $parsed.PSObject.Properties['requisitionPoints']) { [int]$parsed.requisitionPoints } else { $purgedUnique.Count }
        $perk = if ($null -ne $parsed.PSObject.Properties['activePerk']) { [Math]::Max(0, [Math]::Min(4, [int]$parsed.activePerk)) } else { 0 }
        $chap = if ($null -ne $parsed.PSObject.Properties['chapter']) { [Math]::Max(0, [Math]::Min(4, [int]$parsed.chapter)) } else { 0 }
        $load = if ($null -ne $parsed.PSObject.Properties['loadout']) { [Math]::Max(0, [Math]::Min(5, [int]$parsed.loadout)) } else { 0 }
        $roster = [ordered]@{}
        if ($null -ne $parsed.PSObject.Properties['squadRoster'] -and $null -ne $parsed.squadRoster) {
            foreach ($prop in $parsed.squadRoster.PSObject.Properties) {
                $rk = [int]$prop.Value.rank
                $rec = [bool]$prop.Value.recovering
                $roster[$prop.Name] = [ordered]@{ rank = [Math]::Max(0, [Math]::Min(2, $rk)); recovering = $rec }
            }
        }
        $uaList = @()
        if ($null -ne $parsed.PSObject.Properties['underAttack'] -and $null -ne $parsed.underAttack) {
            foreach ($u in @($parsed.underAttack)) {
                $uv = [int]$u
                if ($purgedUnique -contains $uv) { $uaList += $uv }
            }
        }
        $pending = $null
        if ($null -ne $parsed.PSObject.Properties['pendingDeployment'] -and $null -ne $parsed.pendingDeployment) {
            $pending = [ordered]@{
                sector    = [int]$parsed.pendingDeployment.sector
                isDefense = [bool]$parsed.pendingDeployment.isDefense
                logPath   = [string]$parsed.pendingDeployment.logPath
            }
        }
        return [ordered]@{
            purged            = $purgedUnique
            active            = [Math]::Max(1, [Math]::Min($script:CampaignSectors.Count, $activeSec))
            requisitionPoints = [Math]::Max(0, $rp)
            activePerk        = $perk
            chapter           = $chap
            loadout           = $load
            squadRoster       = $roster
            underAttack           = @($uaList | Sort-Object -Unique)
            counterAttacksEnabled = $(if ($null -ne $parsed.PSObject.Properties['counterAttacksEnabled']) { [bool]$parsed.counterAttacksEnabled } else { $true })
            pendingDeployment     = $pending
            playerClass           = $(if ($null -ne $parsed.PSObject.Properties['playerClass']) { Resolve-SHPlayerClass -Name ([string]$parsed.playerClass) } else { 'Tactical Terminator' })
        }
    }
    catch { return $default }
}

function Save-CampaignState {
    param([string]$GameDir, [System.Collections.IDictionary]$State)
    $path = Get-CampaignStatePath -GameDir $GameDir
    $json = $State | ConvertTo-Json -Depth 5
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($path, $json, $utf8NoBom)
}

function Get-SeedStateDir {
    param([string]$GameDir)
    $stateDir = Join-Path $GameDir 'state'
    if (-not (Test-Path -LiteralPath $stateDir)) { New-Item -ItemType Directory -Force -Path $stateDir | Out-Null }
    return $stateDir
}

function Get-LastSeedPath {
    param([string]$GameDir)
    return (Join-Path (Get-SeedStateDir -GameDir $GameDir) 'last_seed.json')
}

function Get-FavoriteSeedsPath {
    param([string]$GameDir)
    return (Join-Path (Get-SeedStateDir -GameDir $GameDir) 'favorite_seeds.json')
}

function Write-SeedJson {
    param([string]$Path, $Object)
    $json = ConvertTo-Json -InputObject $Object -Depth 6
    [System.IO.File]::WriteAllText($Path, $json, (New-Object System.Text.UTF8Encoding($false)))
}

function ConvertTo-SeedRecord {
    param($Obj)
    if ($null -eq $Obj) { return $null }
    $get = {
        param([string]$Name, $Default)
        if ($null -ne $Obj.PSObject.Properties[$Name] -and $null -ne $Obj.$Name) { return $Obj.$Name }
        return $Default
    }
    $seedVal = [string](& $get 'seed' '')
    if (-not $seedVal) { return $null }
    return [ordered]@{
        label        = [string](& $get 'label' '')
        seed         = $seedVal
        biome        = [string](& $get 'biome' 'Space Hulk Corridors')
        mode         = [string](& $get 'mode' 'Skirmish')
        missionMode  = [int](& $get 'missionMode' 0)
        enemyFaction = [int](& $get 'enemyFaction' 0)
        forceType    = [int](& $get 'forceType' 0)
        guardAllies  = [int](& $get 'guardAllies' 0)
        chapter      = [int](& $get 'chapter' 0)
        loadout      = [int](& $get 'loadout' 0)
        meleeLoadout = [Math]::Max(0, [Math]::Min(5, [int](& $get 'meleeLoadout' 0)))
        swarm        = [int](& $get 'swarm' 2)
        lighting     = [string](& $get 'lighting' 'Dim Gothic')
        mutator       = [int](& $get 'mutator' 0)
        mapSize       = [string](& $get 'mapSize' 'Auto')
        lightingMood  = [string](& $get 'lightingMood' 'Default')
        squadSize     = [Math]::Max(1, [Math]::Min(5, [int](& $get 'squadSize' 3)))
        squadStance   = [Math]::Max(0, [Math]::Min(2, [int](& $get 'squadStance' 0)))
        aiDirector    = [bool](& $get 'aiDirector' $true)
        bossIntensity = [Math]::Max(0, [Math]::Min(1, [int](& $get 'bossIntensity' 0)))
        playerClass   = Resolve-SHPlayerClass -Name ([string](& $get 'playerClass' ''))
        operationStages = $(if ([int](& $get 'operationStages' 1) -ge 4) { 4 } elseif ([int](& $get 'operationStages' 1) -eq 3) { 3 } else { 1 })
        powerOutages    = $(if ([int](& $get 'powerOutages' 1) -eq 0) { 0 } else { 1 })
        lore            = [int](& $get 'lore' 0)
        sector       = [int](& $get 'sector' 0)
        savedAt      = [string](& $get 'savedAt' '')
    }
}

function Read-LastSeed {
    param([string]$GameDir)
    $path = Get-LastSeedPath -GameDir $GameDir
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    try { return (ConvertTo-SeedRecord ((Get-Content -LiteralPath $path -Raw) | ConvertFrom-Json)) } catch { return $null }
}

function Save-LastSeed {
    param([string]$GameDir, [System.Collections.IDictionary]$Record)
    Write-SeedJson -Path (Get-LastSeedPath -GameDir $GameDir) -Object $Record
}

function Read-FavoriteSeeds {
    param([string]$GameDir)
    $path = Get-FavoriteSeedsPath -GameDir $GameDir
    $list = New-Object System.Collections.Generic.List[object]
    if (-not (Test-Path -LiteralPath $path)) { return ,$list }
    try {
        $parsed = (Get-Content -LiteralPath $path -Raw) | ConvertFrom-Json
        foreach ($item in @($parsed)) {
            $rec = ConvertTo-SeedRecord $item
            if ($null -ne $rec) { $list.Add($rec) }
        }
    } catch { }
    return ,$list
}

function Save-FavoriteSeeds {
    param([string]$GameDir, $List)
    $arr = New-Object System.Collections.Generic.List[object]
    if ($null -ne $List) { foreach ($item in $List) { $arr.Add($item) } }
    Write-SeedJson -Path (Get-FavoriteSeedsPath -GameDir $GameDir) -Object $arr.ToArray()
}

function Get-SeedAutoLabel {
    param([System.Collections.IDictionary]$Record)
    $modeTxt = Get-MissionModeLabel ([int]$Record.missionMode)
    if ([int]$Record.missionMode -eq 0) { $modeTxt = 'Random Mission' }
    return ('{0} - {1} {2} (seed {3})' -f $Record.biome, (Get-EnemyFactionLabel ([int]$Record.enemyFaction)), $modeTxt, $Record.seed)
}

function Add-LastSeedToFavorites {
    param([string]$GameDir, [string]$Label = '')
    $last = Read-LastSeed -GameDir $GameDir
    if ($null -eq $last) { throw 'No last seed recorded yet. Launch a mission first.' }
    $favs = Read-FavoriteSeeds -GameDir $GameDir
    $entry = [ordered]@{}
    foreach ($k in $last.Keys) { $entry[$k] = $last[$k] }
    $entry.label = if ($Label -and $Label.Trim()) { $Label.Trim() } else { Get-SeedAutoLabel -Record $last }
    $entry.savedAt = (Get-Date).ToString('s')
    $favs.Add($entry)
    Save-FavoriteSeeds -GameDir $GameDir -List $favs
    return $entry
}

function Format-SeedRecordLine {
    param([int]$Index, [System.Collections.IDictionary]$Record)
    $lbl = if ($Record.label) { $Record.label } else { Get-SeedAutoLabel -Record $Record }
    return ('[{0}] {1} | biome={2} seed={3} mode={4}/{5} force={6} faction={7} guard={8}' -f $Index, $lbl, $Record.biome, $Record.seed, $Record.mode, $Record.missionMode, $Record.forceType, $Record.enemyFaction, $Record.guardAllies)
}
function Format-VetRanksArg {
    param([System.Collections.IDictionary]$Roster)
    if ($null -eq $Roster -or $Roster.Count -eq 0) { return '' }
    $parts = New-Object System.Collections.Generic.List[string]
    foreach ($k in $Roster.Keys) {
        $entry = $Roster[$k]
        if ([bool]$entry.recovering) { $parts.Add(('{0}:R' -f $k)) }
        elseif ([int]$entry.rank -gt 0) { $parts.Add(('{0}:{1}' -f $k, [int]$entry.rank)) }
    }
    return ($parts -join ',')
}

function Format-SquadRosterSummary {
    param([System.Collections.IDictionary]$Roster)
    if ($null -eq $Roster -or $Roster.Count -eq 0) { return 'SQUAD VETERANS: Standard Roster (Survive operations to earn Veteran ranks)' }
    $vets = New-Object System.Collections.Generic.List[string]
    $rec = New-Object System.Collections.Generic.List[string]
    foreach ($k in $Roster.Keys) {
        $entry = $Roster[$k]
        if ([bool]$entry.recovering) { $rec.Add($k) }
        elseif ([int]$entry.rank -ge 2) { $vets.Add(($k + '(**)')) }
        elseif ([int]$entry.rank -eq 1) { $vets.Add(($k + '(*)')) }
    }
    $vTxt = if ($vets.Count -gt 0) { 'VETS: ' + ($vets -join ', ') } else { 'VETS: None yet' }
    if ($rec.Count -gt 0) { $vTxt += '  |  RECOVERING: ' + ($rec -join ', ') }
    return $vTxt
}

function Update-SquadRosterFromLog {
    param([System.Collections.IDictionary]$State, [string]$RawLog)
    if ($null -eq $State.squadRoster) { $State.squadRoster = [ordered]@{} }
    $roster = $State.squadRoster
    # Clear 1-mission recovery for brothers who sat out this mission
    foreach ($k in @($roster.Keys)) {
        if ([bool]$roster[$k].recovering) { $roster[$k].recovering = $false }
    }
    $sm = [regex]::Match($RawLog, '\[SQUAD_REPORT\]\s+([^\r\n]+)')
    if (-not $sm.Success) { return '' }
    $items = $sm.Groups[1].Value.Trim().Split(';')
    $promoted = 0
    $downed = 0
    foreach ($it in $items) {
        $kv = $it.Split('=')
        if ($kv.Count -ne 2) { continue }
        $name = $kv[0].Trim()
        $st = $kv[1].Trim().ToUpperInvariant()
        if (-not $name) { continue }
        if (-not $roster.Contains($name)) {
            $roster[$name] = [ordered]@{ rank = 0; recovering = $false }
        }
        if ($st -eq 'ALIVE') {
            $newR = [Math]::Min(2, [int]$roster[$name].rank + 1)
            if ($newR -gt [int]$roster[$name].rank) { $promoted++ }
            $roster[$name].rank = $newR
            $roster[$name].recovering = $false
        }
        elseif ($st -eq 'DOWN') {
            $roster[$name].recovering = $true
            $downed++
        }
    }
    if ($promoted -gt 0 -or $downed -gt 0) {
        return (' Squad: {0} promoted, {1} recovering.' -f $promoted, $downed)
    }
    return ''
}

function Resolve-CampaignVictoryLog {
    param([string]$GameDir, [System.Collections.IDictionary]$State)
    $pending = $State.pendingDeployment
    if ($null -eq $pending) { return $null }
    $logPath = [string]$pending.logPath
    if (-not $logPath -or -not (Test-Path -LiteralPath $logPath)) { return $null }

    $raw = ''
    try { $raw = Get-Content -LiteralPath $logPath -Raw -ErrorAction SilentlyContinue } catch { return $null }
    if (-not $raw) { return $null }

    $m = [regex]::Match($raw, '\[CAMPAIGN_VICTORY\]\s+sector=(\d+)')
    if (-not $m.Success) { return $null }

    $wonSector = [int]$m.Groups[1].Value
    if ($wonSector -ne [int]$pending.sector) { return $null }

    $totalSec = $script:CampaignSectors.Count
    $msg = ''
    if ([bool]$pending.isDefense) {
        $uaNext = @($State.underAttack | Where-Object { [int]$_ -ne $wonSector })
        $State.underAttack = $uaNext
        $State.requisitionPoints = [int]$State.requisitionPoints + 1
        $msg = ('COUNTER-ATTACK REPELLED on Sector {0}! +1 Bonus Requisition Point (Total: {1} RP).' -f $wonSector, $State.requisitionPoints)
    }
    else {
        $list = New-Object System.Collections.Generic.List[int]
        foreach ($p in @($State.purged)) { $list.Add([int]$p) }
        if (-not $list.Contains($wonSector)) {
            $list.Add($wonSector) | Out-Null
            $State.requisitionPoints = [int]$State.requisitionPoints + 1
        }
        $State.purged = @($list | Sort-Object -Unique)
        $next = [Math]::Min($totalSec, $wonSector + 1)
        $State.active = $next

        # Roll Brood Counter-Attack on an earlier purged sector if >= 2 purged and none active
        $caOn = if ($State.Contains('counterAttacksEnabled')) { [bool]$State.counterAttacksEnabled } else { $true }; if ($caOn -and $State.purged.Count -ge 2 -and @($State.underAttack).Count -eq 0) {
            $candidates = @($State.purged | Where-Object { [int]$_ -ne $wonSector })
            if ($candidates.Count -gt 0 -and ((Get-Random -Minimum 0 -Maximum 100) -lt 55)) {
                $targetSec = $candidates[(Get-Random -Minimum 0 -Maximum $candidates.Count)]
                $State.underAttack = @([int]$targetSec)
                $msg = ('AUTO-PURGED Sector {0}! +1 RP. ALERT: Brood Counter-Attack detected on Sector {1}!' -f $wonSector, $targetSec)
            }
        }
        if (-not $msg) {
            $msg = ('AUTO-PURGED Sector {0}! +1 Requisition Point (Total: {1} RP).' -f $wonSector, $State.requisitionPoints)
        }
    }

    $vetNote = Update-SquadRosterFromLog -State $State -RawLog $raw
    if ($vetNote) { $msg += $vetNote }
    $State.pendingDeployment = $null
    Save-CampaignState -GameDir $GameDir -State $State
    return $msg
}

function Build-ObsidianOverrides {
    param([string]$ArchName, [int]$SwarmLvl, [string]$LightName)
    $overrides = @{}
    if ($script:ArchitecturePresets.Contains($ArchName)) {
        $arch = $script:ArchitecturePresets[$ArchName]
        foreach ($k in $arch.Keys) { $overrides[$k] = $arch[$k] }
    }
    $light = $script:LightingPresets[$LightName]
    if ($light) { foreach ($k in $light.Keys) { $overrides[$k] = $light[$k] } }
    $swarm = Get-SwarmPreset -Level $SwarmLvl
    $overrides['float_mons'] = $swarm.FloatMons
    return $overrides
}

function Invoke-SpaceHulkDeploy {
    param(
        [string]$GameDir,
        [int]$MissionId,
        [string]$ArchName,
        [int]$ForceId = 0,
        [int]$FactionId = 0,
        [int]$SwarmLvl = 2,
        [string]$LightName = 'Dim Gothic',
        [int]$PerkId = 0,
        [int]$OpStages = 1,
        [int]$CampaignSec = 0,
        [int]$PowerOut = 1,
        [int]$ChapterId = 0,
        [int]$LoadoutId = 0,
        [int]$MeleeLoadoutId = 0,
        [int]$GuardFlag = 0,
        [int]$DynamicFlag = 1,
        [int]$MutatorId = 0,
        [string]$MapSize = 'Auto',
        [string]$LightMood = 'Default',
        [int]$SquadSz = 3,
        [int]$StanceId = 0,
        [bool]$DirectorOn = $true,
        [int]$BossInt = 0,
        [string]$VetRanksArg = '',
        [string]$PlayerClassName = 'Tactical Terminator',
        [string]$LogFilePath = '',
        [string]$MapSeed = '',
        [string]$RunMode = 'Skirmish',
        [int]$SectorIndexForSeed = 0,
        [switch]$OnlyGenerate,
        [switch]$IsDryRun,
        [scriptblock]$StatusCallback = $null
    )
    $report = {
        param([string]$msg)
        if ($StatusCallback) { & $StatusCallback $msg }
        Write-GzdLog $msg
    }

    $exe = Get-GzdSpaceHulkExe $GameDir
    if (-not $exe) { throw "UZDoom/GZDoom is not installed at $GameDir. Run windows\setup.ps1." }

    & $report 'Preparing Space Hulk 40k squad AI mod...'
    Install-GzdSquadAi -GameDir $GameDir | Out-Null

    # Blank seed: pick one now so the run can be replayed exactly later.
    if (-not $MapSeed -or -not $MapSeed.Trim()) { $MapSeed = New-GzdRandomSeed }
    $MapSeed = $MapSeed.Trim()
    $requestedArch = $ArchName
    $ArchName = Resolve-GzdBiomeName -ArchName $ArchName -Seed $MapSeed

    $overrides = Build-ObsidianOverrides -ArchName $ArchName -SwarmLvl $SwarmLvl -LightName $LightName
    $overrides = Get-GzdScaledObsidianOverrides -Overrides $overrides -Seed $MapSeed -MissionMode $MissionId -ForceType $ForceId -GuardAllies $GuardFlag -EnemyFaction $FactionId -MapSizeOverride $MapSize -LightingMood $LightMood
    $cfgPath = New-GzdTailoredObsidianConfig -GameDir $GameDir -Architecture $ArchName -Overrides $overrides
    & $report ('Wrote tailored Obsidian config: {0} ({1} / {2} / Swarm {3})' -f $cfgPath, $ArchName, $LightName, $SwarmLvl)
    $biomeNote = if ($requestedArch -eq 'Random Biome') { ' (Random Biome)' } else { '' }
    & $report ('MAP SEED: {0} | BIOME: {1}{2} | float_size={3} big_rooms={4} room_size_multiplier={5}' -f $MapSeed, $ArchName, $biomeNote, $overrides['float_size'], $(if ($overrides.ContainsKey('big_rooms')) { $overrides['big_rooms'] } else { 'default' }), $(if ($overrides.ContainsKey('room_size_multiplier')) { $overrides['room_size_multiplier'] } else { 'default' }))

    if (-not $IsDryRun -and -not $OnlyGenerate) {
        try {
            Save-LastSeed -GameDir $GameDir -Record ([ordered]@{
                label        = ''
                seed         = $MapSeed
                biome        = $ArchName
                mode         = $RunMode
                missionMode  = $MissionId
                enemyFaction = $FactionId
                forceType    = $ForceId
                guardAllies  = $GuardFlag
                chapter      = $ChapterId
                loadout      = $LoadoutId
                meleeLoadout = $MeleeLoadoutId
                swarm        = $SwarmLvl
                lighting     = $LightName
                mutator       = $MutatorId
                mapSize       = $MapSize
                lightingMood  = $LightMood
                squadSize     = $SquadSz
                squadStance   = $StanceId
                aiDirector    = $DirectorOn
                bossIntensity = $BossInt
                playerClass   = $PlayerClassName
                operationStages = $(if ([int]$OpStages -ge 4) { 4 } elseif ([int]$OpStages -eq 3) { 3 } else { 1 })
                powerOutages    = $(if ([int]$PowerOut -eq 0) { 0 } else { 1 })
                sector       = $(if ($SectorIndexForSeed -gt 0) { $SectorIndexForSeed } else { $CampaignSec })
                savedAt      = (Get-Date).ToString('s')
            })
        }
        catch { & $report ('Could not save last seed: ' + $_.Exception.Message) }
    }

    $engineLogPath = New-SHEngineLogPath -GameDir $GameDir
    $visLaunch = Get-SHVisualLaunchArgs -GameDir $GameDir
    Write-LauncherLog -GameDir $GameDir -Message ('Deploy requested ({0}, seed {1}) engine log {2}' -f $RunMode, $MapSeed, $engineLogPath)
    $launchArgs = Get-GzdLaunchArgs -GameDir $GameDir -Mode spacehulk -MapPack generated -Extras @('darkdoomz') -MissionMode $MissionId -SwarmLevel $SwarmLvl -ForceType $ForceId -EnemyFaction $FactionId -ReqPerk $PerkId -OperationStages $OpStages -CampaignSector $CampaignSec -PowerOutages $PowerOut -Chapter $ChapterId -Loadout $LoadoutId -MeleeLoadout $MeleeLoadoutId -GuardAllies $GuardFlag -DynamicEvents $DynamicFlag -Mutator $MutatorId -SquadSize $SquadSz -SquadStance $StanceId -AiDirector $DirectorOn -BossIntensity $BossInt -VetRanks $VetRanksArg -PlayerClass $PlayerClassName -LogFile $LogFilePath -EngineLog $engineLogPath -OverlayFiles @($visLaunch.Files) -ExtraSets @($visLaunch.Sets)
    $quoted = foreach ($item in $launchArgs) { if ($item -match '\s') { '"' + $item + '"' } else { $item } }

    if ($IsDryRun) {
        & $report ('DRY-RUN launch command: {0} {1}' -f $exe, ($quoted -join ' '))
        return [pscustomobject]@{ ConfigPath = $cfgPath; GeneratedMap = $null; LaunchArgs = $launchArgs; Process = $null; EngineLog = $engineLogPath }
    }

    & $report 'Generating 40k battle sectors with Obsidian v20...'
    $written = Invoke-GzdGenerateHulk -GameDir $GameDir -Seed $MapSeed -ConfigPath $cfgPath
    & $report ('Generated map pack: {0}' -f $written)

    if ($OnlyGenerate) {
        return [pscustomobject]@{ ConfigPath = $cfgPath; GeneratedMap = $written; LaunchArgs = $launchArgs; Process = $null; EngineLog = $engineLogPath }
    }

    if ($LogFilePath -and (Test-Path -LiteralPath $LogFilePath)) {
        Remove-Item -LiteralPath $LogFilePath -Force -ErrorAction SilentlyContinue
    }

    & $report 'Deploying Imperial forces into UZDoom...'
    $workDir = Split-Path -Parent $exe
    $stdoutTarget = if ($LogFilePath) { $LogFilePath } else { $engineLogPath }
    $stderrTarget = if ($LogFilePath) { ($engineLogPath -replace '\.log$', '.err.log') } else { ($stdoutTarget -replace '\.log$', '.err.log') }
    if (Test-Path -LiteralPath $stderrTarget) { Remove-Item -LiteralPath $stderrTarget -Force -ErrorAction SilentlyContinue }
    $proc = Start-Process -FilePath $exe -WorkingDirectory $workDir -ArgumentList ($quoted -join ' ') -RedirectStandardOutput $stdoutTarget -RedirectStandardError $stderrTarget -PassThru
    return [pscustomobject]@{ ConfigPath = $cfgPath; GeneratedMap = $written; LaunchArgs = $launchArgs; Process = $proc; EngineLog = $stdoutTarget; EngineErrLog = $stderrTarget }
}

$installDir = Get-GzdSavedInstall

# --- Favorite / last-seed CLI support ---
if ($SaveLastSeedFavorite -and -not ($GenerateOnly -or $DryRun) -and -not $ReplayLastSeed -and $FavoriteIndex -le 0) {
    $saved = Add-LastSeedToFavorites -GameDir $installDir -Label $FavoriteLabel
    Write-Output ('FAVORITE_SAVED {0}' -f $saved.label)
    exit 0
}

$script:ReplayRecord = $null
if ($FavoriteIndex -gt 0) {
    $favs = Read-FavoriteSeeds -GameDir $installDir
    if ($FavoriteIndex -gt $favs.Count) { throw ('FavoriteIndex {0} is out of range ({1} favorite seeds saved).' -f $FavoriteIndex, $favs.Count) }
    $script:ReplayRecord = $favs[$FavoriteIndex - 1]
}
elseif ($ReplayLastSeed) {
    $script:ReplayRecord = Read-LastSeed -GameDir $installDir
    if ($null -eq $script:ReplayRecord) { throw 'No last seed recorded yet. Launch a mission first.' }
}
if ($null -ne $script:ReplayRecord) {
    $rr = $script:ReplayRecord
    # Replayed runs launch as a skirmish with the exact saved settings so the
    # saved biome (not a campaign sector default) is reproduced.
    $Mode = 'Skirmish'
    $Seed = [string]$rr.seed
    $Architecture = [string]$rr.biome
    if (-not $script:ArchitecturePresets.Contains($Architecture)) { $Architecture = 'Space Hulk Corridors' }
    $MissionMode = [Math]::Max(0, [Math]::Min(6, [int]$rr.missionMode))
    $EnemyFaction = [Math]::Max(0, [Math]::Min(5, [int]$rr.enemyFaction))
    $ForceType = [Math]::Max(0, [Math]::Min(2, [int]$rr.forceType))
    $GuardAllies = ([int]$rr.guardAllies -eq 1)
    $Chapter = [Math]::Max(0, [Math]::Min(4, [int]$rr.chapter))
    $Loadout = [Math]::Max(0, [Math]::Min(5, [int]$rr.loadout))
    $SwarmIntensity = [Math]::Max(1, [Math]::Min(3, [int]$rr.swarm))
    if (@('Pitch Black', 'Dim Gothic', 'Classic Lit') -contains [string]$rr.lighting) { $Lighting = [string]$rr.lighting }
    if (-not $PSBoundParameters.ContainsKey('Mutator')) { $Mutator = [Math]::Max(0, [Math]::Min(4, [int]$rr.mutator)) }
    if ([int]$rr.operationStages -ge 4) { $OperationStages = 4 } elseif ([int]$rr.operationStages -eq 3) { $OperationStages = 3 } else { $OperationStages = 1 }
    if ([int]$rr.powerOutages -eq 0) { $NoPowerOutages = $true }
    if (@('Auto', 'Compact', 'Standard', 'Large', 'Massive') -contains [string]$rr.mapSize) { $MapSizeOverride = [string]$rr.mapSize }
    if (@('Default', 'Pitch Black', 'Grimdark', 'Standard', 'Bright') -contains [string]$rr.lightingMood) { $LightingMood = [string]$rr.lightingMood }
    $SquadSize = [Math]::Max(1, [Math]::Min(5, [int]$rr.squadSize))
    $SquadStance = [Math]::Max(0, [Math]::Min(2, [int]$rr.squadStance))
    $AiDirector = [bool]$rr.aiDirector
    $BossIntensity = [Math]::Max(0, [Math]::Min(1, [int]$rr.bossIntensity))
    $PlayerClass = Resolve-SHPlayerClass -Name ([string]$rr.playerClass)
    Write-Output ('REPLAY {0}' -f (Format-SeedRecordLine -Index ([Math]::Max(0, $FavoriteIndex)) -Record $rr))
}

# Headless CLI mode for automated verification (-GenerateOnly or -DryRun)
if ($GenerateOnly -or $DryRun) {
    if ($Mode -eq 'Campaign') {
        $sec = $script:CampaignSectors[$SectorIndex - 1]
        $pwr = if ($NoPowerOutages) { 0 } else { 1 }
        $gFlag = if ($GuardAllies -or (Test-IsWarfrontArch $sec.Architecture)) { 1 } else { 0 }
        $dFlag = if ($NoDynamicEvents) { 0 } else { 1 }
        $res = Invoke-SpaceHulkDeploy -GameDir $installDir -MissionId $sec.MissionMode -ArchName $sec.Architecture -ForceId $sec.ForceType -FactionId $sec.EnemyFaction -SwarmLvl $sec.SwarmLevel -LightName $sec.Lighting -PerkId $ReqPerk -OpStages $OperationStages -CampaignSec $sec.Index -PowerOut $pwr -ChapterId $Chapter -LoadoutId $Loadout -MeleeLoadoutId $MeleeLoadout -GuardFlag $gFlag -DynamicFlag $dFlag -MutatorId $Mutator -MapSize $MapSizeOverride -LightMood $LightingMood -SquadSz $SquadSize -StanceId $SquadStance -DirectorOn $AiDirector -BossInt $BossIntensity -VetRanksArg $VetRanks -PlayerClassName $PlayerClass -MapSeed $Seed -RunMode 'Campaign' -OnlyGenerate:$GenerateOnly -IsDryRun:$DryRun
        Write-Output ('CAMPAIGN_OK Sector={0} Mode={1} Force={2} Faction={3} Swarm={4} Map={5}' -f $sec.Title, $sec.MissionMode, $sec.ForceType, $sec.EnemyFaction, $sec.SwarmLevel, $res.GeneratedMap)
    }
    else {
        $pwr = if ($NoPowerOutages) { 0 } else { 1 }
        $gFlag = if ($GuardAllies -or (Test-IsWarfrontArch $Architecture)) { 1 } else { 0 }
        $dFlag = if ($NoDynamicEvents) { 0 } else { 1 }
        $res = Invoke-SpaceHulkDeploy -GameDir $installDir -MissionId $MissionMode -ArchName $Architecture -ForceId $ForceType -FactionId $EnemyFaction -SwarmLvl $SwarmIntensity -LightName $Lighting -PerkId $ReqPerk -OpStages $OperationStages -PowerOut $pwr -ChapterId $Chapter -LoadoutId $Loadout -MeleeLoadoutId $MeleeLoadout -GuardFlag $gFlag -DynamicFlag $dFlag -MutatorId $Mutator -MapSize $MapSizeOverride -LightMood $LightingMood -SquadSz $SquadSize -StanceId $SquadStance -DirectorOn $AiDirector -BossInt $BossIntensity -VetRanksArg $VetRanks -PlayerClassName $PlayerClass -MapSeed $Seed -RunMode 'Skirmish' -OnlyGenerate:$GenerateOnly -IsDryRun:$DryRun
        Write-Output ('SKIRMISH_OK Mode={0} Arch={1} Force={2} Faction={3} Swarm={4} Light={5} Map={6}' -f $MissionMode, $Architecture, $ForceType, $EnemyFaction, $SwarmIntensity, $Lighting, $res.GeneratedMap)
    }
    if ($SaveLastSeedFavorite) {
        $saved = Add-LastSeedToFavorites -GameDir $installDir -Label $FavoriteLabel
        Write-Output ('FAVORITE_SAVED {0}' -f $saved.label)
    }
    exit 0
}

# Interactive Dark-Themed WinForms GUI
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName Microsoft.VisualBasic
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
[System.Windows.Forms.Application]::SetUnhandledExceptionMode([System.Windows.Forms.UnhandledExceptionMode]::CatchException)
$shUiError = {
    param($sender, $e)
    $ex = $e.Exception
    Write-LauncherLog -Level 'ERROR' -Message ('UI error: ' + $ex.ToString())
    [System.Windows.Forms.MessageBox]::Show(('The Space Hulk launcher hit an error:' + [Environment]::NewLine + [Environment]::NewLine + $ex.Message + [Environment]::NewLine + [Environment]::NewLine + 'Details were saved to game\logs\launcher.log.'), 'Space Hulk Launcher Error', 'OK', 'Error') | Out-Null
}
[System.Windows.Forms.Application]::add_ThreadException($shUiError)
[System.AppDomain]::CurrentDomain.add_UnhandledException({
    param($sender, $e)
    Write-LauncherLog -Level 'ERROR' -Message ('Unhandled error: ' + [string]$e.ExceptionObject)
})

$colBg        = [System.Drawing.Color]::FromArgb(18, 22, 27)
$colPanel     = [System.Drawing.Color]::FromArgb(27, 34, 42)
$colCard      = [System.Drawing.Color]::FromArgb(34, 42, 52)
$colCardSel   = [System.Drawing.Color]::FromArgb(46, 56, 68)
$colGold      = [System.Drawing.Color]::FromArgb(216, 178, 72)
$colText      = [System.Drawing.Color]::FromArgb(230, 237, 243)
$colMuted     = [System.Drawing.Color]::FromArgb(148, 163, 184)
$colGreen     = [System.Drawing.Color]::FromArgb(46, 160, 67)
$colGreenText = [System.Drawing.Color]::FromArgb(86, 211, 100)
$colRed       = [System.Drawing.Color]::FromArgb(160, 42, 42)
$colBorder    = [System.Drawing.Color]::FromArgb(56, 68, 82)
$colCyan      = [System.Drawing.Color]::FromArgb(90, 195, 235)

$fontBanner = New-Object System.Drawing.Font('Consolas', 15, [System.Drawing.FontStyle]::Bold)
$fontTitle  = New-Object System.Drawing.Font('Segoe UI', 12, [System.Drawing.FontStyle]::Bold)
$fontHead   = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
$fontSmall  = New-Object System.Drawing.Font('Consolas', 8.5, [System.Drawing.FontStyle]::Bold)
$fontBody   = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Regular)
$fontMono   = New-Object System.Drawing.Font('Consolas', 9, [System.Drawing.FontStyle]::Regular)

$form = New-Object System.Windows.Forms.Form
$form.Text = 'SPACE HULK 40K - Galactic Conquest & Skirmish Command'
$form.Size = New-Object System.Drawing.Size(800, 790)
$form.MinimumSize = New-Object System.Drawing.Size(800, 790)
$form.MaximumSize = New-Object System.Drawing.Size(800, 790)
$form.StartPosition = 'CenterScreen'
$form.BackColor = $colBg
$form.ForeColor = $colText

$banner = New-Object System.Windows.Forms.Panel
$banner.Dock = 'Top'
$banner.Height = 62
$banner.BackColor = $colPanel
$form.Controls.Add($banner)

$lblBanner = New-Object System.Windows.Forms.Label
$lblBanner.Text = 'IMPERIUM 40K // SPACE HULK && WARFRONT COMMAND'
$lblBanner.Font = $fontBanner
$lblBanner.ForeColor = $colGold
$lblBanner.Location = New-Object System.Drawing.Point(18, 10)
$lblBanner.Size = New-Object System.Drawing.Size(750, 26)
$banner.Controls.Add($lblBanner)

$lblSub = New-Object System.Windows.Forms.Label
$lblSub.Text = 'UZDoom 5.0.5 + Obsidian v20  |  Terminators, Normal Astartes, Genestealer Cults && Large-Scale Battles'
$lblSub.Font = $fontMono
$lblSub.ForeColor = $colMuted
$lblSub.Location = New-Object System.Drawing.Point(20, 38)
$lblSub.Size = New-Object System.Drawing.Size(750, 18)
$banner.Controls.Add($lblSub)

$statusBar = New-Object System.Windows.Forms.Panel
$statusBar.Dock = 'Bottom'
$statusBar.Height = 32
$statusBar.BackColor = $colPanel
$form.Controls.Add($statusBar)

$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Text = 'Ready. Pick a sector or launch a Custom Skirmish.'
$lblStatus.Font = $fontMono
$lblStatus.ForeColor = $colMuted
$lblStatus.Location = New-Object System.Drawing.Point(14, 6)
$lblStatus.Size = New-Object System.Drawing.Size(420, 20)
$lblStatus.AutoEllipsis = $true
$lblStatus.AutoSize = $false
$statusBar.Controls.Add($lblStatus)

$lblMutator = New-Object System.Windows.Forms.Label
$lblMutator.Text = 'MISSION MUTATOR'
$lblMutator.Font = $fontSmall
$lblMutator.ForeColor = $colGold
$lblMutator.Location = New-Object System.Drawing.Point(442, 7)
$lblMutator.Size = New-Object System.Drawing.Size(108, 20)
$statusBar.Controls.Add($lblMutator)

$cmbMutator = New-Object System.Windows.Forms.ComboBox
$cmbMutator.DropDownStyle = 'DropDownList'
$cmbMutator.Font = $fontSmall
$cmbMutator.BackColor = $colCard
$cmbMutator.ForeColor = $colText
$cmbMutator.Location = New-Object System.Drawing.Point(554, 4)
$cmbMutator.Size = New-Object System.Drawing.Size(218, 24)
foreach ($mn in @('None', 'Lights Out', 'Hunting Grounds', 'Elite Vanguard', 'Ironman (No Regen)')) { [void]$cmbMutator.Items.Add($mn) }
$cmbMutator.SelectedIndex = 0
$statusBar.Controls.Add($cmbMutator)
$lblMutator.BringToFront()
$cmbMutator.BringToFront()
$cmbMutator.Add_SelectedIndexChanged({
    $script:Mutator = [Math]::Max(0, $cmbMutator.SelectedIndex)
})
$script:Mutator = 0

$setStatus = {
    param([string]$msg)
    $lblStatus.Text = $msg
    $form.Refresh()
    [System.Windows.Forms.Application]::DoEvents()
}

$tabs = New-Object System.Windows.Forms.TabControl
$tabs.Location = New-Object System.Drawing.Point(12, 72)
$tabs.Size = New-Object System.Drawing.Size(760, 646)
$tabs.Font = $fontHead
$form.Controls.Add($tabs)

$tabCampaign = New-Object System.Windows.Forms.TabPage
$tabCampaign.Text = '  Campaign (Galactic Conquest)  '
$tabCampaign.BackColor = $colBg
$tabs.TabPages.Add($tabCampaign)

$tabSkirmish = New-Object System.Windows.Forms.TabPage
$tabSkirmish.Text = '  Custom Skirmish  '
$tabSkirmish.BackColor = $colBg
$tabs.TabPages.Add($tabSkirmish)

# --- TAB 1: TWO-THEATER 9-SECTOR CAMPAIGN ---
$script:CampaignState = Read-CampaignState -GameDir $installDir
$script:SelectedSector = $script:CampaignState.active

$listPanel = New-Object System.Windows.Forms.Panel
$listPanel.Location = New-Object System.Drawing.Point(12, 12)
$listPanel.Size = New-Object System.Drawing.Size(288, 586)
$listPanel.BackColor = $colPanel
$listPanel.BorderStyle = 'FixedSingle'
$listPanel.AutoScroll = $true
$tabCampaign.Controls.Add($listPanel)

$sectorButtons = @{}
$yPos = 8
$lastTheater = ''
foreach ($sec in $script:CampaignSectors) {
    if ($sec.Theater -ne $lastTheater) {
        $lastTheater = $sec.Theater
        $thLbl = New-Object System.Windows.Forms.Label
        $thLbl.Text = $lastTheater
        $thLbl.Font = $fontSmall
        $thLbl.ForeColor = if ($sec.Index -le 5) { $colGold } else { $colCyan }
        $thLbl.Location = New-Object System.Drawing.Point(8, $yPos)
        $thLbl.Size = New-Object System.Drawing.Size(252, 18)
        $listPanel.Controls.Add($thLbl)
        $yPos += 20
    }
    $btn = New-Object System.Windows.Forms.Button
    $btn.FlatStyle = 'Flat'
    $btn.FlatAppearance.BorderSize = 1
    $btn.FlatAppearance.BorderColor = $colBorder
    $btn.Location = New-Object System.Drawing.Point(8, $yPos)
    $btn.Size = New-Object System.Drawing.Size(252, 38)
    $btn.TextAlign = 'MiddleLeft'
    $btn.Font = $fontHead
    $btn.Tag = $sec.Index
    $btn.BackColor = $colCard
    $btn.ForeColor = $colText
    $btn.Add_Click({
        param($sender, $e)
        $script:SelectedSector = [int]$sender.Tag
        & $refreshCampaignUi
    })
    $listPanel.Controls.Add($btn)
    $sectorButtons[$sec.Index] = $btn
    $yPos += 42
}

$detailPanel = New-Object System.Windows.Forms.Panel
$detailPanel.Location = New-Object System.Drawing.Point(312, 12)
$detailPanel.Size = New-Object System.Drawing.Size(428, 586)
$detailPanel.BackColor = $colPanel
$detailPanel.BorderStyle = 'FixedSingle'
$tabCampaign.Controls.Add($detailPanel)

$lblSecTheater = New-Object System.Windows.Forms.Label
$lblSecTheater.Font = $fontSmall
$lblSecTheater.ForeColor = $colCyan
$lblSecTheater.Location = New-Object System.Drawing.Point(16, 12)
$lblSecTheater.Size = New-Object System.Drawing.Size(394, 18)
$detailPanel.Controls.Add($lblSecTheater)

$lblSecCode = New-Object System.Windows.Forms.Label
$lblSecCode.Font = $fontMono
$lblSecCode.ForeColor = $colGold
$lblSecCode.Location = New-Object System.Drawing.Point(16, 32)
$lblSecCode.Size = New-Object System.Drawing.Size(394, 18)
$detailPanel.Controls.Add($lblSecCode)

$lblSecTitle = New-Object System.Windows.Forms.Label
$lblSecTitle.Font = $fontTitle
$lblSecTitle.ForeColor = $colText
$lblSecTitle.Location = New-Object System.Drawing.Point(16, 52)
$lblSecTitle.Size = New-Object System.Drawing.Size(394, 28)
$detailPanel.Controls.Add($lblSecTitle)

$lblSecMeta = New-Object System.Windows.Forms.Label
$lblSecMeta.Font = $fontMono
$lblSecMeta.ForeColor = $colMuted
$lblSecMeta.Location = New-Object System.Drawing.Point(16, 86)
$lblSecMeta.Size = New-Object System.Drawing.Size(394, 118)
$detailPanel.Controls.Add($lblSecMeta)

$lblSecBrief = New-Object System.Windows.Forms.Label
$lblSecBrief.Font = $fontBody
$lblSecBrief.ForeColor = $colText
$lblSecBrief.Location = New-Object System.Drawing.Point(16, 212)
$lblSecBrief.Size = New-Object System.Drawing.Size(394, 62)
$detailPanel.Controls.Add($lblSecBrief)

$lblCampRp = New-Object System.Windows.Forms.Label
$lblCampRp.Font = $fontSmall
$lblCampRp.ForeColor = $colGold
$lblCampVets = New-Object System.Windows.Forms.Label
$lblCampVets.Font = $fontSmall
$lblCampVets.ForeColor = $colCyan
$lblCampVets.Location = New-Object System.Drawing.Point(16, 276)
$lblCampVets.Size = New-Object System.Drawing.Size(394, 28)
$detailPanel.Controls.Add($lblCampVets)

$lblCampChLo = New-Object System.Windows.Forms.Label
$lblCampChLo.Text = 'CHAPTER && LOADOUT (ARMORY && VISUALS)'
$lblCampChLo.Font = $fontSmall
$lblCampChLo.ForeColor = $colMuted
$lblCampChLo.Location = New-Object System.Drawing.Point(16, 306)
$lblCampChLo.Size = New-Object System.Drawing.Size(394, 16)
$detailPanel.Controls.Add($lblCampChLo)

$lblCampChapter = New-Object System.Windows.Forms.Label
$lblCampChapter.Font = $fontSmall
$lblCampChapter.ForeColor = $colCyan
$lblCampChapter.Location = New-Object System.Drawing.Point(16, 326)
$lblCampChapter.Size = New-Object System.Drawing.Size(394, 34)
$lblCampChapter.AutoEllipsis = $true
$lblCampChapter.Cursor = [System.Windows.Forms.Cursors]::Hand
$lblCampChapter.Text = 'Chapter / Loadout: (click to edit in Armory & Visuals)'
$lblCampChapter.Add_Click({ $tabs.SelectedTab = $tabArmory })
$lblCampChapterTip = New-Object System.Windows.Forms.ToolTip
$lblCampChapterTip.SetToolTip($lblCampChapter, 'Edit Chapter, Class, Ranged & Melee Loadout in Armory & Visuals')
$detailPanel.Controls.Add($lblCampChapter)

$lblCampRp.Location = New-Object System.Drawing.Point(16, 368)
$lblCampRp.Size = New-Object System.Drawing.Size(244, 18)
$detailPanel.Controls.Add($lblCampRp)

$btnRpMinus = New-Object System.Windows.Forms.Button
$btnRpMinus.Text = '-50 RP'
$btnRpMinus.Font = $fontSmall
$btnRpMinus.FlatStyle = 'Flat'
$btnRpMinus.FlatAppearance.BorderSize = 1
$btnRpMinus.FlatAppearance.BorderColor = $colBorder
$btnRpMinus.BackColor = $colCard
$btnRpMinus.ForeColor = $colMuted
$btnRpMinus.Location = New-Object System.Drawing.Point(264, 365)
$btnRpMinus.Size = New-Object System.Drawing.Size(70, 21)
$detailPanel.Controls.Add($btnRpMinus)

$btnRpPlus = New-Object System.Windows.Forms.Button
$btnRpPlus.Text = '+50 RP'
$btnRpPlus.Font = $fontSmall
$btnRpPlus.FlatStyle = 'Flat'
$btnRpPlus.FlatAppearance.BorderSize = 1
$btnRpPlus.FlatAppearance.BorderColor = $colBorder
$btnRpPlus.BackColor = $colCard
$btnRpPlus.ForeColor = $colGold
$btnRpPlus.Location = New-Object System.Drawing.Point(340, 365)
$btnRpPlus.Size = New-Object System.Drawing.Size(70, 21)
$detailPanel.Controls.Add($btnRpPlus)

$cmbCampPerk = New-Object System.Windows.Forms.ComboBox
$cmbCampPerk.DropDownStyle = 'DropDownList'
$cmbCampPerk.Font = $fontBody
$cmbCampPerk.BackColor = $colCard
$cmbCampPerk.ForeColor = $colText
$cmbCampPerk.Location = New-Object System.Drawing.Point(16, 388)
$cmbCampPerk.Size = New-Object System.Drawing.Size(394, 24)
foreach ($pk in $script:RequisitionPerks) { [void]$cmbCampPerk.Items.Add($pk.Name) }
$cmbCampPerk.SelectedIndex = [Math]::Max(0, [Math]::Min(4, [int]$script:CampaignState.activePerk))
$cmbCampPerk.Add_SelectedIndexChanged({
    $script:CampaignState.activePerk = $cmbCampPerk.SelectedIndex
    Save-CampaignState -GameDir $installDir -State $script:CampaignState
})
$detailPanel.Controls.Add($cmbCampPerk)

$chkCampOp3 = New-Object System.Windows.Forms.CheckBox
$chkCampOp3.Text = '4-Stage Op (MAP01-04)'
$chkCampOp3.Font = $fontSmall
$chkCampOp3.ForeColor = $colCyan
$chkCampOp3.Location = New-Object System.Drawing.Point(16, 442)
$chkCampOp3.Size = New-Object System.Drawing.Size(176, 20)
$chkCampOp3.Checked = $false
$detailPanel.Controls.Add($chkCampOp3)

$chkCampPower = New-Object System.Windows.Forms.CheckBox
$chkCampPower.Text = 'Power Out'
$chkCampPower.Font = $fontSmall
$chkCampPower.ForeColor = $colMuted
$chkCampPower.Location = New-Object System.Drawing.Point(198, 442)
$chkCampPower.Size = New-Object System.Drawing.Size(92, 20)
$chkCampPower.Checked = $true
$detailPanel.Controls.Add($chkCampPower)

$chkCampCounterAtk = New-Object System.Windows.Forms.CheckBox
$chkCampCounterAtk.Text = 'Counter-Atk'
$chkCampCounterAtk.Font = $fontSmall
$chkCampCounterAtk.ForeColor = $colGold
$chkCampCounterAtk.Location = New-Object System.Drawing.Point(296, 442)
$chkCampCounterAtk.Size = New-Object System.Drawing.Size(114, 20)
$chkCampCounterAtk.Checked = $(if ($script:CampaignState.Contains('counterAttacksEnabled')) { [bool]$script:CampaignState.counterAttacksEnabled } else { $true })
$chkCampCounterAtk.Add_CheckedChanged({
    $script:CampaignState.counterAttacksEnabled = $chkCampCounterAtk.Checked
    if (-not $chkCampCounterAtk.Checked) { $script:CampaignState.underAttack = @() }
    Save-CampaignState -GameDir $installDir -State $script:CampaignState
})
$detailPanel.Controls.Add($chkCampCounterAtk)

$btnDeploySector = New-Object System.Windows.Forms.Button
$btnDeploySector.Text = 'DEPLOY TO SECTOR'
$btnDeploySector.Font = $fontTitle
$btnDeploySector.FlatStyle = 'Flat'
$btnDeploySector.FlatAppearance.BorderSize = 0
$btnDeploySector.BackColor = $colGreen
$btnDeploySector.ForeColor = [System.Drawing.Color]::White
$btnDeploySector.Location = New-Object System.Drawing.Point(16, 466)
$btnDeploySector.Size = New-Object System.Drawing.Size(394, 40)
$detailPanel.Controls.Add($btnDeploySector)

$btnMarkPurged = New-Object System.Windows.Forms.Button
$btnMarkPurged.Text = 'MARK PURGED'
$btnMarkPurged.Font = $fontHead
$btnMarkPurged.FlatStyle = 'Flat'
$btnMarkPurged.FlatAppearance.BorderSize = 1
$btnMarkPurged.FlatAppearance.BorderColor = $colBorder
$btnMarkPurged.BackColor = $colCard
$btnMarkPurged.ForeColor = $colGold
$btnMarkPurged.Location = New-Object System.Drawing.Point(16, 516)
$btnMarkPurged.Size = New-Object System.Drawing.Size(130, 36)
$detailPanel.Controls.Add($btnMarkPurged)

$btnSwitchTheater = New-Object System.Windows.Forms.Button
$btnSwitchTheater.Text = 'SWITCH THEATER'
$btnSwitchTheater.Font = $fontSmall
$btnSwitchTheater.FlatStyle = 'Flat'
$btnSwitchTheater.FlatAppearance.BorderSize = 1
$btnSwitchTheater.FlatAppearance.BorderColor = $colBorder
$btnSwitchTheater.BackColor = $colCard
$btnSwitchTheater.ForeColor = $colCyan
$btnSwitchTheater.Location = New-Object System.Drawing.Point(152, 516)
$btnSwitchTheater.Size = New-Object System.Drawing.Size(130, 36)
$detailPanel.Controls.Add($btnSwitchTheater)

$btnResetCampaign = New-Object System.Windows.Forms.Button
$btnResetCampaign.Text = 'RESET CAMPAIGN'
$btnResetCampaign.Font = $fontSmall
$btnResetCampaign.FlatStyle = 'Flat'
$btnResetCampaign.FlatAppearance.BorderSize = 1
$btnResetCampaign.FlatAppearance.BorderColor = $colBorder
$btnResetCampaign.BackColor = $colRed
$btnResetCampaign.ForeColor = [System.Drawing.Color]::White
$btnResetCampaign.Location = New-Object System.Drawing.Point(288, 516)
$btnResetCampaign.Size = New-Object System.Drawing.Size(122, 36)
$detailPanel.Controls.Add($btnResetCampaign)

$script:ActiveGameProc = $null

$refreshCampaignUi = {
    $purged = @($script:CampaignState.purged)
    $underAtk = @($script:CampaignState.underAttack)
    $totalSec = $script:CampaignSectors.Count
    $maxUnlocked = 1
    foreach ($sec in $script:CampaignSectors) {
        if ($purged -contains $sec.Index) {
            if (($sec.Index + 1) -gt $maxUnlocked) { $maxUnlocked = [Math]::Min($totalSec, $sec.Index + 1) }
        }
    }
    foreach ($sec in $script:CampaignSectors) {
        $btn = $sectorButtons[$sec.Index]
        $isPurged = ($purged -contains $sec.Index)
        $isAttacked = ($underAtk -contains $sec.Index)
        $isUnlocked = ($sec.Index -le $maxUnlocked) -or $isPurged
        $tag = if ($isAttacked) { '[UNDER ATTACK]' } elseif ($isPurged) { '[PURGED]' } elseif ($isUnlocked) { '[ACTIVE]' } else { '[LOCKED]' }
        $btn.Text = ('  {0}  {1}' -f $sec.Title, $tag)
        if ($sec.Index -eq $script:SelectedSector) {
            $btn.BackColor = $colCardSel
            $btn.FlatAppearance.BorderColor = if ($isAttacked) { $colRed } else { $colGold }
        }
        else {
            $btn.BackColor = $colCard
            $btn.FlatAppearance.BorderColor = if ($isAttacked) { $colRed } else { $colBorder }
        }
        if ($isAttacked) { $btn.ForeColor = [System.Drawing.Color]::FromArgb(255, 95, 95) }
        elseif ($isPurged) { $btn.ForeColor = $colGreenText }
        elseif ($isUnlocked) { $btn.ForeColor = $colGold }
        else { $btn.ForeColor = $colMuted }
    }
    $sel = $script:CampaignSectors[$script:SelectedSector - 1]
    $selPurged = ($purged -contains $sel.Index)
    $selAttacked = ($underAtk -contains $sel.Index)
    $selUnlocked = ($sel.Index -le $maxUnlocked) -or $selPurged
    $swarmP = Get-SwarmPreset -Level $sel.SwarmLevel
    $lblSecTheater.Text = if ($selAttacked) { $sel.Theater + '  //  BROOD COUNTER-ATTACK!' } else { $sel.Theater }
    $lblSecTheater.ForeColor = if ($selAttacked) { [System.Drawing.Color]::FromArgb(255, 95, 95) } else { $colCyan }
    $lblSecCode.Text = $sel.Code
    $lblSecTitle.Text = $sel.Title
    $nl = [Environment]::NewLine
    $effMode = if ($selAttacked) { 6 } else { $sel.MissionMode }
    $lblSecMeta.Text = ('MISSION:      {0}{6}FORCE:        {1}{6}FACTION:      {2}{6}ARCHITECTURE: {3}{6}SWARM:        {4}{6}LIGHTING:     {5}' -f (Get-MissionModeLabel $effMode), (Get-ForceTypeLabel $sel.ForceType), (Get-EnemyFactionLabel $sel.EnemyFaction), $sel.Architecture, $swarmP.Name, $sel.Lighting, $nl)
    $lblSecBrief.Text = if ($selAttacked) { 'ALERT: Xenos counter-offensive detected on this purged sector! Deploy for a Garrison Siege defense to secure +1 bonus Requisition Point.' } else { $sel.Briefing }
    $rp = [int]$script:CampaignState.requisitionPoints
    $lblCampRp.Text = ('REQUISITION PERK  | {0} RP' -f $rp)
    $lblCampVets.Text = Format-SquadRosterSummary -Roster $script:CampaignState.squadRoster
    $btnDeploySector.Enabled = $selUnlocked
    $btnDeploySector.Text = if ($selAttacked) { 'DEFEND SECTOR (GARRISON SIEGE)' } else { 'DEPLOY TO SECTOR' }
    $btnDeploySector.BackColor = if ($selAttacked) { $colRed } else { $colGreen }
    $btnMarkPurged.Enabled = $selUnlocked
    $btnMarkPurged.Text = if ($selPurged) { 'UNMARK PURGED' } else { 'MARK PURGED' }
}

$lblCampClass = New-Object System.Windows.Forms.Label
$lblCampClass.Text = 'SQUAD'
$lblCampClass.Font = $fontSmall
$lblCampClass.ForeColor = $colGold
$lblCampClass.Location = New-Object System.Drawing.Point(16, 419)
$lblCampClass.Size = New-Object System.Drawing.Size(56, 18)
$detailPanel.Controls.Add($lblCampClass)

$cmbCampSquadSize = New-Object System.Windows.Forms.ComboBox
$cmbCampSquadSize.DropDownStyle = 'DropDownList'
$cmbCampSquadSize.Font = $fontSmall
$cmbCampSquadSize.BackColor = $colCard
$cmbCampSquadSize.ForeColor = $colText
$cmbCampSquadSize.Location = New-Object System.Drawing.Point(224, 416)
$cmbCampSquadSize.Size = New-Object System.Drawing.Size(88, 22)
foreach ($ss in @('1 Bro', '2 Bros', '3 Bros', '4 Bros', '5 Bros')) { [void]$cmbCampSquadSize.Items.Add($ss) }
$savedCampSqSz = if ($script:CampaignState.Contains('squadSize') -and $null -ne $script:CampaignState.squadSize) { [int]$script:CampaignState.squadSize } else { 3 }
$cmbCampSquadSize.SelectedIndex = [Math]::Max(0, [Math]::Min(4, ($savedCampSqSz - 1)))
$cmbCampSquadSize.Add_SelectedIndexChanged({
    $script:CampaignState.squadSize = $cmbCampSquadSize.SelectedIndex + 1
    Save-CampaignState -GameDir $installDir -State $script:CampaignState
})
$detailPanel.Controls.Add($cmbCampSquadSize)

$cmbCampStance = New-Object System.Windows.Forms.ComboBox
$cmbCampStance.DropDownStyle = 'DropDownList'
$cmbCampStance.Font = $fontSmall
$cmbCampStance.BackColor = $colCard
$cmbCampStance.ForeColor = $colText
$cmbCampStance.Location = New-Object System.Drawing.Point(318, 416)
$cmbCampStance.Size = New-Object System.Drawing.Size(92, 22)
foreach ($st in @('Balanced', 'Aggressive', 'Defensive')) { [void]$cmbCampStance.Items.Add($st) }
$savedCampStance = if ($script:CampaignState.Contains('squadStance') -and $null -ne $script:CampaignState.squadStance) { [int]$script:CampaignState.squadStance } else { 0 }
$cmbCampStance.SelectedIndex = [Math]::Max(0, [Math]::Min(2, $savedCampStance))
$cmbCampStance.Add_SelectedIndexChanged({
    $script:CampaignState.squadStance = $cmbCampStance.SelectedIndex
    Save-CampaignState -GameDir $installDir -State $script:CampaignState
})
$detailPanel.Controls.Add($cmbCampStance)

$btnDeploySector.Add_Click({
    $sel = $script:CampaignSectors[$script:SelectedSector - 1]
    $isDefense = (@($script:CampaignState.underAttack) -contains $sel.Index)
    $effMission = if ($isDefense) { 6 } else { $sel.MissionMode }
    $perkId = [Math]::Max(0, $cmbCampPerk.SelectedIndex)
    $opStages = if ($chkCampOp3.Checked -and -not $isDefense) { 4 } else { 1 }
    $pwrFlag = if ($chkCampPower.Checked) { 1 } else { 0 }
    $logPath = Get-LastRunLogPath -GameDir $installDir
    $btnDeploySector.Enabled = $false
    $btnMarkPurged.Enabled = $false
    try {
        $script:CampaignState.pendingDeployment = [ordered]@{
            sector    = $sel.Index
            isDefense = $isDefense
            logPath   = $logPath
        }
        Save-CampaignState -GameDir $installDir -State $script:CampaignState
        $campChapter = 0
        $campLoadout = [Math]::Max(0, $cmbArmoryLoadout.SelectedIndex)
        $campMelee = [Math]::Max(0, $cmbArmoryMelee.SelectedIndex)
        $campClass = [string]$cmbArmoryClass.SelectedItem
        $campSquadSz = [Math]::Max(1, [Math]::Min(5, ($cmbCampSquadSize.SelectedIndex + 1)))
        $campStance = [Math]::Max(0, $cmbCampStance.SelectedIndex)
        $campGuard = if (Test-IsWarfrontArch $sel.Architecture) { 1 } else { 0 }
        $campVets = Format-VetRanksArg -Roster $script:CampaignState.squadRoster
        $dep = Invoke-SpaceHulkDeploy -GameDir $installDir -MissionId $effMission -ArchName $sel.Architecture -ForceId $sel.ForceType -FactionId $sel.EnemyFaction -SwarmLvl $sel.SwarmLevel -LightName $sel.Lighting -PerkId $perkId -OpStages $opStages -CampaignSec $sel.Index -PowerOut $pwrFlag -ChapterId $campChapter -LoadoutId $campLoadout -MeleeLoadoutId $campMelee -GuardFlag $campGuard -DynamicFlag 1 -MutatorId ([Math]::Max(0, $cmbMutator.SelectedIndex)) -SquadSz $campSquadSz -StanceId $campStance -VetRanksArg $campVets -PlayerClassName $campClass -LogFilePath $logPath -RunMode 'Campaign' -StatusCallback $setStatus
        if ($dep.Process) { $script:WatchedRuns.Add([pscustomobject]@{ Process = $dep.Process; EngineLog = $dep.EngineLog; EngineErrLog = $dep.EngineErrLog }) }
        $script:ActiveGameProc = $dep.Process
        $modeTag = if ($isDefense) { 'DEFENSE SIEGE' } else { Get-MissionModeLabel $effMission }
        & $setStatus ('DEPLOYED: {0} ({1} | Auto-Purge watching UZDoom...)' -f $sel.Title, $modeTag)
    }
    catch {
        Write-LauncherLog -GameDir $installDir -Level 'ERROR' -Message ('Campaign deploy failed: ' + $_.Exception.ToString())
        [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Deployment Error', 'OK', 'Error') | Out-Null
        & $setStatus ('ERROR: ' + $_.Exception.Message)
    }
    finally {
        & $refreshCampaignUi
    }
})

$btnRpMinus.Add_Click({
    $script:CampaignState.requisitionPoints = [Math]::Max(0, ([int]$script:CampaignState.requisitionPoints - 50))
    Save-CampaignState -GameDir $installDir -State $script:CampaignState
    & $refreshCampaignUi
    & $setStatus ('Requisition Points adjusted: {0} RP' -f $script:CampaignState.requisitionPoints)
})

$btnRpPlus.Add_Click({
    $script:CampaignState.requisitionPoints = [int]$script:CampaignState.requisitionPoints + 50
    Save-CampaignState -GameDir $installDir -State $script:CampaignState
    & $refreshCampaignUi
    & $setStatus ('Requisition Points adjusted: {0} RP' -f $script:CampaignState.requisitionPoints)
})

$btnSwitchTheater.Add_Click({
    $script:SelectedSector = if ($script:SelectedSector -le 5) { 6 } else { 1 }
    $script:CampaignState.active = $script:SelectedSector
    Save-CampaignState -GameDir $installDir -State $script:CampaignState
    & $refreshCampaignUi
    $sec = $script:CampaignSectors | Where-Object { $_.Index -eq $script:SelectedSector } | Select-Object -First 1
    if ($sec) { & $setStatus ('Switched to {0} (Sector {1}: {2})' -f $sec.Theater, $sec.Index, $sec.Title) }
})

$btnMarkPurged.Add_Click({
    $idx = $script:SelectedSector
    $totalSec = $script:CampaignSectors.Count
    $list = New-Object System.Collections.Generic.List[int]
    foreach ($p in @($script:CampaignState.purged)) { $list.Add([int]$p) }
    if ($list.Contains($idx)) {
        $list.Remove($idx) | Out-Null
        $script:CampaignState.active = $idx
    }
    else {
        $list.Add($idx) | Out-Null
        $next = [Math]::Min($totalSec, $idx + 1)
        $script:CampaignState.active = $next
        $script:SelectedSector = $next
    }
    $script:CampaignState.purged = @($list | Sort-Object -Unique)
    Save-CampaignState -GameDir $installDir -State $script:CampaignState
    & $refreshCampaignUi
    & $setStatus ('Campaign progress saved ({0}/{1} sectors purged).' -f $script:CampaignState.purged.Count, $totalSec)
})

$btnResetCampaign.Add_Click({
    $ans = [System.Windows.Forms.MessageBox]::Show('Reset all Space Hulk & Warfront campaign sector progress back to Sector 1?', 'Reset Campaign', 'YesNo', 'Warning')
    if ($ans -eq 'Yes') {
        $script:CampaignState = [ordered]@{ purged = @(); active = 1; requisitionPoints = 0; activePerk = 0; chapter = 0; loadout = 0; squadRoster = [ordered]@{}; underAttack = @(); counterAttacksEnabled = $true; pendingDeployment = $null; playerClass = 'Tactical Terminator' }
        $cmbCampPerk.SelectedIndex = 0
        $script:SelectedSector = 1
        Save-CampaignState -GameDir $installDir -State $script:CampaignState
        & $refreshCampaignUi
        & $setStatus 'Campaign reset to Sector 1: Docking Bay.'
    }
})

$startupMsg = Resolve-CampaignVictoryLog -GameDir $installDir -State $script:CampaignState
if ($startupMsg) {
    $script:SelectedSector = $script:CampaignState.active
    & $setStatus $startupMsg
}
& $refreshCampaignUi

$victoryTimer = New-Object System.Windows.Forms.Timer
$victoryTimer.Interval = 2000
$victoryTimer.Add_Tick({
    if ($null -ne $script:ActiveGameProc) {
        if ($script:ActiveGameProc.HasExited) {
            $script:ActiveGameProc = $null
            $vMsg = Resolve-CampaignVictoryLog -GameDir $installDir -State $script:CampaignState
            if ($vMsg) {
                $script:SelectedSector = $script:CampaignState.active
                & $refreshCampaignUi
                & $setStatus $vMsg
            }
        }
    }
})
$victoryTimer.Start()

# --- TAB 2: CUSTOM SKIRMISH ---
$skPanel = New-Object System.Windows.Forms.Panel
$skPanel.Location = New-Object System.Drawing.Point(20, 8)
$skPanel.Size = New-Object System.Drawing.Size(712, 520)
$skPanel.BackColor = $colPanel
$skPanel.BorderStyle = 'FixedSingle'
$tabSkirmish.Controls.Add($skPanel)

function Add-SkirmishRow {
    param([int]$Y, [string]$LabelText, [System.Windows.Forms.Control]$Ctrl)
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $LabelText
    $lbl.Font = $fontSmall
    $lbl.ForeColor = $colGold
    $lbl.Location = New-Object System.Drawing.Point(18, ($Y + 4))
    $lbl.Size = New-Object System.Drawing.Size(218, 20)
    $skPanel.Controls.Add($lbl)

    $Ctrl.Location = New-Object System.Drawing.Point(240, $Y)
    $Ctrl.Size = New-Object System.Drawing.Size(450, 24)
    $Ctrl.Font = $fontSmall
    $Ctrl.BackColor = $colCard
    $Ctrl.ForeColor = $colText
    $skPanel.Controls.Add($Ctrl)
}

function Add-SkirmishPairRow {
    param([int]$Y, [string]$Label1, [System.Windows.Forms.Control]$Ctrl1, [string]$Label2, [System.Windows.Forms.Control]$Ctrl2)
    $l1 = New-Object System.Windows.Forms.Label
    $l1.Text = $Label1; $l1.Font = $fontSmall; $l1.ForeColor = $colGold
    $l1.Location = New-Object System.Drawing.Point(18, ($Y + 4)); $l1.Size = New-Object System.Drawing.Size(115, 20)
    $skPanel.Controls.Add($l1)

    $Ctrl1.Location = New-Object System.Drawing.Point(136, $Y); $Ctrl1.Size = New-Object System.Drawing.Size(206, 24)
    $Ctrl1.Font = $fontSmall; $Ctrl1.BackColor = $colCard; $Ctrl1.ForeColor = $colText
    $skPanel.Controls.Add($Ctrl1)

    $l2 = New-Object System.Windows.Forms.Label
    $l2.Text = $Label2; $l2.Font = $fontSmall; $l2.ForeColor = $colGold
    $l2.Location = New-Object System.Drawing.Point(356, ($Y + 4)); $l2.Size = New-Object System.Drawing.Size(116, 20)
    $skPanel.Controls.Add($l2)

    $Ctrl2.Location = New-Object System.Drawing.Point(476, $Y); $Ctrl2.Size = New-Object System.Drawing.Size(214, 24)
    $Ctrl2.Font = $fontSmall; $Ctrl2.BackColor = $colCard; $Ctrl2.ForeColor = $colText
    $skPanel.Controls.Add($Ctrl2)
}

$cmbMission = New-Object System.Windows.Forms.ComboBox
$cmbMission.DropDownStyle = 'DropDownList'
foreach ($m in $script:MissionModes) { [void]$cmbMission.Items.Add($m.Name) }
$cmbMission.SelectedIndex = 0
Add-SkirmishRow -Y 10 -LabelText 'MISSION MODE' -Ctrl $cmbMission

$cmbArch = New-Object System.Windows.Forms.ComboBox
$cmbArch.DropDownStyle = 'DropDownList'
foreach ($a in $script:ArchitectureNames) { [void]$cmbArch.Items.Add($a) }
$cmbArch.SelectedIndex = 0
Add-SkirmishRow -Y 42 -LabelText 'MAP ARCHITECTURE' -Ctrl $cmbArch

$cmbForce = New-Object System.Windows.Forms.ComboBox
$cmbForce.DropDownStyle = 'DropDownList'
foreach ($f in $script:ForceTypes) { [void]$cmbForce.Items.Add($f.Name) }
$cmbForce.SelectedIndex = 0
Add-SkirmishRow -Y 74 -LabelText 'IMPERIAL FORCE' -Ctrl $cmbForce

$cmbFaction = New-Object System.Windows.Forms.ComboBox
$cmbFaction.DropDownStyle = 'DropDownList'
foreach ($ef in $script:EnemyFactions) { [void]$cmbFaction.Items.Add($ef.Name) }
$cmbFaction.SelectedIndex = 0
Add-SkirmishRow -Y 106 -LabelText 'ENEMY FACTION' -Ctrl $cmbFaction

$cmbSwarm = New-Object System.Windows.Forms.ComboBox
$cmbSwarm.DropDownStyle = 'DropDownList'
foreach ($s in $script:SwarmPresets) { [void]$cmbSwarm.Items.Add($s.Name) }
$cmbSwarm.SelectedIndex = 1
Add-SkirmishRow -Y 138 -LabelText 'SWARM INTENSITY' -Ctrl $cmbSwarm

$lblSkChapter = New-Object System.Windows.Forms.Label
$lblSkChapter.Font = $fontSmall
$lblSkChapter.ForeColor = $colCyan
$lblSkChapter.Cursor = [System.Windows.Forms.Cursors]::Hand
$lblSkChapter.Text = 'Chapter / Loadout: (click to edit in Armory & Visuals)'
$lblSkChapter.Add_Click({ $tabs.SelectedTab = $tabArmory })
Add-SkirmishRow -Y 170 -LabelText 'CHAPTER && LOADOUT' -Ctrl $lblSkChapter
$lblSkChapter.BackColor = $skPanel.BackColor
$lblSkChapter.ForeColor = $colCyan
$lblSkChapter.TextAlign = 'MiddleLeft'
$lblSkChapter.Size = New-Object System.Drawing.Size(450, 28)

$txtSeed = New-Object System.Windows.Forms.TextBox
$txtSeed.BorderStyle = 'FixedSingle'
Add-SkirmishRow -Y 266 -LabelText 'OPTIONAL SEED (BLANK=RNG)' -Ctrl $txtSeed

$cmbSkPerk = New-Object System.Windows.Forms.ComboBox
$cmbSkPerk.DropDownStyle = 'DropDownList'
foreach ($pk in $script:RequisitionPerks) { [void]$cmbSkPerk.Items.Add($pk.Name) }
$cmbSkPerk.SelectedIndex = 0
Add-SkirmishRow -Y 298 -LabelText 'REQUISITION PERK' -Ctrl $cmbSkPerk

$cmbSkMapSize = New-Object System.Windows.Forms.ComboBox
$cmbSkMapSize.DropDownStyle = 'DropDownList'
foreach ($ms in @('Auto', 'Compact', 'Standard', 'Large', 'Massive')) { [void]$cmbSkMapSize.Items.Add($ms) }
$cmbSkMapSize.SelectedIndex = 0

$cmbSkLightMood = New-Object System.Windows.Forms.ComboBox
$cmbSkLightMood.DropDownStyle = 'DropDownList'
foreach ($lm in @('Default', 'Pitch Black', 'Grimdark', 'Standard', 'Bright')) { [void]$cmbSkLightMood.Items.Add($lm) }
$cmbSkLightMood.SelectedIndex = 0
Add-SkirmishPairRow -Y 330 -Label1 'MAP SIZE' -Ctrl1 $cmbSkMapSize -Label2 'LIGHTING MOOD' -Ctrl2 $cmbSkLightMood

$cmbSkSquadSize = New-Object System.Windows.Forms.ComboBox
$cmbSkSquadSize.DropDownStyle = 'DropDownList'
foreach ($ss in @('1 (Solo+1)', '2 Brothers', '3 Brothers', '4 Brothers', '5 Brothers')) { [void]$cmbSkSquadSize.Items.Add($ss) }
$cmbSkSquadSize.SelectedIndex = 2

$cmbSkStance = New-Object System.Windows.Forms.ComboBox
$cmbSkStance.DropDownStyle = 'DropDownList'
foreach ($st in @('Balanced', 'Aggressive', 'Defensive')) { [void]$cmbSkStance.Items.Add($st) }
$cmbSkStance.SelectedIndex = 0
Add-SkirmishPairRow -Y 362 -Label1 'SQUAD SIZE' -Ctrl1 $cmbSkSquadSize -Label2 'SQUAD STANCE' -Ctrl2 $cmbSkStance

$cmbSkBossInt = New-Object System.Windows.Forms.ComboBox
$cmbSkBossInt.DropDownStyle = 'DropDownList'
foreach ($bi in @('Standard', 'Relentless (+25% / 2x)')) { [void]$cmbSkBossInt.Items.Add($bi) }
$cmbSkBossInt.SelectedIndex = 0

$chkSkDirector = New-Object System.Windows.Forms.CheckBox
$chkSkDirector.Text = 'Adaptive AI Director'
$chkSkDirector.Font = $fontSmall
$chkSkDirector.ForeColor = $colCyan
$chkSkDirector.Location = New-Object System.Drawing.Point(476, 396)
$chkSkDirector.Size = New-Object System.Drawing.Size(214, 22)
$chkSkDirector.Checked = $true
$skPanel.Controls.Add($chkSkDirector)

$lblBi = New-Object System.Windows.Forms.Label
$lblBi.Text = 'BOSS INTENSITY'; $lblBi.Font = $fontSmall; $lblBi.ForeColor = $colGold
$lblBi.Location = New-Object System.Drawing.Point(18, 398); $lblBi.Size = New-Object System.Drawing.Size(115, 20)
$skPanel.Controls.Add($lblBi)
$cmbSkBossInt.Location = New-Object System.Drawing.Point(136, 394); $cmbSkBossInt.Size = New-Object System.Drawing.Size(206, 24)
$cmbSkBossInt.Font = $fontSmall; $cmbSkBossInt.BackColor = $colCard; $cmbSkBossInt.ForeColor = $colText
$skPanel.Controls.Add($cmbSkBossInt)

$chkSkOp3 = New-Object System.Windows.Forms.CheckBox
$chkSkOp3.Text = '4-Stage Linked Op (MAP01->04)'
$chkSkOp3.Font = $fontSmall
$chkSkOp3.ForeColor = $colCyan
$chkSkOp3.Location = New-Object System.Drawing.Point(18, 426)
$chkSkOp3.Size = New-Object System.Drawing.Size(228, 20)
$chkSkOp3.Checked = $false
$skPanel.Controls.Add($chkSkOp3)

$chkSkPower = New-Object System.Windows.Forms.CheckBox
$chkSkPower.Text = 'Power Outages'
$chkSkPower.Font = $fontSmall
$chkSkPower.ForeColor = $colMuted
$chkSkPower.Location = New-Object System.Drawing.Point(254, 426)
$chkSkPower.Size = New-Object System.Drawing.Size(130, 20)
$chkSkPower.Checked = $true
$skPanel.Controls.Add($chkSkPower)

$chkSkGuard = New-Object System.Windows.Forms.CheckBox
$chkSkGuard.Text = 'Imperial Guard / PDF Allies'
$chkSkGuard.Font = $fontSmall
$chkSkGuard.ForeColor = $colGreenText
$chkSkGuard.Location = New-Object System.Drawing.Point(18, 448)
$chkSkGuard.Size = New-Object System.Drawing.Size(228, 20)
$chkSkGuard.Checked = $false
$skPanel.Controls.Add($chkSkGuard)

$cmbArch.Add_SelectedIndexChanged({
    $chkSkGuard.Checked = Test-IsWarfrontArch ([string]$cmbArch.SelectedItem)
})

$chkSkDyn = New-Object System.Windows.Forms.CheckBox
$chkSkDyn.Text = 'Dynamic Events (Pods && Barrels)'
$chkSkDyn.Font = $fontSmall
$chkSkDyn.ForeColor = $colGold
$chkSkDyn.Location = New-Object System.Drawing.Point(254, 448)
$chkSkDyn.Size = New-Object System.Drawing.Size(240, 20)
$chkSkDyn.Checked = $true
$skPanel.Controls.Add($chkSkDyn)

# Player Class, Chapter, Ranged & Melee Loadout live in Armory & Visuals

$btnSkirmishDeploy = New-Object System.Windows.Forms.Button
$btnSkirmishDeploy.Text = 'GENERATE && DEPLOY'
$btnSkirmishDeploy.Font = $fontTitle
$btnSkirmishDeploy.FlatStyle = 'Flat'
$btnSkirmishDeploy.FlatAppearance.BorderSize = 0
$btnSkirmishDeploy.BackColor = $colGreen
$btnSkirmishDeploy.ForeColor = [System.Drawing.Color]::White
$btnSkirmishDeploy.Location = New-Object System.Drawing.Point(20, 548)
$btnSkirmishDeploy.Size = New-Object System.Drawing.Size(712, 42)
$tabSkirmish.Controls.Add($btnSkirmishDeploy)

$btnSkirmishDeploy.Add_Click({
    $btnSkirmishDeploy.Enabled = $false
    try {
        $mId = $script:MissionModes[$cmbMission.SelectedIndex].Id
        $archName = [string]$cmbArch.SelectedItem
        $forceId = $script:ForceTypes[$cmbForce.SelectedIndex].Id
        $factionId = $script:EnemyFactions[$cmbFaction.SelectedIndex].Id
        $swarmLvl = $script:SwarmPresets[$cmbSwarm.SelectedIndex].Level
        $skLightMood = [string]$cmbSkLightMood.SelectedItem
        $lightName = switch ($skLightMood) {
            'Pitch Black' { 'Pitch Black' }
            'Bright'      { 'Classic Lit' }
            'Standard'    { 'Classic Lit' }
            default       { 'Dim Gothic' }
        }
        $seedVal = $txtSeed.Text.Trim()
        $skPerkId = [Math]::Max(0, $cmbSkPerk.SelectedIndex)
        $skOpStages = if ($chkSkOp3.Checked) { 4 } else { 1 }
        $skPwr = if ($chkSkPower.Checked) { 1 } else { 0 }
        $skChapter = 0
        $skLoadout = [Math]::Max(0, $cmbArmoryLoadout.SelectedIndex)
        $skMelee = [Math]::Max(0, $cmbArmoryMelee.SelectedIndex)
        $skClass = [string]$cmbArmoryClass.SelectedItem
        $skGuard = if ($chkSkGuard.Checked) { 1 } else { 0 }
        $skDyn = if ($chkSkDyn.Checked) { 1 } else { 0 }
        $skMapSize = [string]$cmbSkMapSize.SelectedItem
        $skSquadSz = [Math]::Max(1, [Math]::Min(5, ($cmbSkSquadSize.SelectedIndex + 1)))
        $skStance = [Math]::Max(0, $cmbSkStance.SelectedIndex)
        $skDir = [bool]$chkSkDirector.Checked
        $skBoss = [Math]::Max(0, $cmbSkBossInt.SelectedIndex)
        $depRun = Invoke-SpaceHulkDeploy -GameDir $installDir -MissionId $mId -ArchName $archName -ForceId $forceId -FactionId $factionId -SwarmLvl $swarmLvl -LightName $lightName -PerkId $skPerkId -OpStages $skOpStages -PowerOut $skPwr -ChapterId $skChapter -LoadoutId $skLoadout -MeleeLoadoutId $skMelee -GuardFlag $skGuard -DynamicFlag $skDyn -MutatorId ([Math]::Max(0, $cmbMutator.SelectedIndex)) -MapSize $skMapSize -LightMood $skLightMood -SquadSz $skSquadSz -StanceId $skStance -DirectorOn $skDir -BossInt $skBoss -PlayerClassName $skClass -MapSeed $seedVal -StatusCallback $setStatus 
        if ($depRun.Process) { $script:WatchedRuns.Add([pscustomobject]@{ Process = $depRun.Process; EngineLog = $depRun.EngineLog; EngineErrLog = $depRun.EngineErrLog }) }
        & $setStatus ('DEPLOYED SKIRMISH: {0} | {1} | {2} vs {3}' -f (Get-MissionModeLabel $mId), $archName, (Get-ForceTypeLabel $forceId), (Get-EnemyFactionLabel $factionId))
    }
    catch {
        Write-LauncherLog -GameDir $installDir -Level 'ERROR' -Message ('Skirmish deploy failed: ' + $_.Exception.ToString())
        [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Deployment Error', 'OK', 'Error') | Out-Null
        & $setStatus ('ERROR: ' + $_.Exception.Message)
    }
    finally {
        $btnSkirmishDeploy.Enabled = $true
    }
})

# --- TAB 3: MAP SEEDS (replay last seed, save & play favorites) ---
$tabSeeds = New-Object System.Windows.Forms.TabPage
$tabSeeds.Text = '  Map Seeds  '
$tabSeeds.BackColor = $colBg
$tabs.TabPages.Add($tabSeeds)

$seedPanel = New-Object System.Windows.Forms.Panel
$seedPanel.Location = New-Object System.Drawing.Point(20, 14)
$seedPanel.Size = New-Object System.Drawing.Size(712, 586)
$seedPanel.BackColor = $colPanel
$seedPanel.BorderStyle = 'FixedSingle'
$tabSeeds.Controls.Add($seedPanel)

$lblLastSeed = New-Object System.Windows.Forms.Label
$lblLastSeed.Font = $fontMono
$lblLastSeed.ForeColor = $colCyan
$lblLastSeed.Location = New-Object System.Drawing.Point(18, 14)
$lblLastSeed.Size = New-Object System.Drawing.Size(676, 40)
$seedPanel.Controls.Add($lblLastSeed)

function New-SeedButton {
    param([string]$Text, [int]$X, [int]$Y, [int]$W, [System.Drawing.Color]$Back, [System.Drawing.Color]$Fore)
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $Text
    $b.Font = $fontHead
    $b.FlatStyle = 'Flat'
    $b.FlatAppearance.BorderSize = 1
    $b.FlatAppearance.BorderColor = $colBorder
    $b.BackColor = $Back
    $b.ForeColor = $Fore
    $b.Location = New-Object System.Drawing.Point($X, $Y)
    $b.Size = New-Object System.Drawing.Size($W, 38)
    $seedPanel.Controls.Add($b)
    return $b
}

$btnReplayLast = New-SeedButton -Text 'REPLAY LAST SEED' -X 18 -Y 60 -W 220 -Back $colGreen -Fore ([System.Drawing.Color]::White)
$btnSaveFav = New-SeedButton -Text 'SAVE LAST SEED TO FAVORITES' -X 248 -Y 60 -W 270 -Back $colCard -Fore $colGold
$btnDeleteFav = New-SeedButton -Text 'DELETE SELECTED' -X 528 -Y 60 -W 166 -Back $colRed -Fore ([System.Drawing.Color]::White)

$lblFavHeader = New-Object System.Windows.Forms.Label
$lblFavHeader.Text = 'FAVORITE MAP SEEDS (select one, then PLAY SELECTED FAVORITE)'
$lblFavHeader.Font = $fontHead
$lblFavHeader.ForeColor = $colGold
$lblFavHeader.Location = New-Object System.Drawing.Point(18, 112)
$lblFavHeader.Size = New-Object System.Drawing.Size(676, 20)
$seedPanel.Controls.Add($lblFavHeader)

$lstFavs = New-Object System.Windows.Forms.ListBox
$lstFavs.Font = $fontMono
$lstFavs.BackColor = $colCard
$lstFavs.ForeColor = $colText
$lstFavs.BorderStyle = 'FixedSingle'
$lstFavs.HorizontalScrollbar = $false
$lstFavs.IntegralHeight = $false
$lstFavs.DrawMode = [System.Windows.Forms.DrawMode]::OwnerDrawFixed
$lstFavs.ItemHeight = 36
$lstFavs.Add_DrawItem({
    param($sender, $e)
    if ($e.Index -lt 0) { return }
    $selected = (($e.State -band [System.Windows.Forms.DrawItemState]::Selected) -ne 0)
    $bg = if ($selected) { $colCardSel } else { $colCard }
    $brush = New-Object System.Drawing.SolidBrush($bg)
    $e.Graphics.FillRectangle($brush, $e.Bounds)
    $brush.Dispose()
    $raw = [string]$sender.Items[$e.Index]
    $parts = $raw -split '\|\|', 2
    $title = $parts[0].Trim()
    $detail = if ($parts.Count -gt 1) { $parts[1].Trim() } else { '' }
    $tb = New-Object System.Drawing.SolidBrush($(if ($selected) { $colGold } else { $colText }))
    $db = New-Object System.Drawing.SolidBrush($colMuted)
    $e.Graphics.DrawString($title, $fontHead, $tb, ($e.Bounds.X + 6), ($e.Bounds.Y + 2))
    $e.Graphics.DrawString($detail, $fontSmall, $db, ($e.Bounds.X + 6), ($e.Bounds.Y + 19))
    $tb.Dispose(); $db.Dispose()
    if ($selected) { $e.DrawFocusRectangle() }
})
$lstFavs.Location = New-Object System.Drawing.Point(18, 136)
$lstFavs.Size = New-Object System.Drawing.Size(676, 262)
$seedPanel.Controls.Add($lstFavs)

$btnPlayFav = New-SeedButton -Text 'PLAY SELECTED FAVORITE' -X 18 -Y 410 -W 676 -Back $colGreen -Fore ([System.Drawing.Color]::White)

$btnLorePack = New-SeedButton -Text 'LOAD 30k/40k LORE PACK' -X 18 -Y 456 -W 330 -Back $colCard -Fore $colGold
$lblLoreHint = New-Object System.Windows.Forms.Label
$lblLoreHint.Text = 'Restores any missing 30k/40k lore battles. Your own saved favorites are kept.'
$lblLoreHint.Font = $fontSmall
$lblLoreHint.ForeColor = $colMuted
$lblLoreHint.Location = New-Object System.Drawing.Point(360, 466)
$lblLoreHint.Size = New-Object System.Drawing.Size(334, 32)
$seedPanel.Controls.Add($lblLoreHint)

$script:FavoriteList = $null

$refreshSeedUi = {
    $last = Read-LastSeed -GameDir $installDir
    if ($null -eq $last) {
        $lblLastSeed.Text = 'LAST SEED: none yet. Launch a Campaign sector or Skirmish to record one.'
    }
    else {
        $lblLastSeed.Text = ('LAST SEED: {0}  |  Biome: {1}{3}Mode: {2}  |  {4} vs {5}' -f $last.seed, $last.biome, (Get-MissionModeLabel ([int]$last.missionMode)), [Environment]::NewLine, (Get-ForceTypeLabel ([int]$last.forceType)), (Get-EnemyFactionLabel ([int]$last.enemyFaction)))
    }
    $script:FavoriteList = Read-FavoriteSeeds -GameDir $installDir
    $lstFavs.Items.Clear()
    $i = 1
    foreach ($f in $script:FavoriteList) {
        $lbl = if ($f.label) { $f.label } else { Get-SeedAutoLabel -Record $f }
        $stagesTxt = if ([int]$f.operationStages -ge 3) { (' | ' + [int]$f.operationStages + '-Stage Op') } else { '' }
        [void]$lstFavs.Items.Add(('{0}. {1} || {2}  |  {3}  |  {4}{5}  |  seed {6}' -f $i, $lbl, (Get-MissionModeLabel ([int]$f.missionMode)), (Get-EnemyFactionLabel ([int]$f.enemyFaction)), $f.biome, $stagesTxt, $f.seed))
        $i++
    }
}

$deploySeedRecord = {
    param([System.Collections.IDictionary]$Rec)
    $biome = [string]$Rec.biome
    if (-not $script:ArchitecturePresets.Contains($biome)) { $biome = 'Space Hulk Corridors' }
    $light = [string]$Rec.lighting
    if (@('Pitch Black', 'Dim Gothic', 'Classic Lit') -notcontains $light) { $light = 'Dim Gothic' }
    $guard = if ([int]$Rec.guardAllies -eq 1) { 1 } else { 0 }
    $recMelee = if ($Rec.Contains('meleeLoadout') -and $null -ne $Rec.meleeLoadout) { [Math]::Max(0, [Math]::Min(5, [int]$Rec.meleeLoadout)) } else { 0 }
    $depRun = Invoke-SpaceHulkDeploy -GameDir $installDir -MissionId ([int]$Rec.missionMode) -ArchName $biome -ForceId ([int]$Rec.forceType) -FactionId ([int]$Rec.enemyFaction) -SwarmLvl ([Math]::Max(1, [Math]::Min(3, [int]$Rec.swarm))) -LightName $light -PerkId 0 -ChapterId ([int]$Rec.chapter) -LoadoutId ([int]$Rec.loadout) -MeleeLoadoutId $recMelee -GuardFlag $guard -DynamicFlag 1 -MutatorId ([Math]::Max(0, [Math]::Min(4, [int]$Rec.mutator))) -MapSize ([string]$Rec.mapSize) -LightMood ([string]$Rec.lightingMood) -SquadSz ([int]$Rec.squadSize) -StanceId ([int]$Rec.squadStance) -DirectorOn ([bool]$Rec.aiDirector) -BossInt ([int]$Rec.bossIntensity) -PlayerClassName (Resolve-SHPlayerClass -Name ([string]$Rec.playerClass)) -OpStages $(if ([int]$Rec.operationStages -ge 4) { 4 } elseif ([int]$Rec.operationStages -eq 3) { 3 } else { 1 }) -PowerOut $(if ([int]$Rec.powerOutages -eq 0) { 0 } else { 1 }) -MapSeed ([string]$Rec.seed) -RunMode 'Skirmish' -StatusCallback $setStatus 
            if ($depRun.Process) { $script:WatchedRuns.Add([pscustomobject]@{ Process = $depRun.Process; EngineLog = $depRun.EngineLog; EngineErrLog = $depRun.EngineErrLog }) }
    & $setStatus ('REPLAYED SEED {0} | {1} | {2}' -f $Rec.seed, $biome, (Get-MissionModeLabel ([int]$Rec.missionMode)))
}

$btnReplayLast.Add_Click({
    try {
        $last = Read-LastSeed -GameDir $installDir
        if ($null -eq $last) { & $setStatus 'No last seed recorded yet.'; return }
        $btnReplayLast.Enabled = $false
        & $deploySeedRecord $last
    }
    catch {
        Write-LauncherLog -GameDir $installDir -Level 'ERROR' -Message ('Seed replay failed: ' + $_.Exception.ToString())
        [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Replay Error', 'OK', 'Error') | Out-Null
        & $setStatus ('ERROR: ' + $_.Exception.Message)
    }
    finally {
        $btnReplayLast.Enabled = $true
        & $refreshSeedUi
    }
})

$btnSaveFav.Add_Click({
    try {
        $last = Read-LastSeed -GameDir $installDir
        if ($null -eq $last) { & $setStatus 'No last seed recorded yet.'; return }
        $auto = Get-SeedAutoLabel -Record $last
        $label = $auto
        try {
            $entered = [Microsoft.VisualBasic.Interaction]::InputBox('Label for this favorite map seed:', 'Save Favorite Seed', $auto)
            if ($entered -and $entered.Trim()) { $label = $entered.Trim() }
        } catch { }
        $saved = Add-LastSeedToFavorites -GameDir $installDir -Label $label
        & $refreshSeedUi
        & $setStatus ('Saved favorite: {0}' -f $saved.label)
    }
    catch {
        Write-LauncherLog -GameDir $installDir -Level 'ERROR' -Message ('Save favorite seed failed: ' + $_.Exception.ToString())
        [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Favorite Error', 'OK', 'Error') | Out-Null
        & $setStatus ('ERROR saving favorite: ' + $_.Exception.Message)
    }
})

$btnPlayFav.Add_Click({
    try {
        $idx = $lstFavs.SelectedIndex
        if ($idx -lt 0 -or $null -eq $script:FavoriteList -or $idx -ge $script:FavoriteList.Count) { & $setStatus 'Select a favorite seed first.'; return }
        $btnPlayFav.Enabled = $false
        & $deploySeedRecord $script:FavoriteList[$idx]
    }
    catch {
        Write-LauncherLog -GameDir $installDir -Level 'ERROR' -Message ('Favorite replay failed: ' + $_.Exception.ToString())
        [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Replay Error', 'OK', 'Error') | Out-Null
        & $setStatus ('ERROR: ' + $_.Exception.Message)
    }
    finally {
        $btnPlayFav.Enabled = $true
        & $refreshSeedUi
    }
})

$btnLorePack.Add_Click({
    try {
        $added = Merge-SHLoreSeeds -GameDir $installDir
        & $refreshSeedUi
        if ($added -gt 0) { & $setStatus ('Restored {0} missing 30k/40k lore battle(s). Your saved favorites were kept.' -f $added) }
        else { & $setStatus 'All 20 30k/40k lore battles are already in your favorites.' }
    }
    catch {
        Write-LauncherLog -GameDir $installDir -Level 'ERROR' -Message ('Lore pack restore failed: ' + $_.Exception.Message)
        & $setStatus ('ERROR restoring lore battles: ' + $_.Exception.Message)
    }
})

$btnDeleteFav.Add_Click({
    $idx = $lstFavs.SelectedIndex
    if ($idx -lt 0 -or $null -eq $script:FavoriteList -or $idx -ge $script:FavoriteList.Count) { & $setStatus 'Select a favorite seed to delete.'; return }
    $favs = Read-FavoriteSeeds -GameDir $installDir
    $removed = $favs[$idx]
    $favs.RemoveAt($idx)
    Save-FavoriteSeeds -GameDir $installDir -List $favs
    & $refreshSeedUi
    & $setStatus ('Deleted favorite: {0}' -f $removed.label)
})

$tabs.Add_SelectedIndexChanged({ if ($tabs.SelectedTab -eq $tabSeeds) { & $refreshSeedUi } })
& $refreshSeedUi



function Update-SHChapterLinks {
    if ($null -eq $script:Visuals) { return }
    $choice = Get-SHChapterChoice ([string]$script:Visuals.chapter)
    $label = [string]$choice.Label
    $cls = if ($cmbArmoryClass -and $cmbArmoryClass.SelectedItem) { [string]$cmbArmoryClass.SelectedItem } else { 'Tactical Terminator' }
    $rName = if ($cmbArmoryLoadout -and $cmbArmoryLoadout.SelectedIndex -ge 0) { [string]$script:Loadouts[$cmbArmoryLoadout.SelectedIndex].Short } else { 'Class Default' }
    $mName = if ($cmbArmoryMelee -and $cmbArmoryMelee.SelectedItem) { [string]$cmbArmoryMelee.SelectedItem } else { 'Auto (Class Default)' }
    $nl = [Environment]::NewLine
    if ($lblCampChapter) { $lblCampChapter.Text = ('{0}  |  {1}{4}Ranged: {2}  |  Melee: {3}' -f $label, $cls, $rName, $mName, $nl) }
    if ($lblSkChapter) { $lblSkChapter.Text = ('{0}  |  {1}  |  {2}  |  {3}  (edit in Armory)' -f $label, $cls, $rName, $mName) }
}

# --- TAB 4: ARMORY & VISUALS (sprite/texture packs, custom chapter recolor, HUD toggles) ---
$tabArmory = New-Object System.Windows.Forms.TabPage
$tabArmory.Text = '  Armory && Visuals  '
$tabArmory.BackColor = $colBg
$tabs.TabPages.Add($tabArmory)

$script:Visuals = Read-SHVisuals -GameDir $installDir
$script:ArmoryLoading = $true

function New-ArmoryPanel {
    param([int]$Y, [int]$H, [string]$Title)
    $pnl = New-Object System.Windows.Forms.Panel
    $pnl.Location = New-Object System.Drawing.Point(20, $Y)
    $pnl.Size = New-Object System.Drawing.Size(712, $H)
    $pnl.BackColor = $colPanel
    $pnl.BorderStyle = 'FixedSingle'
    $tabArmory.Controls.Add($pnl)
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $Title
    $lbl.Font = $fontHead
    $lbl.ForeColor = $colGold
    $lbl.Location = New-Object System.Drawing.Point(14, 8)
    $lbl.Size = New-Object System.Drawing.Size(680, 20)
    $pnl.Controls.Add($lbl)
    return $pnl
}

function New-ArmoryButton {
    param([System.Windows.Forms.Control]$Parent, [string]$Text, [int]$X, [int]$Y, [int]$W, [int]$H = 28)
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $Text
    $b.Font = $fontSmall
    $b.FlatStyle = 'Flat'
    $b.FlatAppearance.BorderColor = $colBorder
    $b.BackColor = $colCard
    $b.ForeColor = $colText
    $b.Location = New-Object System.Drawing.Point($X, $Y)
    $b.Size = New-Object System.Drawing.Size($W, $H)
    $Parent.Controls.Add($b)
    return $b
}

function ConvertFrom-SHHex {
    param([string]$Hex)
    try { return [System.Drawing.ColorTranslator]::FromHtml($Hex) } catch { return [System.Drawing.Color]::Gray }
}

function Save-ArmoryVisuals {
    try { Save-SHVisuals -GameDir $installDir -Visuals $script:Visuals | Out-Null }
    catch {
        Write-LauncherLog -GameDir $installDir -Level 'ERROR' -Message ('Could not save visuals.json: ' + $_.Exception.Message)
        & $setStatus ('ERROR saving visuals: ' + $_.Exception.Message)
    }
}

function Update-ArmorySwatches {
    $choice = Get-SHChapterChoice ([string]$script:Visuals.chapter)
    $armorHex = if ($choice.Key -ne 'custom' -and $choice.Armor) { [string]$choice.Armor } else { [string]$script:Visuals.customArmorHex }
    $trimHex = if ($choice.Key -ne 'custom' -and $choice.Trim) { [string]$choice.Trim } else { [string]$script:Visuals.customTrimHex }
    $btnArmorSwatch.BackColor = ConvertFrom-SHHex $armorHex
    $btnTrimSwatch.BackColor = ConvertFrom-SHHex $trimHex
    $lblArmorHex.Text = 'ARMOR ' + $armorHex.ToUpperInvariant()
    $lblTrimHex.Text = 'TRIM ' + $trimHex.ToUpperInvariant()
}

$refreshArmoryPacks = {
    $script:ArmoryLoading = $true
    foreach ($pair in @(@($cmbSpritePack, 'sprite', 'spritePack'), @($cmbTexturePack, 'texture', 'texturePack'))) {
        $cmb = $pair[0]
        $cmb.Items.Clear()
        foreach ($n in @(Get-SHPackList -GameDir $installDir -Kind $pair[1])) { [void]$cmb.Items.Add($n) }
        $want = [string]$script:Visuals[$pair[2]]
        $idx = $cmb.Items.IndexOf($want)
        $cmb.SelectedIndex = $(if ($idx -ge 0) { $idx } else { 0 })
        if ($idx -lt 0) { $script:Visuals[$pair[2]] = [string]$cmb.SelectedItem }
    }
    $script:ArmoryLoading = $false
}

# Sprite packs
$pnlSprites = New-ArmoryPanel -Y 8 -H 60 -Title 'SPRITE PACK'
$cmbSpritePack = New-Object System.Windows.Forms.ComboBox
$cmbSpritePack.DropDownStyle = 'DropDownList'
$cmbSpritePack.Font = $fontSmall
$cmbSpritePack.BackColor = $colCard
$cmbSpritePack.ForeColor = $colText
$cmbSpritePack.Location = New-Object System.Drawing.Point(16, 28)
$cmbSpritePack.Size = New-Object System.Drawing.Size(470, 24)
$pnlSprites.Controls.Add($cmbSpritePack)
$btnImportSprites = New-ArmoryButton -Parent $pnlSprites -Text 'Import Sprite Pack' -X 500 -Y 26 -W 194 -H 26

# Texture packs
$pnlTextures = New-ArmoryPanel -Y 72 -H 60 -Title 'TEXTURE PACK'
$cmbTexturePack = New-Object System.Windows.Forms.ComboBox
$cmbTexturePack.DropDownStyle = 'DropDownList'
$cmbTexturePack.Font = $fontSmall
$cmbTexturePack.BackColor = $colCard
$cmbTexturePack.ForeColor = $colText
$cmbTexturePack.Location = New-Object System.Drawing.Point(16, 28)
$cmbTexturePack.Size = New-Object System.Drawing.Size(470, 24)
$pnlTextures.Controls.Add($cmbTexturePack)
$btnImportTextures = New-ArmoryButton -Parent $pnlTextures -Text 'Import Texture Pack' -X 500 -Y 26 -W 194 -H 26

# Chapter, colors & player loadout (single source of truth for Campaign & Skirmish)
$pnlChapter = New-ArmoryPanel -Y 136 -H 110 -Title 'ASTARTES CHAPTER && PLAYER LOADOUT'
$cmbArmoryChapter = New-Object System.Windows.Forms.ComboBox
$cmbArmoryChapter.DropDownStyle = 'DropDownList'
$cmbArmoryChapter.Font = $fontSmall
$cmbArmoryChapter.BackColor = $colCard
$cmbArmoryChapter.ForeColor = $colText
$cmbArmoryChapter.Location = New-Object System.Drawing.Point(16, 28)
$cmbArmoryChapter.Size = New-Object System.Drawing.Size(264, 24)
$script:ArmoryChapterKeys = @()
foreach ($ch in @(Get-SHChapterCatalog)) {
    [void]$cmbArmoryChapter.Items.Add([string]$ch.Label)
    $script:ArmoryChapterKeys += [string]$ch.Key
}
$wantChapter = [array]::IndexOf($script:ArmoryChapterKeys, [string]$script:Visuals.chapter)
$cmbArmoryChapter.SelectedIndex = $(if ($wantChapter -ge 0) { $wantChapter } else { 0 })
$pnlChapter.Controls.Add($cmbArmoryChapter)

$btnArmorSwatch = New-ArmoryButton -Parent $pnlChapter -Text '' -X 290 -Y 28 -W 34 -H 24
$lblArmorHex = New-Object System.Windows.Forms.Label
$lblArmorHex.Font = $fontSmall
$lblArmorHex.ForeColor = $colText
$lblArmorHex.Location = New-Object System.Drawing.Point(330, 32)
$lblArmorHex.Size = New-Object System.Drawing.Size(110, 18)
$pnlChapter.Controls.Add($lblArmorHex)

$btnTrimSwatch = New-ArmoryButton -Parent $pnlChapter -Text '' -X 446 -Y 28 -W 34 -H 24
$lblTrimHex = New-Object System.Windows.Forms.Label
$lblTrimHex.Font = $fontSmall
$lblTrimHex.ForeColor = $colText
$lblTrimHex.Location = New-Object System.Drawing.Point(486, 32)
$lblTrimHex.Size = New-Object System.Drawing.Size(110, 18)
$pnlChapter.Controls.Add($lblTrimHex)

$lblSwatchHint = New-Object System.Windows.Forms.Label
$lblSwatchHint.Text = 'Click swatch'
$lblSwatchHint.Font = $fontSmall
$lblSwatchHint.ForeColor = $colMuted
$lblSwatchHint.Location = New-Object System.Drawing.Point(602, 32)
$lblSwatchHint.Size = New-Object System.Drawing.Size(96, 18)
$pnlChapter.Controls.Add($lblSwatchHint)

$lblArmCls = New-Object System.Windows.Forms.Label
$lblArmCls.Text = 'CLASS'; $lblArmCls.Font = $fontSmall; $lblArmCls.ForeColor = $colGold
$lblArmCls.Location = New-Object System.Drawing.Point(16, 62); $lblArmCls.Size = New-Object System.Drawing.Size(44, 16)
$pnlChapter.Controls.Add($lblArmCls)

$cmbArmoryClass = New-Object System.Windows.Forms.ComboBox
$cmbArmoryClass.DropDownStyle = 'DropDownList'; $cmbArmoryClass.Font = $fontSmall
$cmbArmoryClass.BackColor = $colCard; $cmbArmoryClass.ForeColor = $colText
$cmbArmoryClass.Location = New-Object System.Drawing.Point(16, 78); $cmbArmoryClass.Size = New-Object System.Drawing.Size(196, 24)
foreach ($pc in (Get-SHPlayerClasses)) { [void]$cmbArmoryClass.Items.Add($pc) }
$savedArmClass = Resolve-SHPlayerClass -Name ([string]$script:Visuals.playerClass)
$cmbArmoryClass.SelectedIndex = [Math]::Max(0, $cmbArmoryClass.Items.IndexOf($savedArmClass))
$cmbArmoryClass.Add_SelectedIndexChanged({
    if ($script:ArmoryLoading) { return }
    $newCls = [string]$cmbArmoryClass.SelectedItem
    $script:Visuals.playerClass = $newCls
    if (-not $script:Visuals.Contains('classLoadouts') -or $null -eq $script:Visuals.classLoadouts) {
        $script:Visuals.classLoadouts = [ordered]@{}
    }
    if ($script:Visuals.classLoadouts -is [System.Collections.IDictionary] -and $script:Visuals.classLoadouts.Contains($newCls)) {
        $preset = $script:Visuals.classLoadouts[$newCls]
        $script:ArmoryLoading = $true
        try {
            if ($null -ne $preset.loadout) { $cmbArmoryLoadout.SelectedIndex = [Math]::Max(0, [Math]::Min(5, [int]$preset.loadout)); $script:Visuals.loadout = $cmbArmoryLoadout.SelectedIndex }
            if ($null -ne $preset.meleeLoadout) { $cmbArmoryMelee.SelectedIndex = [Math]::Max(0, [Math]::Min(5, [int]$preset.meleeLoadout)); $script:Visuals.meleeLoadout = $cmbArmoryMelee.SelectedIndex }
        } finally { $script:ArmoryLoading = $false }
    }
    Save-ArmoryVisuals
    Update-SHChapterLinks
})
$pnlChapter.Controls.Add($cmbArmoryClass)

$lblArmLo = New-Object System.Windows.Forms.Label
$lblArmLo.Text = 'RANGED LOADOUT'; $lblArmLo.Font = $fontSmall; $lblArmLo.ForeColor = $colGold
$lblArmLo.Location = New-Object System.Drawing.Point(222, 62); $lblArmLo.Size = New-Object System.Drawing.Size(150, 16)
$pnlChapter.Controls.Add($lblArmLo)

$cmbArmoryLoadout = New-Object System.Windows.Forms.ComboBox
$cmbArmoryLoadout.DropDownStyle = 'DropDownList'; $cmbArmoryLoadout.Font = $fontSmall
$cmbArmoryLoadout.BackColor = $colCard; $cmbArmoryLoadout.ForeColor = $colText
$cmbArmoryLoadout.Location = New-Object System.Drawing.Point(222, 78); $cmbArmoryLoadout.Size = New-Object System.Drawing.Size(262, 24)
foreach ($lo in $script:Loadouts) { [void]$cmbArmoryLoadout.Items.Add($lo.Name) }
$savedArmLo = if ($script:Visuals.Contains('loadout') -and $null -ne $script:Visuals.loadout) { [int]$script:Visuals.loadout } else { 0 }
$cmbArmoryLoadout.SelectedIndex = [Math]::Max(0, [Math]::Min(5, $savedArmLo))
$cmbArmoryLoadout.Add_SelectedIndexChanged({
    if ($script:ArmoryLoading) { return }
    $script:Visuals.loadout = $cmbArmoryLoadout.SelectedIndex
    if (-not $script:Visuals.Contains('classLoadouts') -or $null -eq $script:Visuals.classLoadouts) { $script:Visuals.classLoadouts = [ordered]@{} }
    if ($script:Visuals.classLoadouts -is [System.Collections.IDictionary]) {
        $clsKey = [string]$cmbArmoryClass.SelectedItem
        $script:Visuals.classLoadouts[$clsKey] = [ordered]@{ loadout = $cmbArmoryLoadout.SelectedIndex; meleeLoadout = $cmbArmoryMelee.SelectedIndex }
    }
    Save-ArmoryVisuals
    Update-SHChapterLinks
})
$pnlChapter.Controls.Add($cmbArmoryLoadout)

$lblArmMl = New-Object System.Windows.Forms.Label
$lblArmMl.Text = 'MELEE LOADOUT'; $lblArmMl.Font = $fontSmall; $lblArmMl.ForeColor = $colGold
$lblArmMl.Location = New-Object System.Drawing.Point(494, 62); $lblArmMl.Size = New-Object System.Drawing.Size(140, 16)
$pnlChapter.Controls.Add($lblArmMl)

$cmbArmoryMelee = New-Object System.Windows.Forms.ComboBox
$cmbArmoryMelee.DropDownStyle = 'DropDownList'; $cmbArmoryMelee.Font = $fontSmall
$cmbArmoryMelee.BackColor = $colCard; $cmbArmoryMelee.ForeColor = $colText
$cmbArmoryMelee.Location = New-Object System.Drawing.Point(494, 78); $cmbArmoryMelee.Size = New-Object System.Drawing.Size(200, 24)
foreach ($ml in @('Auto (Class Default)', 'Powerfist', 'Force Sword', 'Chainfist', 'Thunder Hammer', 'Lightning Claws')) { [void]$cmbArmoryMelee.Items.Add($ml) }
$savedArmMl = if ($script:Visuals.Contains('meleeLoadout') -and $null -ne $script:Visuals.meleeLoadout) { [int]$script:Visuals.meleeLoadout } else { 0 }
$cmbArmoryMelee.SelectedIndex = [Math]::Max(0, [Math]::Min(5, $savedArmMl))
$cmbArmoryMelee.Add_SelectedIndexChanged({
    if ($script:ArmoryLoading) { return }
    $script:Visuals.meleeLoadout = $cmbArmoryMelee.SelectedIndex
    if (-not $script:Visuals.Contains('classLoadouts') -or $null -eq $script:Visuals.classLoadouts) { $script:Visuals.classLoadouts = [ordered]@{} }
    if ($script:Visuals.classLoadouts -is [System.Collections.IDictionary]) {
        $clsKey = [string]$cmbArmoryClass.SelectedItem
        $script:Visuals.classLoadouts[$clsKey] = [ordered]@{ loadout = $cmbArmoryLoadout.SelectedIndex; meleeLoadout = $cmbArmoryMelee.SelectedIndex }
    }
    Save-ArmoryVisuals
    Update-SHChapterLinks
})
$pnlChapter.Controls.Add($cmbArmoryMelee)


# Squad & enemy sprite preview (live from the selected sprite pack + chapter tint)
$pnlPreview = New-ArmoryPanel -Y 250 -H 166 -Title 'SQUAD && ENEMY PREVIEW'
$pnlPreview.Controls[0].Size = New-Object System.Drawing.Size(184, 20)
$lblPreviewPack = New-Object System.Windows.Forms.Label
$lblPreviewPack.Font = $fontSmall
$lblPreviewPack.ForeColor = $colMuted
$lblPreviewPack.TextAlign = 'MiddleRight'
$lblPreviewPack.AutoEllipsis = $true
$lblPreviewPack.UseMnemonic = $false
$lblPreviewPack.Location = New-Object System.Drawing.Point(194, 7)
$lblPreviewPack.Size = New-Object System.Drawing.Size(202, 18)
$pnlPreview.Controls.Add($lblPreviewPack)
$btnAssetPicker = New-ArmoryButton -Parent $pnlPreview -Text 'Asset Picker...' -X 404 -Y 4 -W 128 -H 24
$btnAssetPicker.ForeColor = $colGold
$btnAssetPicker.FlatAppearance.BorderColor = $colGold
$btnAssetPicker.Add_Click({
    try {
        if ((Show-SHAssetPicker -OwnerForm $form -GameDir $installDir -Visuals $script:Visuals) -eq 'OK') {
            & $setStatus 'Asset overrides saved (applies on next deploy)'
            Update-SHSpritePreviewStrip
        }
    }
    catch {
        Write-LauncherLog -GameDir $installDir -Level 'ERROR' -Message ('Asset picker failed: ' + $_.Exception.Message)
        & $setStatus ('ERROR opening asset picker: ' + $_.Exception.Message)
    }
})
$btnFullRoster = New-ArmoryButton -Parent $pnlPreview -Text 'Full Roster Preview' -X 540 -Y 4 -W 156 -H 24
$btnFullRoster.ForeColor = $colGold

$script:PreviewStripKeys = @('terminator', 'tactical', 'assault', 'guard', 'genestealer', 'neophyte', 'traitor', 'orkboy', 'broodlord')
$script:PreviewStrip = @()
$slotW = 76
for ($pi = 0; $pi -lt $script:PreviewStripKeys.Count; $pi++) {
    $sx = 12 + $pi * $slotW
    $pb = New-Object System.Windows.Forms.PictureBox
    $pb.Location = New-Object System.Drawing.Point(($sx + 4), 32)
    $pb.Size = New-Object System.Drawing.Size(($slotW - 8), 78)
    $pb.SizeMode = 'Zoom'
    $pb.BackColor = $colCard
    $pb.BorderStyle = 'FixedSingle'
    $pnlPreview.Controls.Add($pb)
    $nm = New-Object System.Windows.Forms.Label
    $nm.Font = New-Object System.Drawing.Font('Segoe UI', 7.5, [System.Drawing.FontStyle]::Bold)
    $nm.ForeColor = $colText
    $nm.TextAlign = 'MiddleCenter'
    $nm.Location = New-Object System.Drawing.Point($sx, 112)
    $nm.Size = New-Object System.Drawing.Size($slotW, 28)
    $pnlPreview.Controls.Add($nm)
    $bd = New-Object System.Windows.Forms.Label
    $bd.Font = New-Object System.Drawing.Font('Consolas', 7, [System.Drawing.FontStyle]::Bold)
    $bd.TextAlign = 'MiddleCenter'
    $bd.Location = New-Object System.Drawing.Point(($sx + 12), 142)
    $bd.Size = New-Object System.Drawing.Size(($slotW - 24), 16)
    $pnlPreview.Controls.Add($bd)
    $script:PreviewStrip += ,@($pb, $nm, $bd, [string]$script:PreviewStripKeys[$pi])
}

function Clear-SHPicture {
    param([System.Windows.Forms.PictureBox]$Box)
    if ($null -ne $Box -and $null -ne $Box.Image) {
        $old = $Box.Image
        $Box.Image = $null
        $old.Dispose()
    }
}

function New-SHMissingBadge {
    param([int]$W, [int]$H)
    $bmp = New-Object System.Drawing.Bitmap($W, $H)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.Clear($colCard)
    $f = New-Object System.Drawing.Font('Consolas', 7, [System.Drawing.FontStyle]::Bold)
    $sf = New-Object System.Drawing.StringFormat
    $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
    $g.DrawString(('NO' + [Environment]::NewLine + 'SPRITE'), $f, (New-Object System.Drawing.SolidBrush($colMuted)), (New-Object System.Drawing.RectangleF(0, 0, $W, $H)), $sf)
    $f.Dispose(); $g.Dispose()
    return $bmp
}

function Update-SHSpritePreviewStrip {
    if ($null -eq $script:PreviewStrip) { return }
    $roster = @{}
    foreach ($u in @(Get-SHPreviewRoster)) { $roster[[string]$u.Key] = $u }
    $tint = Get-SHChapterTint -Visuals $script:Visuals
    $packName = [string]$script:Visuals.spritePack
    $chapterLabel = (Get-SHChapterChoice ([string]$script:Visuals.chapter)).Label
    $lblPreviewPack.Text = ('{0}  |  {1}' -f ($packName -replace '\.pk3$', ''), $chapterLabel)
    foreach ($slot in $script:PreviewStrip) {
        $u = $roster[[string]$slot[3]]
        Clear-SHPicture $slot[0]
        $res = Get-SHUnitPreview -GameDir $installDir -Unit $u -SpritePack $packName -Tint $tint
        if ($res.Bitmap) { $slot[0].Image = $res.Bitmap } else { $slot[0].Image = New-SHMissingBadge -W 68 -H 78 }
        $slot[1].Text = [string]$u.Label
        $slot[2].Text = [string]$res.Source
        if ($res.Source -eq 'PACK') { $slot[2].ForeColor = $colGreenText; $slot[2].BackColor = [System.Drawing.Color]::FromArgb(20, 48, 30) }
        else { $slot[2].ForeColor = $colGold; $slot[2].BackColor = [System.Drawing.Color]::FromArgb(52, 44, 22) }
    }
}

function Show-SHFullRosterPreview {
    $dlg = New-Object System.Windows.Forms.Form
    $dlg.Text = 'Squad & Enemy Sprite Roster'
    $dlg.StartPosition = 'CenterParent'
    $dlg.FormBorderStyle = 'FixedDialog'
    $dlg.MaximizeBox = $false
    $dlg.MinimizeBox = $false
    $dlg.BackColor = $colBg
    $dlg.ForeColor = $colText
    $dlg.ClientSize = New-Object System.Drawing.Size(900, 640)
    $owned = New-Object System.Collections.Generic.List[System.Drawing.Bitmap]

    $tint = Get-SHChapterTint -Visuals $script:Visuals
    $packName = [string]$script:Visuals.spritePack
    $chapterLabel = (Get-SHChapterChoice ([string]$script:Visuals.chapter)).Label

    $head = New-Object System.Windows.Forms.Label
    $head.Font = $fontTitle
    $head.ForeColor = $colGold
    $head.Text = 'FULL ROSTER PREVIEW'
    $head.Location = New-Object System.Drawing.Point(16, 10)
    $head.Size = New-Object System.Drawing.Size(400, 26)
    $dlg.Controls.Add($head)
    $sub = New-Object System.Windows.Forms.Label
    $sub.Font = $fontSmall
    $sub.ForeColor = $colMuted
    $tintNote = if ($null -eq $tint) { 'Deathwing / Classic: no chapter tint' } else { 'loyalist armor tinted with ' + $chapterLabel }
    $sub.Text = ('Sprite pack: {0}    |    Chapter: {1} ({2})' -f $packName, $chapterLabel, $tintNote)
    $sub.Location = New-Object System.Drawing.Point(18, 38)
    $sub.Size = New-Object System.Drawing.Size(860, 20)
    $dlg.Controls.Add($sub)

    $roster = @(Get-SHPreviewRoster)
    $groups = @(
        @{ Title = 'YOUR SQUAD / ALLIES'; Group = 'ally'; Y = 64 },
        @{ Title = 'ENEMIES & BOSSES'; Group = 'enemy'; Y = 318 }
    )
    foreach ($grp in $groups) {
        $gt = New-Object System.Windows.Forms.Label
        $gt.Text = [string]$grp.Title
        $gt.Font = $fontHead
        $gt.ForeColor = $(if ($grp.Group -eq 'ally') { $colCyan } else { [System.Drawing.Color]::FromArgb(235, 110, 100) })
        $gt.Location = New-Object System.Drawing.Point(16, [int]$grp.Y)
        $gt.Size = New-Object System.Drawing.Size(500, 20)
        $dlg.Controls.Add($gt)
        $units = @($roster | Where-Object { $_.Group -eq $grp.Group })
        $cols = 6
        $cw = 144
        for ($k = 0; $k -lt $units.Count; $k++) {
            $u = $units[$k]
            $cx = 16 + ($k % $cols) * $cw
            $cy = [int]$grp.Y + 24 + [int][Math]::Floor($k / $cols) * 112
            $card = New-Object System.Windows.Forms.Panel
            $card.Location = New-Object System.Drawing.Point($cx, $cy)
            $card.Size = New-Object System.Drawing.Size(($cw - 8), 106)
            $card.BackColor = $colPanel
            $card.BorderStyle = 'FixedSingle'
            $dlg.Controls.Add($card)
            $pb = New-Object System.Windows.Forms.PictureBox
            $pb.Location = New-Object System.Drawing.Point(4, 4)
            $pb.Size = New-Object System.Drawing.Size(($cw - 18), 64)
            $pb.SizeMode = 'Zoom'
            $pb.BackColor = $colCard
            $card.Controls.Add($pb)
            $res = Get-SHUnitPreview -GameDir $installDir -Unit $u -SpritePack $packName -Tint $tint
            if ($res.Bitmap) { $pb.Image = $res.Bitmap } else { $pb.Image = New-SHMissingBadge -W 120 -H 64 }
            $owned.Add($pb.Image)
            $nm = New-Object System.Windows.Forms.Label
            $nm.Text = [string]$u.Label
            $nm.Font = New-Object System.Drawing.Font('Segoe UI', 8, [System.Drawing.FontStyle]::Bold)
            $nm.ForeColor = $colText
            $nm.TextAlign = 'MiddleLeft'
            $nm.Location = New-Object System.Drawing.Point(6, 70)
            $nm.Size = New-Object System.Drawing.Size(($cw - 20), 16)
            $card.Controls.Add($nm)
            $bd = New-Object System.Windows.Forms.Label
            $bd.Text = [string]$res.Source
            $bd.Font = New-Object System.Drawing.Font('Consolas', 7, [System.Drawing.FontStyle]::Bold)
            $bd.TextAlign = 'MiddleCenter'
            $bd.Location = New-Object System.Drawing.Point(($cw - 64), 86)
            if ($res.Source -eq 'PACK') { $bd.ForeColor = $colGreenText; $bd.BackColor = [System.Drawing.Color]::FromArgb(20, 48, 30) }
            else { $bd.ForeColor = $colGold; $bd.BackColor = [System.Drawing.Color]::FromArgb(52, 44, 22) }
            $card.Controls.Add($bd)
            $rl = New-Object System.Windows.Forms.Label
            $rl.Text = [string]$u.Role
            $rl.Font = New-Object System.Drawing.Font('Segoe UI', 7.5)
            $rl.ForeColor = $colMuted
            $rl.Location = New-Object System.Drawing.Point(6, 86)
            $rl.Size = New-Object System.Drawing.Size(($cw - 72), 16)
            $card.Controls.Add($rl)
        }
    }
    $close = New-Object System.Windows.Forms.Button
    $close.Text = 'Close'
    $close.FlatStyle = 'Flat'
    $close.FlatAppearance.BorderColor = $colBorder
    $close.BackColor = $colCard
    $close.ForeColor = $colText
    $close.Font = $fontSmall
    $close.DialogResult = 'OK'
    $close.Location = New-Object System.Drawing.Point(760, 600)
    $close.Size = New-Object System.Drawing.Size(120, 30)
    $dlg.Controls.Add($close)
    $dlg.AcceptButton = $close
    $dlg.CancelButton = $close
    try { [void]$dlg.ShowDialog($form) }
    finally {
        foreach ($bmp in $owned) { if ($bmp) { $bmp.Dispose() } }
        $dlg.Dispose()
    }
}

$btnFullRoster.Add_Click({
    try { Show-SHFullRosterPreview }
    catch {
        Write-LauncherLog -GameDir $installDir -Level 'ERROR' -Message ('Roster preview failed: ' + $_.Exception.Message)
        & $setStatus ('ERROR opening roster preview: ' + $_.Exception.Message)
    }
})

# Visual & HUD toggles
$pnlHud = New-ArmoryPanel -Y 420 -H 100 -Title 'VISUAL && HUD TOGGLES'
$script:HudChecks = @()
$hudDefs = @(
    @('helmetCam', 'Helmet-Cam PiP', 16, 32),
    @('voxFeed', 'Squad Vox Feed', 16, 64),
    @('auspexAudio', 'Auspex Ping Audio', 246, 32),
    @('hulkAmbience', 'Hulk Ambience', 246, 64),
    @('keybindHint', 'Map-Start Keybind Hint', 476, 32)
)
foreach ($d in $hudDefs) {
    $chk = New-Object System.Windows.Forms.CheckBox
    $chk.Text = $d[1]
    $chk.Font = $fontBody
    $chk.ForeColor = $colText
    $chk.Location = New-Object System.Drawing.Point([int]$d[2], [int]$d[3])
    $chk.Size = New-Object System.Drawing.Size(220, 24)
    $chk.Checked = [bool]$script:Visuals[$d[0]]
    $chk.Tag = [string]$d[0]
    $pnlHud.Controls.Add($chk)
    $chk.Add_CheckedChanged({
        param($sender, $e)
        if ($script:ArmoryLoading) { return }
        $script:Visuals[[string]$sender.Tag] = [bool]$sender.Checked
        Save-ArmoryVisuals
    })
}

$btnOpenLogs = New-ArmoryButton -Parent $tabArmory -Text 'Open Logs Folder' -X 20 -Y 526 -W 200 -H 34
$btnArmoryWeapons = New-ArmoryButton -Parent $tabArmory -Text 'Weapons && Stats Lab...' -X 230 -Y 526 -W 292 -H 34
$btnArmoryWeapons.ForeColor = $colGold
$btnArmoryWeapons.FlatAppearance.BorderColor = $colGold
$btnArmoryWeapons.Add_Click({
    try {
        $wtDefs = @(
            @{ Key = 'plasma';         Role = 'wpn_plasmagun';      Label = 'Plasma Gun';       Dmg = 48; Rof = 1.0; Mag = 240;  DefSpr = 'PL2G' }
            @{ Key = 'melta';          Role = 'wpn_meltagun';       Label = 'Melta Gun';        Dmg = 120; Rof = 1.0; Mag = 12;  DefSpr = 'CLASSIC' }
            @{ Key = 'bolter';         Role = 'wpn_stormbolter';    Label = 'Stormbolter';      Dmg = 24; Rof = 1.0; Mag = 200;  DefSpr = 'CLASSIC' }
            @{ Key = 'cannon';         Role = 'wpn_assaultcannon';  Label = 'Assault Cannon';   Dmg = 30; Rof = 1.0; Mag = 800;  DefSpr = 'CLASSIC' }
            @{ Key = 'flamer';         Role = 'wpn_heavyflamer';    Label = 'Heavy Flamer';     Dmg = 18; Rof = 1.0; Mag = 1800; DefSpr = 'CLASSIC' }
            @{ Key = 'narthecium';     Role = 'wpn_narthecium';     Label = 'Narthecium Drill'; Dmg = 40; Rof = 1.0; Mag = 1;    DefSpr = 'CLASSIC' }
            @{ Key = 'chainfist';      Role = 'wpn_chainfist';      Label = 'Chainfist';        Dmg = 95; Rof = 1.0; Mag = 1;    DefSpr = 'CLASSIC' }
            @{ Key = 'powerfist';      Role = 'wpn_powerfist';      Label = 'Powerfist';        Dmg = 85; Rof = 1.0; Mag = 1;    DefSpr = 'CLASSIC' }
            @{ Key = 'forcesword';     Role = 'wpn_forcesword';     Label = 'Force Sword';      Dmg = 70; Rof = 1.0; Mag = 1;    DefSpr = 'CLASSIC' }
            @{ Key = 'thunderhammer';  Role = 'wpn_thunderhammer';  Label = 'Thunder Hammer';   Dmg = 110; Rof = 1.0; Mag = 1;   DefSpr = 'CLASSIC' }
            @{ Key = 'lightningclaws'; Role = 'wpn_lightningclaws'; Label = 'Lightning Claws';  Dmg = 55; Rof = 1.0; Mag = 1;    DefSpr = 'CLASSIC' }
            @{ Key = 'shield';         Role = 'wpn_stormshield';    Label = 'Breacher Shield';  Dmg = 52; Rof = 1.0; Mag = 1;    DefSpr = 'CLASSIC' }
            @{ Key = 'auspex';         Role = 'wpn_auspex';         Label = 'Auspex Scanner';   Dmg = 1;  Rof = 1.0; Mag = 1;    DefSpr = 'CLASSIC' }
        )
        $wtPath = Join-Path (Join-Path $installDir 'state') 'weapon_tuning.json'
        $wtState = @{}
        if (Test-Path -LiteralPath $wtPath) {
            try {
                $rawWt = Get-Content -LiteralPath $wtPath -Raw | ConvertFrom-Json
                foreach ($p in $rawWt.PSObject.Properties) {
                    $v = $p.Value
                    $wtState[$p.Name] = @{
                        damage   = [int]$v.damage
                        fireRate = [double]$v.fireRate
                        magSize  = [int]$v.magSize
                        offsetX  = $(if ($null -ne $v.PSObject.Properties['offsetX'])  { [double]$v.offsetX }  else { 0.0 })
                        offsetY  = $(if ($null -ne $v.PSObject.Properties['offsetY'])  { [double]$v.offsetY }  else { 0.0 })
                        scale    = $(if ($null -ne $v.PSObject.Properties['scale'])    { [double]$v.scale }    else { 1.0 })
                        rotation = $(if ($null -ne $v.PSObject.Properties['rotation']) { [double]$v.rotation } else { 0.0 })
                    }
                }
            } catch { Write-LauncherLog -GameDir $installDir -Level 'ERROR' -Message ('Could not read weapon_tuning.json: ' + $_.Exception.Message) }
        }
        $ovState = Read-SHAssetOverrides -GameDir $installDir
        $packPath = Resolve-SHPackPath -GameDir $installDir -Kind 'sprite' -Name ([string]$script:Visuals.spritePack)
        $allSprites = @(Get-SHAvailableSpriteSets -GameDir $installDir -ActivePackPath $packPath)
        $wpnSprites = @($allSprites | Where-Object { $_.Kind -eq 'weapon' })
        $sprLookup = @{}
        foreach ($sp in $wpnSprites) { $sprLookup[$sp.Prefix] = $sp }

        $dlg = New-Object System.Windows.Forms.Form
        $dlg.Text = 'Armory - Weapons & Stats Lab'
        $dlg.StartPosition = 'CenterParent'
        $dlg.FormBorderStyle = 'FixedDialog'
        $dlg.MaximizeBox = $false; $dlg.MinimizeBox = $false
        $dlg.BackColor = $colBg; $dlg.ForeColor = $colText
        $dlg.ClientSize = New-Object System.Drawing.Size(560, 400)

        $mkLbl = { param($txt,$x,$y,$w)
            $l = New-Object System.Windows.Forms.Label
            $l.Text = $txt; $l.Font = $fontSmall; $l.ForeColor = $colGold
            $l.Location = New-Object System.Drawing.Point($x,$y); $l.Size = New-Object System.Drawing.Size($w,18)
            $dlg.Controls.Add($l); $l
        }

        & $mkLbl 'WEAPON TYPE' 18 16 180 | Out-Null
        $cmbWt = New-Object System.Windows.Forms.ComboBox
        $cmbWt.DropDownStyle = 'DropDownList'; $cmbWt.Font = $fontBody
        $cmbWt.BackColor = $colCard; $cmbWt.ForeColor = $colText
        $cmbWt.Location = New-Object System.Drawing.Point(18, 36); $cmbWt.Size = New-Object System.Drawing.Size(290, 26)
        foreach ($d in $wtDefs) { [void]$cmbWt.Items.Add($d.Label) }
        $dlg.Controls.Add($cmbWt)

        & $mkLbl 'WEAPON SPRITE (VISUAL)' 18 74 220 | Out-Null
        $cmbWs = New-Object System.Windows.Forms.ComboBox
        $cmbWs.DropDownStyle = 'DropDownList'; $cmbWs.Font = $fontSmall
        $cmbWs.BackColor = $colCard; $cmbWs.ForeColor = $colText
        $cmbWs.Location = New-Object System.Drawing.Point(18, 94); $cmbWs.Size = New-Object System.Drawing.Size(290, 24)
        $wpnSpriteKeys = New-Object System.Collections.Generic.List[string]
        [void]$cmbWs.Items.Add('Default / Built-in (Classic)')
        $wpnSpriteKeys.Add('CLASSIC')
        foreach ($sp in $wpnSprites) {
            [void]$cmbWs.Items.Add($sp.Label)
            $wpnSpriteKeys.Add([string]$sp.Prefix)
        }
        $dlg.Controls.Add($cmbWs)

        & $mkLbl 'DAMAGE' 18 134 100 | Out-Null
        $numDmg = New-Object System.Windows.Forms.NumericUpDown
        $numDmg.Minimum = 1; $numDmg.Maximum = 500; $numDmg.BackColor = $colCard; $numDmg.ForeColor = $colText
        $numDmg.Font = $fontBody; $numDmg.Location = New-Object System.Drawing.Point(18, 154); $numDmg.Size = New-Object System.Drawing.Size(90, 24)
        $dlg.Controls.Add($numDmg)

        & $mkLbl 'FIRE RATE (x)' 120 134 100 | Out-Null
        $numRof = New-Object System.Windows.Forms.NumericUpDown
        $numRof.DecimalPlaces = 2; $numRof.Increment = 0.1; $numRof.Minimum = 0.25; $numRof.Maximum = 3.0
        $numRof.BackColor = $colCard; $numRof.ForeColor = $colText
        $numRof.Font = $fontBody; $numRof.Location = New-Object System.Drawing.Point(120, 154); $numRof.Size = New-Object System.Drawing.Size(90, 24)
        $dlg.Controls.Add($numRof)

        & $mkLbl 'MAG / AMMO' 222 134 100 | Out-Null
        $numMag = New-Object System.Windows.Forms.NumericUpDown
        $numMag.Minimum = 1; $numMag.Maximum = 2000; $numMag.BackColor = $colCard; $numMag.ForeColor = $colText
        $numMag.Font = $fontBody; $numMag.Location = New-Object System.Drawing.Point(222, 154); $numMag.Size = New-Object System.Drawing.Size(90, 24)
        $dlg.Controls.Add($numMag)

        & $mkLbl 'OFFSET X' 18 190 70 | Out-Null
        $numOffX = New-Object System.Windows.Forms.NumericUpDown
        $numOffX.DecimalPlaces = 1; $numOffX.Increment = 4; $numOffX.Minimum = -200; $numOffX.Maximum = 200
        $numOffX.BackColor = $colCard; $numOffX.ForeColor = $colText
        $numOffX.Font = $fontSmall; $numOffX.Location = New-Object System.Drawing.Point(18, 208); $numOffX.Size = New-Object System.Drawing.Size(68, 24)
        $dlg.Controls.Add($numOffX)

        & $mkLbl 'OFFSET Y' 94 190 70 | Out-Null
        $numOffY = New-Object System.Windows.Forms.NumericUpDown
        $numOffY.DecimalPlaces = 1; $numOffY.Increment = 4; $numOffY.Minimum = -150; $numOffY.Maximum = 150
        $numOffY.BackColor = $colCard; $numOffY.ForeColor = $colText
        $numOffY.Font = $fontSmall; $numOffY.Location = New-Object System.Drawing.Point(94, 208); $numOffY.Size = New-Object System.Drawing.Size(68, 24)
        $dlg.Controls.Add($numOffY)

        & $mkLbl 'SCALE (x)' 170 190 70 | Out-Null
        $numSc = New-Object System.Windows.Forms.NumericUpDown
        $numSc.DecimalPlaces = 2; $numSc.Increment = 0.05; $numSc.Minimum = 0.25; $numSc.Maximum = 2.50; $numSc.Value = 1.00
        $numSc.BackColor = $colCard; $numSc.ForeColor = $colText
        $numSc.Font = $fontSmall; $numSc.Location = New-Object System.Drawing.Point(170, 208); $numSc.Size = New-Object System.Drawing.Size(68, 24)
        $dlg.Controls.Add($numSc)

        & $mkLbl 'ROTATE (°)' 246 190 70 | Out-Null
        $numRot = New-Object System.Windows.Forms.NumericUpDown
        $numRot.DecimalPlaces = 1; $numRot.Increment = 2.5; $numRot.Minimum = -45; $numRot.Maximum = 45
        $numRot.BackColor = $colCard; $numRot.ForeColor = $colText
        $numRot.Font = $fontSmall; $numRot.Location = New-Object System.Drawing.Point(246, 208); $numRot.Size = New-Object System.Drawing.Size(68, 24)
        $dlg.Controls.Add($numRot)

        $noteLbl = New-Object System.Windows.Forms.Label
        $noteLbl.Text = 'Stats && sprite Offset/Scale/Rotate save to weapon_tuning.json and apply to overridden weapons on next deploy.'
        $noteLbl.Font = $fontSmall; $noteLbl.ForeColor = $colMuted
        $noteLbl.Location = New-Object System.Drawing.Point(18, 244); $noteLbl.Size = New-Object System.Drawing.Size(304, 42)
        $dlg.Controls.Add($noteLbl)

        & $mkLbl 'PREVIEW' 334 16 120 | Out-Null
        $pbPrev = New-Object System.Windows.Forms.PictureBox
        $pbPrev.Location = New-Object System.Drawing.Point(334, 36); $pbPrev.Size = New-Object System.Drawing.Size(208, 200)
        $pbPrev.BackColor = $colCard; $pbPrev.BorderStyle = 'FixedSingle'; $pbPrev.SizeMode = 'Zoom'
        $dlg.Controls.Add($pbPrev)

        $roleLookup = @{}
        foreach ($r in @(Get-SHAssetRoles)) { $roleLookup[$r.Key] = $r }
        $updatePreview = {
            if ($pbPrev.Image) { $old = $pbPrev.Image; $pbPrev.Image = $null; $old.Dispose() }
            $wsIdx = $cmbWs.SelectedIndex
            $selPref = if ($wsIdx -ge 0 -and $wsIdx -lt $wpnSpriteKeys.Count) { $wpnSpriteKeys[$wsIdx] } else { 'CLASSIC' }
            $def = $wtDefs[[Math]::Max(0, $cmbWt.SelectedIndex)]
            $b = $null
            if ($selPref -and $selPref -ne 'CLASSIC') {
                if ($sprLookup.ContainsKey($selPref)) {
                    $sp = $sprLookup[$selPref]
                    $b = Read-SHZipEntryBytes -ZipPath $sp.SourcePack -EntryName $sp.SampleEntry
                }
            }
            elseif ($roleLookup.ContainsKey($def.Role)) {
                $cl = [string]$roleLookup[$def.Role].ClassicSprite
                if ($cl) {
                    $b = Get-SHArchiveEntryBytes -Archive (Join-Path $installDir 'spacehulktest.pk3') -Pattern ('(?i)^' + [regex]::Escape($cl) + '(\.(png|lmp))?$')
                    if (-not $b) {
                        $b = Get-SHArchiveEntryBytes -Archive (Join-Path $installDir 'mods\spacehulk_squad_ai.pk3') -Pattern ('(?i)^sprites/' + [regex]::Escape($cl) + '(\.(png|lmp))?$')
                    }
                }
            }
            if ($b) {
                try { $pbPrev.Image = ConvertFrom-SHImageBytes -Data $b -GameDir $installDir } catch {}
            }
        }

        $loadSelected = {
            $idx = [Math]::Max(0, $cmbWt.SelectedIndex)
            $def = $wtDefs[$idx]
            $cur = if ($wtState.ContainsKey($def.Key)) { $wtState[$def.Key] } else { @{ damage = $def.Dmg; fireRate = $def.Rof; magSize = $def.Mag; offsetX = 0.0; offsetY = 0.0; scale = 1.0; rotation = 0.0 } }
            $numDmg.Value = [Math]::Max(1, [Math]::Min(500, [int]$cur.damage))
            $numRof.Value = [Math]::Max(0.25, [Math]::Min(3.0, [decimal]$cur.fireRate))
            $numMag.Value = [Math]::Max(1, [Math]::Min(2000, [int]$cur.magSize))
            $numOffX.Value = [Math]::Max(-200, [Math]::Min(200, $(if ($cur.Contains('offsetX') -and $null -ne $cur.offsetX) { [decimal]$cur.offsetX } else { 0 })))
            $numOffY.Value = [Math]::Max(-150, [Math]::Min(150, $(if ($cur.Contains('offsetY') -and $null -ne $cur.offsetY) { [decimal]$cur.offsetY } else { 0 })))
            $numSc.Value   = [Math]::Max(0.25, [Math]::Min(2.50, $(if ($cur.Contains('scale') -and $null -ne $cur.scale) { [decimal]$cur.scale } else { 1.0 })))
            $numRot.Value  = [Math]::Max(-45, [Math]::Min(45, $(if ($cur.Contains('rotation') -and $null -ne $cur.rotation) { [decimal]$cur.rotation } else { 0 })))
            $curSpr = if ($ovState.Contains($def.Role) -and $ovState[$def.Role].sprite) { [string]$ovState[$def.Role].sprite } else { [string]$def.DefSpr }
            $foundIdx = 0
            for ($i = 1; $i -lt $wpnSpriteKeys.Count; $i++) {
                if ($wpnSpriteKeys[$i] -eq $curSpr) { $foundIdx = $i; break }
            }
            $cmbWs.SelectedIndex = $foundIdx
            & $updatePreview
        }

        $cmbWt.Add_SelectedIndexChanged($loadSelected)
        $cmbWs.Add_SelectedIndexChanged($updatePreview)

        $btnSave = New-Object System.Windows.Forms.Button
        $btnSave.Text = 'Save && Apply'
        $btnSave.FlatStyle = 'Flat'; $btnSave.BackColor = $colGreen; $btnSave.ForeColor = [System.Drawing.Color]::White
        $btnSave.Font = $fontBody; $btnSave.Location = New-Object System.Drawing.Point(18, 338); $btnSave.Size = New-Object System.Drawing.Size(160, 36)
        $btnSave.Add_Click({
            $def = $wtDefs[[Math]::Max(0, $cmbWt.SelectedIndex)]
            $wtState[$def.Key] = @{
                damage   = [int]$numDmg.Value
                fireRate = [double]$numRof.Value
                magSize  = [int]$numMag.Value
                offsetX  = [double]$numOffX.Value
                offsetY  = [double]$numOffY.Value
                scale    = [double]$numSc.Value
                rotation = [double]$numRot.Value
            }
            $stateDir = Join-Path $installDir 'state'
            if (-not (Test-Path -LiteralPath $stateDir)) { New-Item -ItemType Directory -Force -Path $stateDir | Out-Null }
            [System.IO.File]::WriteAllText($wtPath, ($wtState | ConvertTo-Json -Depth 4), (New-Object System.Text.UTF8Encoding($false)))
            $wsIdx = $cmbWs.SelectedIndex
            $pref = if ($wsIdx -ge 0 -and $wsIdx -lt $wpnSpriteKeys.Count) { $wpnSpriteKeys[$wsIdx] } else { 'CLASSIC' }
            $ovState[$def.Role] = @{ sprite = $pref; height = 20 }
            [void](Save-SHAssetOverrides -GameDir $installDir -Overrides $ovState)
            & $setStatus ('Saved {0}: DMG={1}, ROF={2}x, MAG={3}, SPR={4}' -f $def.Label, [int]$numDmg.Value, [double]$numRof.Value, [int]$numMag.Value, $pref)
        })
        $dlg.Controls.Add($btnSave)

        $btnAdv = New-Object System.Windows.Forms.Button
        $btnAdv.Text = 'Full Asset Picker...'
        $btnAdv.FlatStyle = 'Flat'; $btnAdv.BackColor = $colCard; $btnAdv.ForeColor = $colGold; $btnAdv.FlatAppearance.BorderColor = $colGold
        $btnAdv.Font = $fontSmall; $btnAdv.Location = New-Object System.Drawing.Point(190, 338); $btnAdv.Size = New-Object System.Drawing.Size(160, 36)
        $btnAdv.Add_Click({ [void](Show-SHAssetPicker -OwnerForm $dlg -GameDir $installDir -Visuals $script:Visuals); Update-SHSpritePreviewStrip })
        $dlg.Controls.Add($btnAdv)

        $btnClose = New-Object System.Windows.Forms.Button
        $btnClose.Text = 'Close'; $btnClose.DialogResult = 'OK'
        $btnClose.FlatStyle = 'Flat'; $btnClose.BackColor = $colCard; $btnClose.ForeColor = $colText; $btnClose.FlatAppearance.BorderColor = $colBorder
        $btnClose.Font = $fontSmall; $btnClose.Location = New-Object System.Drawing.Point(422, 338); $btnClose.Size = New-Object System.Drawing.Size(120, 36)
        $dlg.Controls.Add($btnClose)

        $cmbWt.SelectedIndex = 0
        try { [void]$dlg.ShowDialog($form) }
        finally {
            if ($pbPrev.Image) { $pbPrev.Image.Dispose() }
            $dlg.Dispose()
        }
    }
    catch {
        Write-LauncherLog -GameDir $installDir -Level 'ERROR' -Message ('Weapon Lab failed: ' + $_.Exception.Message)
        & $setStatus ('ERROR opening Weapon Lab: ' + $_.Exception.Message)
    }
})
$btnRefreshPacks = New-ArmoryButton -Parent $tabArmory -Text 'Refresh Packs' -X 532 -Y 526 -W 200 -H 34

Update-ArmorySwatches
Update-SHSpritePreviewStrip
& $refreshArmoryPacks
Update-SHChapterLinks

$cmbSpritePack.Add_SelectedIndexChanged({
    if ($script:ArmoryLoading) { return }
    $script:Visuals.spritePack = [string]$cmbSpritePack.SelectedItem
    Save-ArmoryVisuals
    & $setStatus ('Sprite pack: {0} (applies on next deploy)' -f $script:Visuals.spritePack)
    Update-SHSpritePreviewStrip
})
$cmbTexturePack.Add_SelectedIndexChanged({
    if ($script:ArmoryLoading) { return }
    $script:Visuals.texturePack = [string]$cmbTexturePack.SelectedItem
    Save-ArmoryVisuals
    & $setStatus ('Texture pack: {0} (applies on next deploy)' -f $script:Visuals.texturePack)
})
$cmbArmoryChapter.Add_SelectedIndexChanged({
    if ($script:ArmoryLoading) { return }
    $idx = $cmbArmoryChapter.SelectedIndex
    if ($idx -lt 0 -or $idx -ge $script:ArmoryChapterKeys.Count) { return }
    $script:Visuals.chapter = [string]$script:ArmoryChapterKeys[$idx]
    $choice = Get-SHChapterChoice $script:Visuals.chapter
    $script:Visuals.useCustomChapter = [bool]$choice.Custom
    if ($choice.Key -ne 'custom' -and $choice.Armor) {
        $script:Visuals.customArmorHex = [string]$choice.Armor
        $script:Visuals.customTrimHex = [string]$choice.Trim
    }
    Update-ArmorySwatches
    Save-ArmoryVisuals
    Update-SHChapterLinks
    & $setStatus ('Chapter: {0} (applies on next deploy)' -f $choice.Label)
    Update-SHSpritePreviewStrip
})

$pickColor = {
    param([string]$Key)
    $dlg = New-Object System.Windows.Forms.ColorDialog
    $dlg.FullOpen = $true
    $dlg.Color = ConvertFrom-SHHex $script:Visuals[$Key]
    if ($dlg.ShowDialog($form) -eq [System.Windows.Forms.DialogResult]::OK) {
        $script:Visuals[$Key] = ('#{0:X2}{1:X2}{2:X2}' -f $dlg.Color.R, $dlg.Color.G, $dlg.Color.B)
        $script:Visuals.useCustomChapter = $true
        $script:Visuals.chapter = 'custom'
        $script:ArmoryLoading = $true
        $cmbArmoryChapter.SelectedIndex = [array]::IndexOf($script:ArmoryChapterKeys, 'custom')
        $script:ArmoryLoading = $false
        Update-ArmorySwatches
        Save-ArmoryVisuals
        Update-SHChapterLinks
        Update-SHSpritePreviewStrip
    }
    $dlg.Dispose()
}
$btnArmorSwatch.Add_Click({ & $pickColor 'customArmorHex' })
$btnTrimSwatch.Add_Click({ & $pickColor 'customTrimHex' })

$importPack = {
    param([string]$Kind)
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = $(if ($Kind -eq 'sprite') { 'Import Sprite Pack' } else { 'Import Texture Pack' })
    $dlg.Filter = 'Pack files (*.zip;*.pk3;*.wad)|*.zip;*.pk3;*.wad|All files (*.*)|*.*'
    try {
        if ($dlg.ShowDialog($form) -eq [System.Windows.Forms.DialogResult]::OK) {
            & $setStatus ('Importing {0}...' -f [System.IO.Path]::GetFileName($dlg.FileName))
            $res = Import-SpaceHulkSpritePack -Path $dlg.FileName -GameDir $installDir -Kind $Kind
            if ($Kind -eq 'sprite') { $script:Visuals.spritePack = $res.Name } else { $script:Visuals.texturePack = $res.Name }
            Save-ArmoryVisuals
            & $refreshArmoryPacks
            Update-SHSpritePreviewStrip
            $msg = 'Imported {0}: {1} sprites, {2} offsets added, {3} frames renamed' -f $res.Name, $res.Sprites, $res.OffsetsFixed, $res.FramesRenamed
            Write-LauncherLog -GameDir $installDir -Message $msg
            & $setStatus $msg
        }
    }
    catch {
        Write-LauncherLog -GameDir $installDir -Level 'ERROR' -Message ('Import failed: ' + $_.Exception.Message)
        [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Import Failed', 'OK', 'Error') | Out-Null
        & $setStatus ('ERROR importing pack: ' + $_.Exception.Message)
    }
    finally { $dlg.Dispose() }
}
$btnImportSprites.Add_Click({ & $importPack 'sprite' })
$btnImportTextures.Add_Click({ & $importPack 'texture' })

$btnRefreshPacks.Add_Click({
    & $refreshArmoryPacks
    Update-SHSpritePreviewStrip
    & $setStatus 'Pack lists refreshed.'
})
$btnOpenLogs.Add_Click({
    $dir = Get-SHLogsDir $installDir
    Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $dir + '"') | Out-Null
})
$tabs.Add_SelectedIndexChanged({ if ($tabs.SelectedTab -eq $tabArmory) { & $refreshArmoryPacks; Update-SHSpritePreviewStrip } })

# --- Engine exit watch: flag crashes / script errors in the status bar ---
$script:WatchedRuns = New-Object System.Collections.Generic.List[object]
$engineWatch = New-Object System.Windows.Forms.Timer
$engineWatch.Interval = 2000
$engineWatch.Add_Tick({
    if ($null -eq $script:WatchedRuns -or $script:WatchedRuns.Count -eq 0) { return }
    for ($wi = $script:WatchedRuns.Count - 1; $wi -ge 0; $wi--) {
        $run = $script:WatchedRuns[$wi]
        $proc = $run.Process
        if ($null -eq $proc -or -not $proc.HasExited) { continue }
        $script:WatchedRuns.RemoveAt($wi)
        $code = 0
        try { $code = [int]$proc.ExitCode } catch { }
        $errLog = if ($run.PSObject.Properties['EngineErrLog']) { [string]$run.EngineErrLog } else { '' }
        $problem = Test-SHEngineLogProblem -LogPath $run.EngineLog -ErrLogPath $errLog
        if ($code -ne 0 -or $problem) {
            $why = if ($problem) { $problem } else { 'exit code ' + $code }
            $logNote = if ($errLog -and (Test-Path -LiteralPath $errLog) -and ((Get-Item -LiteralPath $errLog).Length -gt 0)) { ('{0} | stderr: {1}' -f $run.EngineLog, $errLog) } else { $run.EngineLog }
            $alert = 'UZDOOM PROBLEM ({0}). See log: {1}' -f $why, $logNote
            Write-LauncherLog -GameDir $installDir -Level 'ERROR' -Message $alert
            & $setStatus $alert
            $lblStatus.ForeColor = $colRed
        }
        else {
            Write-LauncherLog -GameDir $installDir -Message ('UZDoom exited cleanly. Log: ' + $run.EngineLog)
        }
    }
})
$engineWatch.Start()

# Restore last Skirmish selections from last_seed.json so settings persist between launches
try {
    $lastSk = Read-LastSeed -GameDir $installDir
    if ($null -ne $lastSk) {
        if ($lastSk.Contains('missionMode')) { $cmbMission.SelectedIndex = [Math]::Max(0, [Math]::Min($cmbMission.Items.Count - 1, [int]$lastSk.missionMode)) }
        if ($lastSk.Contains('biome') -and $cmbArch.Items.Contains([string]$lastSk.biome)) { $cmbArch.SelectedItem = [string]$lastSk.biome }
        if ($lastSk.Contains('forceType')) { $cmbForce.SelectedIndex = [Math]::Max(0, [Math]::Min($cmbForce.Items.Count - 1, [int]$lastSk.forceType)) }
        if ($lastSk.Contains('enemyFaction')) { $cmbFaction.SelectedIndex = [Math]::Max(0, [Math]::Min($cmbFaction.Items.Count - 1, [int]$lastSk.enemyFaction)) }
        if ($lastSk.Contains('swarm')) { $cmbSwarm.SelectedIndex = [Math]::Max(0, [Math]::Min($cmbSwarm.Items.Count - 1, ([int]$lastSk.swarm - 1))) }
        if ($lastSk.Contains('mapSize') -and $cmbSkMapSize.Items.Contains([string]$lastSk.mapSize)) { $cmbSkMapSize.SelectedItem = [string]$lastSk.mapSize }
        if ($lastSk.Contains('lightingMood') -and $cmbSkLightMood.Items.Contains([string]$lastSk.lightingMood)) { $cmbSkLightMood.SelectedItem = [string]$lastSk.lightingMood }
        if ($lastSk.Contains('squadSize')) { $cmbSkSquadSize.SelectedIndex = [Math]::Max(0, [Math]::Min($cmbSkSquadSize.Items.Count - 1, ([int]$lastSk.squadSize - 1))) }
        if ($lastSk.Contains('squadStance')) { $cmbSkStance.SelectedIndex = [Math]::Max(0, [Math]::Min($cmbSkStance.Items.Count - 1, [int]$lastSk.squadStance)) }
        if ($lastSk.Contains('bossIntensity')) { $cmbSkBossInt.SelectedIndex = [Math]::Max(0, [Math]::Min($cmbSkBossInt.Items.Count - 1, [int]$lastSk.bossIntensity)) }
        if ($lastSk.Contains('aiDirector')) { $chkSkDirector.Checked = [bool]$lastSk.aiDirector }
        if ($lastSk.Contains('operationStages')) { $chkSkOp3.Checked = ([int]$lastSk.operationStages -ge 3) }
        if ($lastSk.Contains('powerOutages')) { $chkSkPower.Checked = ([int]$lastSk.powerOutages -ne 0) }
        if ($lastSk.Contains('guardAllies')) { $chkSkGuard.Checked = ([int]$lastSk.guardAllies -eq 1) }
        if ($lastSk.Contains('mutator')) { $cmbMutator.SelectedIndex = [Math]::Max(0, [Math]::Min($cmbMutator.Items.Count - 1, [int]$lastSk.mutator)) }
    }
} catch {
    Write-LauncherLog -GameDir $installDir -Level 'WARN' -Message ('Failed restoring last Skirmish settings: ' + $_.Exception.Message)
}

[void]$form.ShowDialog()

