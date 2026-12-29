# Space Hulk Armory Asset Picker backend: role catalog, sprite discovery, persistent overrides, and dynamic PK3 builder.
# UTF-8 without BOM.

$script:SHAssetOverrideVersion = 1

function Get-SHAssetOverridesPath {
    param([string]$GameDir)
    if (-not $GameDir) { $GameDir = Get-GzdDefaultGameDir }
    $dir = Join-Path $GameDir 'state'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    return (Join-Path $dir 'asset_overrides.json')
}

function Get-SHAssetRoles {
    # All configurable unit, boss, pickup, and prop roles. Marine reference height = 56u.
    return @(
        @{ Key = 'term_bolter'; Label = 'Stormbolter Term'; Category = 'Squad & Allies'; ActorClass = 'Terminator1'; ExtraClasses = @('SpaceHulkSafeTerminator1'); MpClass = ''; SourceFile = ''; Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true; PerClass = $true; Loyalist = $true; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'TMAAA1'; ClassicSrc = 'tc'; DefaultHeight = 62; MinH = 36; MaxH = 96; Bright = $false; Note = 'Stormbolter & Powerfist (overrides All Terminators)' },
        @{ Key = 'term_flamer'; Label = 'Heavy Flamer Term'; Category = 'Squad & Allies'; ActorClass = 'Terminator2'; ExtraClasses = @('SpaceHulkSafeTerminator2'); MpClass = ''; SourceFile = ''; Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true; PerClass = $true; Loyalist = $true; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'TMBAA1'; ClassicSrc = 'tc'; DefaultHeight = 62; MinH = 36; MaxH = 96; Bright = $false; Note = 'Heavy Flamer & Powerfist (overrides All Terminators)' },
        @{ Key = 'term_cannon'; Label = 'Assault Cannon Term'; Category = 'Squad & Allies'; ActorClass = 'Terminator3'; ExtraClasses = @('SpaceHulkSafeTerminator3'); MpClass = ''; SourceFile = ''; Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true; PerClass = $true; Loyalist = $true; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'TMCAA1'; ClassicSrc = 'tc'; DefaultHeight = 62; MinH = 36; MaxH = 96; Bright = $false; Note = 'Assault Cannon & Powerfist (overrides All Terminators)' },
        @{ Key = 'term_hammer'; Label = 'Thunder Hammer Term'; Category = 'Squad & Allies'; ActorClass = 'Terminator6'; ExtraClasses = @('SpaceHulkSafeTerminator6'); MpClass = ''; SourceFile = ''; Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true; PerClass = $true; Loyalist = $true; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'TMFAA1'; ClassicSrc = 'tc'; DefaultHeight = 62; MinH = 36; MaxH = 96; Bright = $false; Note = 'Thunder Hammer & Stormshield (overrides All Terminators)' },
        @{ Key = 'term_claws'; Label = 'Lightning Claw Term'; Category = 'Squad & Allies'; ActorClass = 'Terminator7'; ExtraClasses = @('SpaceHulkSafeTerminator7'); MpClass = ''; SourceFile = ''; Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true; PerClass = $true; Loyalist = $true; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'TMGAA1'; ClassicSrc = 'tc'; DefaultHeight = 62; MinH = 36; MaxH = 96; Bright = $false; Note = 'Lightning Claws (overrides All Terminators)' },
        @{ Key = 'term_sgt'; Label = 'Sergeant Term'; Category = 'Squad & Allies'; ActorClass = 'TerminatorSergeant4'; ExtraClasses = @('SpaceHulkSafeSergeant4'); MpClass = ''; SourceFile = ''; Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true; PerClass = $true; Loyalist = $true; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'TSDAA1'; ClassicSrc = 'tc'; DefaultHeight = 62; MinH = 36; MaxH = 96; Bright = $false; Note = 'Stormbolter & Forcesword (overrides All Terminators)' },
        @{ Key = 'terminator';         Label = 'All Terminators';         Category = 'Squad & Allies';  ActorClass = 'Terminator1';              ExtraClasses = @('Terminator2','Terminator3','Terminator6','Terminator7','TerminatorSergeant4','SpaceHulkSafeTerminator1','SpaceHulkSafeTerminator2','SpaceHulkSafeTerminator3','SpaceHulkSafeTerminator6','SpaceHulkSafeTerminator7','SpaceHulkSafeSergeant4'); MpClass = '';                        SourceFile = '';                  Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true;  Loyalist = $true;  Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'TMAAA1'; ClassicSrc = 'tc';   DefaultHeight = 62; MinH = 36; MaxH = 96; Bright = $false; Note = 'TC Terminator (sprite swap keeps original behavior)' }
        @{ Key = 'tactical';           Label = 'Tactical Astartes';  Category = 'Squad & Allies';  ActorClass = 'SH_AstartesTactical';      ExtraClasses = @(); MpClass = 'SH_MP_AstartesTactical';   SourceFile = 'astartes.zs';       Kind = 'unit'; SizeOnly = $false; Loyalist = $true;  Apothecary = $false; DefaultSprite = 'MARS';    ClassicSprite = 'PLAYA1'; ClassicSrc = 'iwad'; DefaultHeight = 56; MinH = 32; MaxH = 96; Bright = $false; Note = 'Friendly Tactical Marine (chapter-tinted)' }
        @{ Key = 'assault';            Label = 'Assault Astartes';   Category = 'Squad & Allies';  ActorClass = 'SH_AstartesAssault';       ExtraClasses = @(); MpClass = 'SH_MP_AstartesAssault';    SourceFile = 'astartes.zs';       Kind = 'unit'; SizeOnly = $false; Loyalist = $true;  Apothecary = $false; DefaultSprite = 'ASLT';    ClassicSprite = 'PLAYA1'; ClassicSrc = 'iwad'; DefaultHeight = 58; MinH = 32; MaxH = 96; Bright = $false; Note = 'Friendly Melee Assault Marine (chapter-tinted)' }
        @{ Key = 'devastator';         Label = 'Devastator';         Category = 'Squad & Allies';  ActorClass = 'SH_AstartesDevastator';    ExtraClasses = @(); MpClass = 'SH_MP_AstartesDevastator'; SourceFile = 'astartes.zs';       Kind = 'unit'; SizeOnly = $false; Loyalist = $true;  Apothecary = $false; DefaultSprite = 'MARA';    ClassicSprite = 'PLAYA1'; ClassicSrc = 'iwad'; DefaultHeight = 56; MinH = 32; MaxH = 96; Bright = $false; Note = 'Friendly Heavy Weapons Marine (chapter-tinted)' }
        @{ Key = 'apothecary';         Label = 'Apothecary';         Category = 'Squad & Allies';  ActorClass = 'SH_AstartesApothecary';    ExtraClasses = @(); MpClass = 'SH_MP_AstartesApothecary'; SourceFile = 'astartes.zs';       Kind = 'unit'; SizeOnly = $false; Loyalist = $true;  Apothecary = $true;  DefaultSprite = 'MEDC';    ClassicSprite = 'PLAYA1'; ClassicSrc = 'iwad'; DefaultHeight = 56; MinH = 32; MaxH = 96; Bright = $false; Note = 'Friendly Squad Medic (off-white chapter tint)' }
        @{ Key = 'guard';              Label = 'Imperial Guard';     Category = 'Squad & Allies';  ActorClass = 'SH_ImperialGuard';         ExtraClasses = @(); MpClass = 'SH_MP_ImperialGuard';      SourceFile = 'guard_allies.zs';   Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'FLAK';    ClassicSprite = 'POSSA1'; ClassicSrc = 'iwad'; DefaultHeight = 52; MinH = 28; MaxH = 88; Bright = $false; Note = 'Allied Imperial Guard trooper' }

        @{ Key = 'genestealer';        Label = 'Genestealer';        Category = 'Enemies';         ActorClass = 'Genestealer1';             ExtraClasses = @('Genestealer2'); MpClass = '';          SourceFile = '';                  Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true;  Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'GSAAA1'; ClassicSrc = 'tc';   DefaultHeight = 56; MinH = 32; MaxH = 96; Bright = $false; Note = 'TC Genestealer (sprite swap keeps original behavior)' }
        @{ Key = 'neophyte';           Label = 'Cult Neophyte';      Category = 'Enemies';         ActorClass = 'SH_CultNeophyte';          ExtraClasses = @(); MpClass = 'SH_MP_CultNeophyte';       SourceFile = 'cultists.zs';       Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CULT';    ClassicSprite = 'POSSA1'; ClassicSrc = 'iwad'; DefaultHeight = 54; MinH = 28; MaxH = 96; Bright = $false; Note = 'Genestealer Cult light gunman' }
        @{ Key = 'acolyte';            Label = 'Cult Acolyte';       Category = 'Enemies';         ActorClass = 'SH_CultAcolyte';           ExtraClasses = @(); MpClass = 'SH_MP_CultAcolyte';        SourceFile = 'cultists.zs';       Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'HIVE';    ClassicSprite = 'SPOSA1'; ClassicSrc = 'iwad'; DefaultHeight = 56; MinH = 28; MaxH = 96; Bright = $false; Note = 'Genestealer Cult hybrid melee/assault' }
        @{ Key = 'magus';              Label = 'Cult Magus';         Category = 'Enemies';         ActorClass = 'SH_CultMagus';             ExtraClasses = @(); MpClass = 'SH_MP_CultMagus';          SourceFile = 'cultists.zs';       Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CULT';    ClassicSprite = 'CPOSA1'; ClassicSrc = 'iwad'; DefaultHeight = 62; MinH = 32; MaxH = 104; Bright = $false; Note = 'Genestealer Cult psyker (default CULT replaces old PLSG Plasma Marine stand-in)' }
        @{ Key = 'chaoscultist';       Label = 'Chaos Cultist';      Category = 'Enemies';         ActorClass = 'SH_ChaosCultist';          ExtraClasses = @(); MpClass = 'SH_MP_ChaosCultist';       SourceFile = 'factions_extra.zs'; Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CULT';    ClassicSprite = 'POSSA1'; ClassicSrc = 'iwad'; DefaultHeight = 54; MinH = 28; MaxH = 96; Bright = $false; Note = 'Chaos Warband heretic cultist' }
        @{ Key = 'traitor';            Label = 'Traitor Marine';     Category = 'Enemies';         ActorClass = 'SH_TraitorMarine';         ExtraClasses = @(); MpClass = 'SH_MP_TraitorMarine';      SourceFile = 'factions_extra.zs'; Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'RNGM';    ClassicSprite = 'PLAYA1'; ClassicSrc = 'iwad'; DefaultHeight = 58; MinH = 32; MaxH = 100; Bright = $false; Note = 'Chaos Space Marine' }
        @{ Key = 'orkboy';             Label = 'Ork Boy';            Category = 'Enemies';         ActorClass = 'SH_OrkBoy';                ExtraClasses = @(); MpClass = 'SH_MP_OrkBoy';             SourceFile = 'factions_extra.zs'; Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'ORCB';    ClassicSprite = 'SPOSA1'; ClassicSrc = 'iwad'; DefaultHeight = 56; MinH = 28; MaxH = 96; Bright = $false; Note = 'Ork Waaagh infantry' }
        @{ Key = 'orknob';             Label = 'Ork Nob';            Category = 'Enemies';         ActorClass = 'SH_OrkNob';                ExtraClasses = @(); MpClass = 'SH_MP_OrkNob';             SourceFile = 'factions_extra.zs'; Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'ORCB';    ClassicSprite = 'CPOSA1'; ClassicSrc = 'iwad'; DefaultHeight = 66; MinH = 36; MaxH = 112; Bright = $false; Note = 'Ork Waaagh elite brute' }

        @{ Key = 'chaoslord';          Label = 'Chaos Lord';         Category = 'Bosses';          ActorClass = 'SH_ChaosLord';             ExtraClasses = @(); MpClass = 'SH_MP_ChaosLord';          SourceFile = 'factions_extra.zs'; Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'RNGM';    ClassicSprite = 'BOSSA1'; ClassicSrc = 'iwad'; DefaultHeight = 76; MinH = 48; MaxH = 128; Bright = $false; Note = 'Chaos Warband apex boss' }
        @{ Key = 'warboss';            Label = 'Ork Warboss';        Category = 'Bosses';          ActorClass = 'SH_OrkWarboss';            ExtraClasses = @(); MpClass = 'SH_MP_OrkWarboss';         SourceFile = 'factions_extra.zs'; Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'ORCB';    ClassicSprite = 'BOSSA1'; ClassicSrc = 'iwad'; DefaultHeight = 84; MinH = 52; MaxH = 136; Bright = $false; Note = 'Ork Waaagh apex boss' }
        @{ Key = 'broodlord';          Label = 'Broodlord';          Category = 'Bosses';          ActorClass = 'SH_Broodlord';             ExtraClasses = @(); MpClass = 'SH_MP_Broodlord';          SourceFile = 'bosses.zs';         Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'BRUD';    ClassicSprite = 'BOSSA1'; ClassicSrc = 'iwad'; DefaultHeight = 84; MinH = 52; MaxH = 136; Bright = $false; Note = 'Pure Brood apex boss' }
        @{ Key = 'patriarch';          Label = 'Cult Patriarch';     Category = 'Bosses';          ActorClass = 'SH_CultPatriarch';         ExtraClasses = @(); MpClass = 'SH_MP_CultPatriarch';      SourceFile = 'bosses.zs';         Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'BRUD';    ClassicSprite = 'BOS2A1'; ClassicSrc = 'iwad'; DefaultHeight = 84; MinH = 52; MaxH = 136; Bright = $false; Note = 'Genestealer Cult apex boss' }

        @{ Key = 'ammo_crate';         Label = 'Ammo Crate';         Category = 'Props & Pickups'; ActorClass = 'SpaceHulkAmmoCache';                  ExtraClasses = @(); MpClass = '';                         SourceFile = '';                  Kind = 'prop'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'AMMO';    ClassicSprite = 'AMMOA0'; ClassicSrc = 'iwad'; DefaultHeight = 20; MinH = 10; MaxH = 64; Bright = $false; Note = 'Ammo cache pickup' }
        @{ Key = 'medikit';            Label = 'Medikit';            Category = 'Props & Pickups'; ActorClass = 'SpaceHulkMedicaePack';                  ExtraClasses = @(); MpClass = '';                         SourceFile = '';                  Kind = 'prop'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'MEDK';    ClassicSprite = 'MEDIA0'; ClassicSrc = 'iwad'; DefaultHeight = 20; MinH = 10; MaxH = 64; Bright = $false; Note = 'Medikit health pickup' }
        @{ Key = 'armor_light';        Label = 'Armor Vest';         Category = 'Props & Pickups'; ActorClass = 'GreenArmor';               ExtraClasses = @(); MpClass = '';                         SourceFile = '';                  Kind = 'prop'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'ARMR';    ClassicSprite = 'ARM1A0'; ClassicSrc = 'iwad'; DefaultHeight = 26; MinH = 12; MaxH = 64; Bright = $false; Note = 'Standard armor pickup (GreenArmor)' }
        @{ Key = 'armor_heavy';        Label = 'Heavy Armor';        Category = 'Props & Pickups'; ActorClass = 'BlueArmor';                ExtraClasses = @(); MpClass = '';                         SourceFile = '';                  Kind = 'prop'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'ARMS';    ClassicSprite = 'ARM2A0'; ClassicSrc = 'iwad'; DefaultHeight = 24; MinH = 12; MaxH = 64; Bright = $false; Note = 'Heavy armor pickup (BlueArmor)' }
        @{ Key = 'explosive_barrel';   Label = 'Explosive Barrel';   Category = 'Props & Pickups'; ActorClass = 'ExplosiveBarrel';          ExtraClasses = @(); MpClass = '';                         SourceFile = '';                  Kind = 'prop'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'BARL';    ClassicSprite = 'BAR1A0'; ClassicSrc = 'iwad'; DefaultHeight = 32; MinH = 16; MaxH = 72; Bright = $false; Note = 'Map explosive barrel prop' }
        @{ Key = 'promethium_barrel';  Label = 'Promethium Barrel';  Category = 'Props & Pickups'; ActorClass = 'SH_PromethiumBarrel';      ExtraClasses = @(); MpClass = '';                         SourceFile = 'guard_allies.zs';   Kind = 'prop'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'BARL';    ClassicSprite = 'BAR1A0'; ClassicSrc = 'iwad'; DefaultHeight = 34; MinH = 16; MaxH = 72; Bright = $false; Note = 'Space Hulk incendiary barrel' }
        @{ Key = 'broodnest';          Label = 'Brood Nest';         Category = 'Props & Pickups'; ActorClass = 'SpaceHulkBroodNest';       ExtraClasses = @(); MpClass = 'SH_MP_BroodNest';          SourceFile = 'spitter.zs';        Kind = 'prop'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'EGGS';    ClassicSprite = 'TBLUA0'; ClassicSrc = 'iwad'; DefaultHeight = 48; MinH = 20; MaxH = 96; Bright = $false; Note = 'Purge mission Brood Nest target' }
        @{ Key = 'extract_beacon';     Label = 'Extract Beacon';     Category = 'Props & Pickups'; ActorClass = 'SpaceHulkExtractBeacon';   ExtraClasses = @(); MpClass = '';                         SourceFile = 'spitter.zs';        Kind = 'prop'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'BEAC';    ClassicSprite = 'TREDA0'; ClassicSrc = 'iwad'; DefaultHeight = 46; MinH = 20; MaxH = 96; Bright = $true;  Note = 'Extraction zone beacon' }
        @{ Key = 'strongpoint_beacon'; Label = 'Strongpoint Beacon'; Category = 'Props & Pickups'; ActorClass = 'SH_StrongpointBeacon';     ExtraClasses = @(); MpClass = '';                         SourceFile = 'mission.zs';        Kind = 'prop'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'BEAC';    ClassicSprite = 'TREDA0'; ClassicSrc = 'iwad'; DefaultHeight = 46; MinH = 20; MaxH = 96; Bright = $true;  Note = 'Capture strongpoint beacon' }
        @{ Key = 'relic';              Label = 'Relic / Cogitator';  Category = 'Props & Pickups'; ActorClass = 'SpaceHulkRelic';           ExtraClasses = @(); MpClass = '';                         SourceFile = 'spitter.zs';        Kind = 'prop'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'TERM';    ClassicSprite = 'TGRNA0'; ClassicSrc = 'iwad'; DefaultHeight = 42; MinH = 18; MaxH = 88; Bright = $true;  Note = 'Relic retrieval objective' }
        @{ Key = 'holdout_node';       Label = 'Holdout Node';       Category = 'Props & Pickups'; ActorClass = 'SpaceHulkHoldoutNode';     ExtraClasses = @(); MpClass = '';                         SourceFile = 'spitter.zs';        Kind = 'prop'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'BULK';    ClassicSprite = 'TBLUA0'; ClassicSrc = 'iwad'; DefaultHeight = 52; MinH = 20; MaxH = 96; Bright = $true;  Note = 'Defense holdout node' }
    )
}

function Get-SHSpriteFriendlyNames {
    return @{
        BRCS = 'Heavy Breacher (Slug Cannon)'
        BRCF = 'Heavy Breacher (Heavy Flamer)'
        BRCA = 'Heavy Breacher (Autocannon)'
        MARS = 'Tactical Brother (Slug Rifle)'
        MARF = 'Tactical Brother (Heavy Flamer)'
        MARA = 'Tactical Brother (Autocannon)'
        CAPN = 'Squad Captain (Blade & Pistol)'
        ASLT = 'Melee Assault Breacher (Shield & Hammer)'
        MEDC = 'Combat Medic (Pistol & Drill)'
        PLSG = 'Heavy Plasma Gunner (Space Marine)'
        FLAK = 'Frontline Flak Trooper (Guard)'
        PDFM = 'Garrison Militia (PDF)'
        SWAM = 'Swarm Bio-Hunter (Small Alien)'
        STLK = 'Ambush Stalker (Genestealer-style)'
        HIVE = 'Hive Bio-Trooper (Tyranid Warrior)'
        BRUD = 'Brood Alpha Boss (Apex Xeno)'
        RNGM = 'Spiked Renegade Marine (Chaos)'
        CULT = 'Cultist Zealot (Hooded Heretic)'
        GRTC = 'Scrap-Gretchin (Small Ork)'
        ORCB = 'Scrap-Orc Brute (Ork)'
        AMMO = 'Ammo Crate (Pickup)'
        CELL = 'Energy Cell (Pickup)'
        MEDK = 'Medikit (Pickup)'
        ARMR = 'Armor Vest (Pickup)'
        ARMS = 'Heavy Armor (Pickup)'
        DRUM = 'Supply Drum (Pickup)'
        FUEL = 'Promethium Fuel Can (Pickup)'
        KEYC = 'Keycard / Data-Slate (Pickup)'
        BARL = 'Hazard Barrel (Prop)'
        BEAC = 'Signal Beacon (Prop)'
        BULK = 'Bulkhead Console (Prop)'
        CRPM = 'Fallen Marine Corpse (Prop)'
        EGGS = 'Xeno Egg Cluster (Prop)'
        GORP = 'Gore Pile (Prop)'
        TERM = 'Cogitator Terminal (Prop)'
        VENT = 'Deck Vent Grate (Prop)'
    }
}

function Read-SHAssetOverrides {
    param([string]$GameDir)
    $out = [ordered]@{}
    $path = Get-SHAssetOverridesPath $GameDir
    if (Test-Path -LiteralPath $path) {
        try {
            $j = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
            $rolesObj = if ($null -ne $j -and ($j.PSObject.Properties.Name -contains 'roles')) { $j.roles } else { $j }
            if ($null -ne $rolesObj) {
                foreach ($p in $rolesObj.PSObject.Properties) {
                    $val = $p.Value
                    if ($null -ne $val) {
                        $spr = if ($val.PSObject.Properties.Name -contains 'sprite' -and $val.sprite) { ([string]$val.sprite).Trim().ToUpperInvariant() } else { '' }
                        $ht  = if ($val.PSObject.Properties.Name -contains 'height' -and $null -ne $val.height) { [int]$val.height } else { 0 }
                        if ($spr -or $ht -gt 0) {
                            $out[$p.Name] = [ordered]@{ sprite = $spr; height = $ht }
                        }
                    }
                }
            }
        }
        catch {
            Write-LauncherLog -GameDir $GameDir -Level 'WARN' -Message ('Could not read asset_overrides.json: ' + $_.Exception.Message)
        }
    }
    return $out
}

function Save-SHAssetOverrides {
    param([string]$GameDir, [System.Collections.IDictionary]$Overrides)
    $path = Get-SHAssetOverridesPath $GameDir
    $clean = [ordered]@{}
    foreach ($k in @($Overrides.Keys)) {
        $e = $Overrides[$k]
        if ($null -ne $e) {
            $spr = ([string]$e.sprite).Trim().ToUpperInvariant()
            $ht  = [int]$e.height
            if ($spr -or $ht -gt 0) {
                $clean[$k] = [ordered]@{ sprite = $spr; height = $ht }
            }
        }
    }
    $doc = [ordered]@{
        version = $script:SHAssetOverrideVersion
        roles   = $clean
    }
    [System.IO.File]::WriteAllText($path, ($doc | ConvertTo-Json -Depth 5), $script:SHUtf8NoBom)
    return $path
}

function Get-SHAvailableSpriteSets {
    param([string]$GameDir, [string]$ActivePackPath = '')
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $names = Get-SHSpriteFriendlyNames
    $skip = @('ACID','ACNF','ACNG','ACNR','AUSP','BIOP','BLDG','BLDP','BLDR','EXPL','FLMF','FLMG','FLMJ','FLMR','LAUS','LCHN','LFST','LMED','LSHD','LSWD','MUZF','PLBS','PUFF','PWRF','RACN','RFLM','RPLS','RSLG','SLGF','SLGG','SLGR','SPKC','TRCR','MEDI','PLAS')

    $sources = New-Object System.Collections.Generic.List[string]
    if ($ActivePackPath -and (Test-Path -LiteralPath $ActivePackPath)) { $sources.Add($ActivePackPath) }
    $packDir = Get-SHPackDir -GameDir $GameDir -Kind 'sprite'
    foreach ($cand in @('SH_MasterPack_Retro96.pk3', 'SH_MasterPack_HD.pk3')) {
        $p = Join-Path $packDir $cand
        if ((Test-Path -LiteralPath $p) -and -not ($sources -contains $p)) { $sources.Add($p) }
    }
    $root = Get-GzdProjectRoot
    $texZip = Join-Path $root 'SH texpak1.zip'
    if ((Test-Path -LiteralPath $texZip) -and -not ($sources -contains $texZip)) { $sources.Add($texZip) }

    $found = [ordered]@{}
    foreach ($src in $sources) {
        $zip = $null
        try {
            $zip = [System.IO.Compression.ZipFile]::OpenRead($src)
            $byPref = @{}
            foreach ($ent in $zip.Entries) {
                $fn = $ent.FullName
                if ($fn -notmatch '(?i)^sprites/(?:.*/)?([A-Z0-9]{4})([A-Z])([0-8])([A-Z][0-8])?\.png$') { continue }
                $pref = $matches[1].ToUpperInvariant()
                if ($skip -contains $pref) { continue }
                if ($found.Contains($pref)) { continue }
                $frm = $matches[2].ToUpperInvariant()
                if (-not $byPref.ContainsKey($pref)) {
                    $byPref[$pref] = @{ Frames = (New-Object System.Collections.Generic.HashSet[string]); Count = 0; Sample = ''; Entries = (New-Object System.Collections.Generic.List[string]) }
                }
                [void]$byPref[$pref].Frames.Add($frm)
                $byPref[$pref].Count++
                $byPref[$pref].Entries.Add($fn)
                if (-not $byPref[$pref].Sample -or $fn -match '(?i)A[01]\.png$') {
                    $byPref[$pref].Sample = $fn
                }
            }
            foreach ($pref in ($byPref.Keys | Sort-Object)) {
                $info = $byPref[$pref]
                $kind = if ($info.Count -ge 8) { 'unit' } else { 'prop' }
                $desc = if ($names.ContainsKey($pref)) { $names[$pref] } else { 'Pack Sprite' }
                $found[$pref] = @{
                    Prefix       = $pref
                    Description  = $desc
                    Label        = ('{0} - {1} ({2}f)' -f $pref, $desc, $info.Count)
                    Kind         = $kind
                    FrameCount   = $info.Count
                    FrameLetters = @($info.Frames | Sort-Object)
                    SourcePack   = $src
                    SampleEntry  = $info.Sample
                    Entries      = @($info.Entries)
                }
            }
        }
        catch { }
        finally { if ($zip) { $zip.Dispose() } }
    }

    $result = New-Object System.Collections.Generic.List[hashtable]
    $result.Add(@{
        Prefix       = 'CLASSIC'
        Description  = 'Classic / Base Game Default'
        Label        = 'CLASSIC - Base Game / TC Default'
        Kind         = 'classic'
        FrameCount   = 0
        FrameLetters = @()
        SourcePack   = ''
        SampleEntry  = ''
        Entries      = @()
    })
    foreach ($k in ($found.Keys | Sort-Object)) {
        $result.Add($found[$k])
    }
    return @($result)
}

function Read-SHZipEntryBytes {
    param([string]$ZipPath, [string]$EntryName)
    if (-not $ZipPath -or -not $EntryName -or -not (Test-Path -LiteralPath $ZipPath)) { return $null }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $z = $null
    try {
        $z = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
        $e = $z.GetEntry($EntryName)
        if (-not $e) { return $null }
        $ms = New-Object System.IO.MemoryStream
        $st = $e.Open()
        try { $st.CopyTo($ms); return $ms.ToArray() }
        finally { $st.Dispose(); $ms.Dispose() }
    }
    catch { return $null }
    finally { if ($z) { $z.Dispose() } }
}

function Get-SHPngHeight {
    param([byte[]]$Bytes)
    if ($null -eq $Bytes -or $Bytes.Length -lt 24) { return 0 }
    if ($Bytes[0] -eq 0x89 -and $Bytes[1] -eq 0x50 -and $Bytes[2] -eq 0x4E -and $Bytes[3] -eq 0x47) {
        return ([int]$Bytes[20] -shl 24) -bor ([int]$Bytes[21] -shl 16) -bor ([int]$Bytes[22] -shl 8) -bor [int]$Bytes[23]
    }
    return 0
}

function Get-SHRoleEffectiveConfig {
    param([hashtable]$Role, [System.Collections.IDictionary]$Overrides, [bool]$HasPack)
    $ov = if ($null -ne $Overrides -and $Overrides.Contains($Role.Key)) { $Overrides[$Role.Key] } else { $null }
    $defSpr = if ($HasPack) { [string]$Role.DefaultSprite } else { 'CLASSIC' }
    if ($Role.SizeOnly) { $defSpr = 'CLASSIC' }
    $spr = if ($null -ne $ov -and $ov.sprite) { ([string]$ov.sprite).ToUpperInvariant() } else { $defSpr }
    if ($Role.SizeOnly) { $spr = 'CLASSIC' }
    $ht = if ($null -ne $ov -and [int]$ov.height -gt 0) { [int]$ov.height } else { [int]$Role.DefaultHeight }
    return @{
        Sprite   = $spr
        Height   = $ht
        IsCustom = ($null -ne $ov)
    }
}

function Get-SHSpritePreviewBitmap {
    param(
        [string]$GameDir,
        [hashtable]$Role,
        [string]$SpritePrefix,
        [System.Collections.IDictionary]$SpriteMap,
        [string]$ChapterKey = '',
        [string]$CustomArmorHex = ''
    )
    $bytes = $null
    $isDoom = $false
    $srcLabel = 'Classic'
    $pixH = 56
    $pref = ([string]$SpritePrefix).Trim().ToUpperInvariant()

    if ($pref -and $pref -ne 'CLASSIC' -and $null -ne $SpriteMap -and $SpriteMap.Contains($pref)) {
        $sp = $SpriteMap[$pref]
        $bytes = Read-SHZipEntryBytes -ZipPath $sp.SourcePack -EntryName $sp.SampleEntry
        if ($bytes) {
            $srcLabel = $pref
            $h = Get-SHPngHeight $bytes
            if ($h -gt 0) { $pixH = $h }
        }
    }
    if (-not $bytes) {
        $classicLump = [string]$Role.ClassicSprite
        if ([string]$Role.ClassicSrc -eq 'tc') {
            $bytes = Get-SHArchiveEntryBytes -Archive (Join-Path $GameDir 'spacehulktest.pk3') -Pattern ('(?i)^' + $classicLump + '\.(png)?$')
        }
        if (-not $bytes) {
            $bytes = Get-SHArchiveEntryBytes -Archive (Join-Path $GameDir 'freedoom2.wad') -Pattern ('(?i)^' + $classicLump + '$')
        }
    }
    if (-not $bytes) { return @{ Bitmap = $null; Source = 'Missing'; PixelHeight = 56 } }

    $bmp = $null
    try { $bmp = ConvertFrom-SHImageBytes -Data $bytes -GameDir $GameDir } catch { $bmp = $null }
    if (-not $bmp) { return @{ Bitmap = $null; Source = 'Error'; PixelHeight = $pixH } }
    if ($pixH -le 0) { $pixH = $bmp.Height }

    if ([bool]$Role.Loyalist -and $ChapterKey) {
        $tint = Get-SHChapterTint -Visuals @{ chapter = $ChapterKey; customArmorHex = $CustomArmorHex }
        if ($tint -and -not ([bool]$Role.Apothecary -and -not [bool]$tint.Custom)) {
            $tinted = Copy-SHTintedBitmap -Source $bmp -Tint $tint
            $bmp.Dispose()
            $bmp = $tinted
        }
    }
    return @{ Bitmap = $bmp; Source = $srcLabel; PixelHeight = $pixH }
}

function Get-SHClassStatesBlock {
    param([string]$SourcePath, [string]$ClassName)
    if (-not (Test-Path -LiteralPath $SourcePath)) { return $null }
    $raw = Get-Content -LiteralPath $SourcePath -Raw
    $m = [regex]::Match($raw, '(?m)^[ \t]*class[ \t]+' + [regex]::Escape($ClassName) + '\b')
    if (-not $m.Success) { return $null }
    $st = [regex]::Match($raw.Substring($m.Index), '\bStates\s*\{')
    if (-not $st.Success) { return $null }
    $start = $m.Index + $st.Index + $st.Length
    $depth = 1
    $i = $start
    while ($i -lt $raw.Length -and $depth -gt 0) {
        $ch = $raw[$i]
        if ($ch -eq '{') { $depth++ }
        elseif ($ch -eq '}') { $depth-- }
        $i++
    }
    if ($depth -ne 0) { return $null }
    return $raw.Substring($start, ($i - 1) - $start)
}

function Convert-SHStatesForSprite {
    param([string]$StatesBody, [string]$NewPrefix, [string[]]$AvailableFrames)
    $nl = [Environment]::NewLine
    $avail = New-Object System.Collections.Generic.HashSet[string]
    foreach ($f in $AvailableFrames) { [void]$avail.Add($f.ToUpperInvariant()) }
    $firstFrame = if ($AvailableFrames.Count -gt 0) { $AvailableFrames[0].ToUpperInvariant() } else { 'A' }
    $lastFrame  = if ($AvailableFrames.Count -gt 0) { $AvailableFrames[$AvailableFrames.Count - 1].ToUpperInvariant() } else { 'A' }

    $lines = $StatesBody -split '\r?\n'
    $out = New-Object System.Collections.Generic.List[string]
    foreach ($line in $lines) {
        if ($line -match '^([ \t]*)([A-Z0-9]{4})([ \t]+)([A-Z]+)([ \t]+-?\d+.*)$') {
            $indent = $matches[1]
            $origSpr = $matches[2]
            $sp1 = $matches[3]
            $frames = $matches[4]
            $rest = $matches[5]
            if ($origSpr -eq 'TNT1' -or $origSpr -eq '----' -or $origSpr -eq '####') {
                $out.Add($line)
                continue
            }
            $mapped = ''
            foreach ($ch in $frames.ToCharArray()) {
                $s = ([string]$ch).ToUpperInvariant()
                if ($avail.Contains($s)) {
                    $mapped += $s
                }
                elseif ([int][char]$s -ge [int][char]'H') {
                    $mapped += $lastFrame
                }
                else {
                    $mapped += $firstFrame
                }
            }
            $out.Add($indent + $NewPrefix + $sp1 + $mapped + $rest)
        }
        else {
            $out.Add($line)
        }
    }
    return ($out -join $nl)
}

function Write-SHAssetOverridePack {
    param([string]$GameDir, [System.Collections.IDictionary]$Visuals)
    if (-not $GameDir) { $GameDir = Get-GzdDefaultGameDir }
    if ($null -eq $Visuals) { $Visuals = Read-SHVisuals $GameDir }
    $nl = [Environment]::NewLine
    $inv = [System.Globalization.CultureInfo]::InvariantCulture

    $activePack = Resolve-SHPackPath -GameDir $GameDir -Kind 'sprite' -Name ([string]$Visuals.spritePack)
    $hasPack = [bool]($activePack -and (Test-Path -LiteralPath $activePack))
    $isRawTexpak = $false
    if ($hasPack) {
        try {
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $zt = [System.IO.Compression.ZipFile]::OpenRead($activePack)
            $hasMp = [bool]($zt.Entries | Where-Object { $_.FullName -ieq 'zscript/masterpack.zs' } | Select-Object -First 1)
            $zt.Dispose()
            $isRawTexpak = (-not $hasMp)
        }
        catch { }
    }

    $overrides = Read-SHAssetOverrides -GameDir $GameDir
    $roles = Get-SHAssetRoles
    $spriteList = Get-SHAvailableSpriteSets -GameDir $GameDir -ActivePackPath $activePack
    $spriteMap = @{}
    foreach ($sp in $spriteList) { $spriteMap[$sp.Prefix] = $sp }

    $activePackPrefs = New-Object System.Collections.Generic.HashSet[string]
    if ($hasPack) {
        try {
            $za = [System.IO.Compression.ZipFile]::OpenRead($activePack)
            foreach ($ent in $za.Entries) {
                if ($ent.FullName -match '(?i)^sprites/(?:.*/)?([A-Z0-9]{4})[A-Z][0-8].*\.png$') {
                    [void]$activePackPrefs.Add($matches[1].ToUpperInvariant())
                }
            }
            $za.Dispose()
        }
        catch { }
    }

    $srcZscriptDir = Join-Path (Get-GzdSquadAiSourceDir) 'zscript'
    $zsClasses  = New-Object System.Collections.Generic.List[string]
    $mapLines   = New-Object System.Collections.Generic.List[string]
    $scaleLines = New-Object System.Collections.Generic.List[string]
    $copyJobs   = New-Object System.Collections.Generic.List[hashtable]
    $copiedPrefixes = New-Object System.Collections.Generic.HashSet[string]
    $propSlot = 0
    $swapLines = New-Object System.Collections.Generic.List[string]

    foreach ($role in $roles) {
        $eff = Get-SHRoleEffectiveConfig -Role $role -Overrides $overrides -HasPack $hasPack
        $needEmit = $false
        if ($eff.IsCustom) {
            $needEmit = $true
        }
        elseif ($hasPack) {
            if ($role.Key -eq 'magus' -or ($isRawTexpak -and -not $role.SizeOnly)) {
                $needEmit = $true
            }
        }
        if (-not $needEmit) { continue }

        if ($role.ContainsKey('RuntimeSwap') -and $eff.Sprite -ne 'CLASSIC') {
            if (-not $spriteMap.ContainsKey($eff.Sprite)) { continue }
            $sp = $spriteMap[$eff.Sprite]
            $pixH = Get-SHPngHeight (Read-SHZipEntryBytes -ZipPath $sp.SourcePack -EntryName $sp.SampleEntry)
            if ($pixH -le 0) { $pixH = 100 }
            $sc = ([Math]::Round(([double]$eff.Height / [double]$pixH), 4)).ToString($inv)
            if (-not $activePackPrefs.Contains($sp.Prefix) -and -not $copiedPrefixes.Contains($sp.Prefix)) {
                [void]$copiedPrefixes.Add($sp.Prefix)
                $copyJobs.Add(@{ SourcePack = $sp.SourcePack; Entries = @($sp.Entries); OrigPrefix = $sp.Prefix; DestPrefix = $sp.Prefix })
            }
            $bc = if ($role.Key -eq 'terminator') { 'TerminatorBase' } else { 'GenestealerBase' }
            $cond = "mo is '$bc'"
            if ($role.ContainsKey('PerClass')) { $cond = "c == '$($role.ActorClass)' || c == '$($role.ExtraClasses[0])'" }
            $anim = if ($sp.FrameLetters.Count -ge 12) { 1 } else { 0 }
            $swapLines.Add(("        if ({0}) {{ TrackSwap(mo, Actor.GetSpriteIndex('{1}'), {2}, {3}); return; }}" -f $cond, $sp.Prefix, $sc, $anim))
            continue
        }
        if ($eff.Sprite -eq 'CLASSIC' -or $role.SizeOnly) {
            $ratio = [Math]::Round(([double]$eff.Height / [double]$role.DefaultHeight), 4)
            $ratioStr = $ratio.ToString($inv)
            if ($role.SizeOnly -or -not $role.MpClass) {
                if ([Math]::Abs($ratio - 1.0) -gt 0.005 -or $role.ContainsKey('PerClass')) {
                    $allNames = @($role.ActorClass) + @($role.ExtraClasses)
                    foreach ($cn in $allNames) {
                        $scaleLines.Add(('        if (c == ''{0}'') {{ mo.Scale = (mo.Scale.X * {1}, mo.Scale.Y * {1}); return; }}' -f $cn, $ratioStr))
                    }
                }
            }
            else {
                $ovCls = 'SH_OV_' + $role.ActorClass
                $clsBody = @(
                    'class ' + $ovCls + ' : ' + $role.ActorClass,
                    '{',
                    '    override void PostBeginPlay()',
                    '    {',
                    '        Super.PostBeginPlay();',
                    ('        Scale = (Scale.X * {0}, Scale.Y * {0});' -f $ratioStr),
                    '    }',
                    '}'
                ) -join $nl
                $zsClasses.Add($clsBody)
                $mapLines.Add(('        if (c == ''{0}'' || c == ''{1}'') return ''{2}'';' -f $role.ActorClass, $role.MpClass, $ovCls))
            }
            continue
        }

        if (-not $spriteMap.ContainsKey($eff.Sprite)) { continue }
        $sp = $spriteMap[$eff.Sprite]
        $sampleBytes = Read-SHZipEntryBytes -ZipPath $sp.SourcePack -EntryName $sp.SampleEntry
        $pixH = Get-SHPngHeight $sampleBytes
        if ($pixH -le 0) { $pixH = 100 }
        $scaleVal = [Math]::Round(([double]$eff.Height / [double]$pixH), 4)
        $scaleStr = $scaleVal.ToString($inv)
        $ovCls = 'SH_OV_' + $role.ActorClass

        if ($role.Kind -eq 'prop') {
            $propSlot++
            $privPref = ('OV{0:D2}' -f $propSlot)
            $copyJobs.Add(@{ SourcePack = $sp.SourcePack; Entries = @($sp.Entries); OrigPrefix = $sp.Prefix; DestPrefix = $privPref })
            $frm = if ($sp.FrameLetters.Count -gt 0) { $sp.FrameLetters[0] } else { 'A' }
            $brightKw = if ($role.Bright) { ' Bright' } else { '' }
            $stLine = if ($role.ActorClass -in @('SpaceHulkAmmoCache','SpaceHulkMedicaePack','GreenArmor','BlueArmor')) {
                ('        {0} {1} -1{2};' -f $privPref, $frm, $brightKw) + $nl + '        Stop;'
            } else {
                ('        {0} {1} 6{2};' -f $privPref, $frm, $brightKw) + $nl + '        Loop;'
            }
            $clsBody = @(
                'class ' + $ovCls + ' : ' + $role.ActorClass,
                '{',
                '    Default',
                '    {',
                ('        Scale {0};' -f $scaleStr),
                '    }',
                '    States',
                '    {',
                '    Spawn:',
                $stLine,
                $(if ($role.Key -eq 'strongpoint_beacon') { '    Captured:' + $nl + ('        {0} {1} 6 Bright;' -f $privPref, $frm) + $nl + '        Loop;' } else { '' })
                '    }',
                '}'
            ) -join $nl
            $zsClasses.Add($clsBody)
        }
        else {
            $usePref = $sp.Prefix
            if (-not $activePackPrefs.Contains($usePref) -and -not $copiedPrefixes.Contains($usePref)) {
                [void]$copiedPrefixes.Add($usePref)
                $copyJobs.Add(@{ SourcePack = $sp.SourcePack; Entries = @($sp.Entries); OrigPrefix = $usePref; DestPrefix = $usePref })
            }
            $srcPath = Join-Path $srcZscriptDir $role.SourceFile
            $statesBody = Get-SHClassStatesBlock -SourcePath $srcPath -ClassName $role.ActorClass
            if (-not $statesBody) { continue }
            $rewritten = Convert-SHStatesForSprite -StatesBody $statesBody -NewPrefix $usePref -AvailableFrames $sp.FrameLetters
            $clsBody = @(
                'class ' + $ovCls + ' : ' + $role.ActorClass,
                '{',
                '    Default',
                '    {',
                ('        Scale {0};' -f $scaleStr),
                '    }',
                '    States',
                '    {',
                $rewritten,
                '    }',
                '}'
            ) -join $nl
            $zsClasses.Add($clsBody)
        }

        if ($role.MpClass) {
            $mapLines.Add(('        if (c == ''{0}'' || c == ''{1}'') return ''{2}'';' -f $role.ActorClass, $role.MpClass, $ovCls))
        }
        else {
            $mapLines.Add(('        if (c == ''{0}'') return ''{1}'';' -f $role.ActorClass, $ovCls))
        }
    }

    if ($zsClasses.Count -eq 0 -and $scaleLines.Count -eq 0 -and $swapLines.Count -eq 0) {
        return $null
    }

    $zsClasses.Add(@'
class SH_SwapTicker : Thinker
{
    Array<Actor> swMo;
    Array<int> swSpr;
    Array<double> swSc;
    Array<int> swAnim;
    Array<int> swDead;
    Array<int> swMode;

    void Add(Actor mo, int spr, double sc, int anim)
    {
        swMo.Push(mo); swSpr.Push(spr); swSc.Push(sc); swAnim.Push(anim); swDead.Push(0); swMode.Push(0);
    }

    bool InSeq(Actor mo, State st) { return st && mo.CurState && mo.InStateSequence(mo.CurState, st); }

    override void Tick()
    {
        for (int i = swMo.Size() - 1; i >= 0; i--)
        {
            Actor mo = swMo[i];
            if (!mo) { swMo.Delete(i); swSpr.Delete(i); swSc.Delete(i); swAnim.Delete(i); swDead.Delete(i); swMode.Delete(i); continue; }
            int fr = 0;
            if (swAnim[i])
            {
                if (mo.health <= 0)
                {
                    fr = min(11, 7 + swDead[i] / 5);
                    if (swDead[i] < 100) swDead[i]++;
                }
                else
                {
                    if ((level.maptime + i) % 3 == 0)
                    {
                        if (InSeq(mo, mo.FindState("Pain"))) swMode[i] = 2;
                        else if (InSeq(mo, mo.MissileState) || InSeq(mo, mo.MeleeState) || InSeq(mo, mo.FindState("MissileWalk"))) swMode[i] = 1;
                        else swMode[i] = 0;
                    }
                    if (swMode[i] == 2) fr = 6;
                    else if (swMode[i] == 1) fr = 4 + (level.maptime / 6) % 2;
                    else if (mo.vel.xy.Length() > 0.5) fr = (level.maptime / 5) % 4;
                }
            }
            mo.sprite = swSpr[i];
            mo.frame = fr;
            mo.Scale = (swSc[i], swSc[i]);
        }
    }
}
'@)
    $handlerLines = @(
        'class SH_AssetOverrideHandler : EventHandler',
        '{',
        '    static Name MapOverride(Name c)',
        '    {',
        ($mapLines -join $nl),
        '        return ''None'';',
        '    }',
        '',
        '    override void CheckReplacement(ReplaceEvent e)',
        '    {',
        '        if (!e.Replacee) return;',
        '        Name cur = e.Replacee.GetClassName();',
        '        if (e.Replacement) { cur = e.Replacement.GetClassName(); }',
        '        Name rep = MapOverride(cur);',
        '        if (rep != ''None'') e.Replacement = rep;',
        '    }',
        '',
        @'
    SH_SwapTicker ticker;
    void TrackSwap(Actor mo, int spr, double sc, int anim)
    {
        if (!ticker) ticker = SH_SwapTicker(level.CreateThinker("SH_SwapTicker", Thinker.STAT_DEFAULT + 10));
        if (ticker) ticker.Add(mo, spr, sc, anim);
    }
'@,
        '    override void WorldThingSpawned(WorldEvent e)',
        '    {',
        '        Actor mo = e.Thing;',
        '        if (!mo) return;',
        '        Name c = mo.GetClassName();',
        ($scaleLines -join $nl),
        ($swapLines -join $nl),
        '    }',
        '}'
    ) -join $nl

    $fullZs = '// Generated by Space Hulk Armory Asset Picker' + $nl + $nl + ($zsClasses -join ($nl + $nl)) + $nl + $nl + $handlerLines + $nl
    $zsTxt  = 'version "4.10"' + $nl + $nl + '#include "zscript/asset_overrides.zs"' + $nl
    $mapTxt = 'GameInfo' + $nl + '{' + $nl + '    AddEventHandlers = "SH_AssetOverrideHandler"' + $nl + '}' + $nl

    $destDir = Join-Path $GameDir 'state'
    if (-not (Test-Path -LiteralPath $destDir)) { New-Item -ItemType Directory -Force -Path $destDir | Out-Null }
    $dest = Join-Path $destDir 'sh_asset_overrides.pk3'

    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Force }

    $utf8 = New-Object System.Text.UTF8Encoding $false
    $outZip = [System.IO.Compression.ZipFile]::Open($dest, 'Create')
    try {
        foreach ($pair in @(@('zscript.txt', $zsTxt), @('mapinfo.txt', $mapTxt), @('zscript/asset_overrides.zs', $fullZs))) {
            $e = $outZip.CreateEntry($pair[0])
            $w = New-Object System.IO.StreamWriter($e.Open(), $utf8)
            $w.Write($pair[1])
            $w.Dispose()
        }

        $byArchive = @{}
        foreach ($job in $copyJobs) {
            if (-not $byArchive.ContainsKey($job.SourcePack)) { $byArchive[$job.SourcePack] = New-Object System.Collections.Generic.List[hashtable] }
            $byArchive[$job.SourcePack].Add($job)
        }
        $addedEntries = New-Object System.Collections.Generic.HashSet[string]
        foreach ($archPath in $byArchive.Keys) {
            $inZip = [System.IO.Compression.ZipFile]::OpenRead($archPath)
            try {
                foreach ($job in $byArchive[$archPath]) {
                    foreach ($entryPath in $job.Entries) {
                        $srcEnt = $inZip.GetEntry($entryPath)
                        if (-not $srcEnt) { continue }
                        $leaf = [System.IO.Path]::GetFileName($entryPath)
                        $newLeaf = $job.DestPrefix + $leaf.Substring(4)
                        $destEntryName = 'sprites/' + $newLeaf.ToUpperInvariant()
                        if ($addedEntries.Contains($destEntryName)) { continue }
                        [void]$addedEntries.Add($destEntryName)
                        $dstEnt = $outZip.CreateEntry($destEntryName, [System.IO.Compression.CompressionLevel]::Fastest)
                        $inSt = $srcEnt.Open()
                        $outSt = $dstEnt.Open()
                        try { $inSt.CopyTo($outSt) }
                        finally { $outSt.Dispose(); $inSt.Dispose() }
                    }
                }
            }
            finally { $inZip.Dispose() }
        }
    }
    finally {
        $outZip.Dispose()
    }
    return $dest
}
