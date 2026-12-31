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
        @{ Key = 'term_bolter'; Label = 'Terminator (Bolter)'; Category = 'Squad & Allies'; ActorClass = 'Terminator1'; ExtraClasses = @('SpaceHulkSafeTerminator1'); MpClass = ''; SourceFile = ''; Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true; PerClass = $true; Loyalist = $true; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'TMAAA1'; ClassicSrc = 'tc'; DefaultHeight = 62; MinH = 36; MaxH = 96; Bright = $false; Note = 'Stormbolter & Powerfist (overrides All Terminators)' },
        @{ Key = 'term_flamer'; Label = 'Terminator (Flamer)'; Category = 'Squad & Allies'; ActorClass = 'Terminator2'; ExtraClasses = @('SpaceHulkSafeTerminator2'); MpClass = ''; SourceFile = ''; Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true; PerClass = $true; Loyalist = $true; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'TMBAA1'; ClassicSrc = 'tc'; DefaultHeight = 62; MinH = 36; MaxH = 96; Bright = $false; Note = 'Heavy Flamer & Powerfist (overrides All Terminators)' },
        @{ Key = 'term_cannon'; Label = 'Terminator (Cannon)'; Category = 'Squad & Allies'; ActorClass = 'Terminator3'; ExtraClasses = @('SpaceHulkSafeTerminator3'); MpClass = ''; SourceFile = ''; Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true; PerClass = $true; Loyalist = $true; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'TMCAA1'; ClassicSrc = 'tc'; DefaultHeight = 62; MinH = 36; MaxH = 96; Bright = $false; Note = 'Assault Cannon & Powerfist (overrides All Terminators)' },
        @{ Key = 'term_hammer'; Label = 'Terminator (Hammer)'; Category = 'Squad & Allies'; ActorClass = 'Terminator6'; ExtraClasses = @('SpaceHulkSafeTerminator6'); MpClass = ''; SourceFile = ''; Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true; PerClass = $true; Loyalist = $true; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'TMFAA1'; ClassicSrc = 'tc'; DefaultHeight = 62; MinH = 36; MaxH = 96; Bright = $false; Note = 'Thunder Hammer & Stormshield (overrides All Terminators)' },
        @{ Key = 'term_claws';  Label = 'Terminator (Claws)';  Category = 'Squad & Allies'; ActorClass = 'Terminator7'; ExtraClasses = @('SpaceHulkSafeTerminator7'); MpClass = ''; SourceFile = ''; Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true; PerClass = $true; Loyalist = $true; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'TMGAA1'; ClassicSrc = 'tc'; DefaultHeight = 62; MinH = 36; MaxH = 96; Bright = $false; Note = 'Lightning Claws (overrides All Terminators)' },
        @{ Key = 'term_sgt';    Label = 'Terminator (Sergeant)'; Category = 'Squad & Allies'; ActorClass = 'TerminatorSergeant4'; ExtraClasses = @('SpaceHulkSafeSergeant4'); MpClass = ''; SourceFile = ''; Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true; PerClass = $true; Loyalist = $true; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'TSDAA1'; ClassicSrc = 'tc'; DefaultHeight = 62; MinH = 36; MaxH = 96; Bright = $false; Note = 'Stormbolter & Forcesword (overrides All Terminators)' },
        @{ Key = 'terminator';         Label = 'All Terminators';         Category = 'Squad & Allies';  ActorClass = 'Terminator1';              ExtraClasses = @('Terminator2','Terminator3','Terminator6','Terminator7','TerminatorSergeant4','SpaceHulkSafeTerminator1','SpaceHulkSafeTerminator2','SpaceHulkSafeTerminator3','SpaceHulkSafeTerminator6','SpaceHulkSafeTerminator7','SpaceHulkSafeSergeant4'); MpClass = '';                        SourceFile = '';                  Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true;  Loyalist = $true;  Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'TMAAA1'; ClassicSrc = 'tc';   DefaultHeight = 62; MinH = 36; MaxH = 96; Bright = $false; Note = 'TC Terminator (sprite swap keeps original behavior)' }
        @{ Key = 'tactical';           Label = 'Tactical Astartes';  Category = 'Squad & Allies';  ActorClass = 'SH_AstartesTactical';      ExtraClasses = @(); MpClass = 'SH_MP_AstartesTactical';   SourceFile = 'astartes.zs';       Kind = 'unit'; SizeOnly = $false; Loyalist = $true;  Apothecary = $false; DefaultSprite = 'MARS';    ClassicSprite = 'PLAYA1'; ClassicSrc = 'iwad'; DefaultHeight = 56; MinH = 32; MaxH = 96; Bright = $false; Note = 'Friendly Tactical Marine (chapter-tinted)' }
        @{ Key = 'assault';            Label = 'Assault Astartes';   Category = 'Squad & Allies';  ActorClass = 'SH_AstartesAssault';       ExtraClasses = @(); MpClass = 'SH_MP_AstartesAssault';    SourceFile = 'astartes.zs';       Kind = 'unit'; SizeOnly = $false; Loyalist = $true;  Apothecary = $false; DefaultSprite = 'ASLT';    ClassicSprite = 'PLAYA1'; ClassicSrc = 'iwad'; DefaultHeight = 58; MinH = 32; MaxH = 96; Bright = $false; Note = 'Friendly Melee Assault Marine (chapter-tinted)' }
        @{ Key = 'devastator';         Label = 'Devastator';         Category = 'Squad & Allies';  ActorClass = 'SH_AstartesDevastator';    ExtraClasses = @(); MpClass = 'SH_MP_AstartesDevastator'; SourceFile = 'astartes.zs';       Kind = 'unit'; SizeOnly = $false; Loyalist = $true;  Apothecary = $false; DefaultSprite = 'MARA';    ClassicSprite = 'PLAYA1'; ClassicSrc = 'iwad'; DefaultHeight = 56; MinH = 32; MaxH = 96; Bright = $false; Note = 'Friendly Heavy Weapons Marine (chapter-tinted)' }
        @{ Key = 'apothecary';         Label = 'Apothecary';         Category = 'Squad & Allies';  ActorClass = 'SH_AstartesApothecary';    ExtraClasses = @(); MpClass = 'SH_MP_AstartesApothecary'; SourceFile = 'astartes.zs';       Kind = 'unit'; SizeOnly = $false; Loyalist = $true;  Apothecary = $true;  DefaultSprite = 'MEDI';    ClassicSprite = 'PLAYA1'; ClassicSrc = 'iwad'; DefaultHeight = 56; MinH = 32; MaxH = 96; Bright = $false; Note = 'Friendly Squad Medic (off-white chapter tint)' }
        @{ Key = 'guard';              Label = 'Imperial Guard';     Category = 'Squad & Allies';  ActorClass = 'SH_ImperialGuard';         ExtraClasses = @(); MpClass = 'SH_MP_ImperialGuard';      SourceFile = 'guard_allies.zs';   Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'FLAK';    ClassicSprite = 'POSSA1'; ClassicSrc = 'iwad'; DefaultHeight = 52; MinH = 28; MaxH = 88; Bright = $false; Note = 'Allied Imperial Guard trooper' }

        @{ Key = 'genestealer';        Label = 'Genestealer';        Category = 'Enemies';         ActorClass = 'Genestealer1';             ExtraClasses = @('Genestealer2'); MpClass = '';          SourceFile = '';                  Kind = 'unit'; SizeOnly = $false; RuntimeSwap = $true;  Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'GSAAA1'; ClassicSrc = 'tc';   DefaultHeight = 56; MinH = 32; MaxH = 96; Bright = $false; Note = 'TC Genestealer (sprite swap keeps original behavior)' }
        @{ Key = 'neophyte';           Label = 'Cult Neophyte';      Category = 'Enemies';         ActorClass = 'SH_CultNeophyte';          ExtraClasses = @(); MpClass = 'SH_MP_CultNeophyte';       SourceFile = 'cultists.zs';       Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'BCTL';    ClassicSprite = 'POSSA1'; ClassicSrc = 'iwad'; DefaultHeight = 54; MinH = 28; MaxH = 96; Bright = $false; Note = 'Genestealer Cult light gunman' }
        @{ Key = 'acolyte';            Label = 'Cult Acolyte';       Category = 'Enemies';         ActorClass = 'SH_CultAcolyte';           ExtraClasses = @(); MpClass = 'SH_MP_CultAcolyte';        SourceFile = 'cultists.zs';       Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'HIVE';    ClassicSprite = 'SPOSA1'; ClassicSrc = 'iwad'; DefaultHeight = 56; MinH = 28; MaxH = 96; Bright = $false; Note = 'Genestealer Cult hybrid melee/assault' }
        @{ Key = 'magus';              Label = 'Cult Magus';         Category = 'Enemies';         ActorClass = 'SH_CultMagus';             ExtraClasses = @(); MpClass = 'SH_MP_CultMagus';          SourceFile = 'cultists.zs';       Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'HIVG';    ClassicSprite = 'CPOSA1'; ClassicSrc = 'iwad'; DefaultHeight = 62; MinH = 32; MaxH = 104; Bright = $false; Note = 'Genestealer Cult psyker' }
        @{ Key = 'chaoscultist';       Label = 'Chaos Cultist';      Category = 'Enemies';         ActorClass = 'SH_ChaosCultist';          ExtraClasses = @(); MpClass = 'SH_MP_ChaosCultist';       SourceFile = 'factions_extra.zs'; Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLTZ';    ClassicSprite = 'POSSA1'; ClassicSrc = 'iwad'; DefaultHeight = 54; MinH = 28; MaxH = 96; Bright = $false; Note = 'Chaos Warband heretic cultist' }
        @{ Key = 'traitor';            Label = 'Traitor Marine';     Category = 'Enemies';         ActorClass = 'SH_TraitorMarine';         ExtraClasses = @(); MpClass = 'SH_MP_TraitorMarine';      SourceFile = 'factions_extra.zs'; Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'RNGM';    ClassicSprite = 'PLAYA1'; ClassicSrc = 'iwad'; DefaultHeight = 58; MinH = 32; MaxH = 100; Bright = $false; Note = 'Chaos Space Marine' }
        @{ Key = 'orkboy';             Label = 'Ork Boy';            Category = 'Enemies';         ActorClass = 'SH_OrkBoy';                ExtraClasses = @(); MpClass = 'SH_MP_OrkBoy';             SourceFile = 'factions_extra.zs'; Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'ORCS';    ClassicSprite = 'SPOSA1'; ClassicSrc = 'iwad'; DefaultHeight = 56; MinH = 28; MaxH = 96; Bright = $false; Note = 'Ork Waaagh infantry' }
        @{ Key = 'orknob';             Label = 'Ork Nob';            Category = 'Enemies';         ActorClass = 'SH_OrkNob';                ExtraClasses = @(); MpClass = 'SH_MP_OrkNob';             SourceFile = 'factions_extra.zs'; Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'ORCC';    ClassicSprite = 'CPOSA1'; ClassicSrc = 'iwad'; DefaultHeight = 66; MinH = 36; MaxH = 112; Bright = $false; Note = 'Ork Waaagh elite brute' }

        @{ Key = 'chaoslord';          Label = 'Chaos Lord';         Category = 'Bosses';          ActorClass = 'SH_ChaosLord';             ExtraClasses = @(); MpClass = 'SH_MP_ChaosLord';          SourceFile = 'factions_extra.zs'; Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'RNGL';    ClassicSprite = 'BOSSA1'; ClassicSrc = 'iwad'; DefaultHeight = 76; MinH = 48; MaxH = 128; Bright = $false; Note = 'Chaos Warband apex boss' }
        @{ Key = 'warboss';            Label = 'Ork Warboss';        Category = 'Bosses';          ActorClass = 'SH_OrkWarboss';            ExtraClasses = @(); MpClass = 'SH_MP_OrkWarboss';         SourceFile = 'factions_extra.zs'; Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'ORBW';    ClassicSprite = 'BOSSA1'; ClassicSrc = 'iwad'; DefaultHeight = 84; MinH = 52; MaxH = 136; Bright = $false; Note = 'Ork Waaagh apex boss' }
        @{ Key = 'broodlord';          Label = 'Broodlord';          Category = 'Bosses';          ActorClass = 'SH_Broodlord';             ExtraClasses = @(); MpClass = 'SH_MP_Broodlord';          SourceFile = 'bosses.zs';         Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'BRUD';    ClassicSprite = 'BOSSA1'; ClassicSrc = 'iwad'; DefaultHeight = 84; MinH = 52; MaxH = 136; Bright = $false; Note = 'Pure Brood apex boss' }
        @{ Key = 'patriarch';          Label = 'Cult Patriarch';     Category = 'Bosses';          ActorClass = 'SH_CultPatriarch';         ExtraClasses = @(); MpClass = 'SH_MP_CultPatriarch';      SourceFile = 'bosses.zs';         Kind = 'unit'; SizeOnly = $false; Loyalist = $false; Apothecary = $false; DefaultSprite = 'HIVT';    ClassicSprite = 'BOS2A1'; ClassicSrc = 'iwad'; DefaultHeight = 84; MinH = 52; MaxH = 136; Bright = $false; Note = 'Genestealer Cult apex boss' }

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

        @{ Key = 'wpn_stormbolter';    Label = 'Stormbolter';         Category = 'Weapons';         ActorClass = 'Stormbolter';              ExtraClasses = @(); MpClass = ''; SourceFile = ''; Kind = 'weapon'; SizeOnly = $false; RuntimeSwap = $true; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'BOLAA0'; ClassicSrc = 'tc'; DefaultHeight = 20; MinH = 10; MaxH = 64; Bright = $false; Note = 'Standard Terminator ranged weapon' }
        @{ Key = 'wpn_assaultcannon';  Label = 'Assault Cannon';      Category = 'Weapons';         ActorClass = 'AssaultCannon';            ExtraClasses = @(); MpClass = ''; SourceFile = ''; Kind = 'weapon'; SizeOnly = $false; RuntimeSwap = $true; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'ASCAA0'; ClassicSrc = 'tc'; DefaultHeight = 22; MinH = 10; MaxH = 64; Bright = $false; Note = 'Heavy rotary cannon (Heavy Assault loadout)' }
        @{ Key = 'wpn_heavyflamer';    Label = 'Heavy Flamer';        Category = 'Weapons';         ActorClass = 'HeavyFlamer';              ExtraClasses = @(); MpClass = ''; SourceFile = ''; Kind = 'weapon'; SizeOnly = $false; RuntimeSwap = $true; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'HFLAA0'; ClassicSrc = 'tc'; DefaultHeight = 22; MinH = 10; MaxH = 64; Bright = $false; Note = 'Purge loadout incendiary weapon' }
        @{ Key = 'wpn_powerfist';      Label = 'Powerfist';           Category = 'Weapons';         ActorClass = 'SpaceHulkPanicPowerfist';  ExtraClasses = @(); MpClass = ''; SourceFile = ''; Kind = 'weapon'; SizeOnly = $false; RuntimeSwap = $true; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'PFIAA0'; ClassicSrc = 'tc'; DefaultHeight = 20; MinH = 10; MaxH = 64; Bright = $false; Note = 'Off-hand Powerfist cleave visual' }
        @{ Key = 'wpn_forcesword';     Label = 'Force Sword';         Category = 'Weapons';         ActorClass = 'SH_ForceSword';            ExtraClasses = @('SpaceHulkPanicForcesword'); MpClass = ''; SourceFile = ''; Kind = 'weapon'; SizeOnly = $false; RuntimeSwap = $true; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'FSWAA0'; ClassicSrc = 'tc'; DefaultHeight = 20; MinH = 10; MaxH = 64; Bright = $false; Note = 'Librarian Force Sword (AltFire: Smite)' }
        @{ Key = 'wpn_chainfist';      Label = 'Chainfist';           Category = 'Weapons';         ActorClass = 'SpaceHulkPanicChainfist';  ExtraClasses = @(); MpClass = ''; SourceFile = ''; Kind = 'weapon'; SizeOnly = $false; RuntimeSwap = $true; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'CHFAA0'; ClassicSrc = 'tc'; DefaultHeight = 20; MinH = 10; MaxH = 64; Bright = $false; Note = 'Off-hand Chainfist cleave visual' }
        @{ Key = 'wpn_stormshield';    Label = 'Stormshield';         Category = 'Weapons';         ActorClass = 'SH_BreacherShield';        ExtraClasses = @('Stormshield'); MpClass = ''; SourceFile = ''; Kind = 'weapon'; SizeOnly = $false; RuntimeSwap = $true; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'SSHAA0'; ClassicSrc = 'tc'; DefaultHeight = 22; MinH = 10; MaxH = 64; Bright = $false; Note = 'Breacher / Terminator Stormshield (35% block)' }
        @{ Key = 'wpn_thunderhammer';  Label = 'Thunder Hammer';      Category = 'Weapons';         ActorClass = 'ThunderHammer';            ExtraClasses = @(); MpClass = ''; SourceFile = ''; Kind = 'weapon'; SizeOnly = $false; RuntimeSwap = $true; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'THUA[0'; ClassicSrc = 'tc'; DefaultHeight = 22; MinH = 10; MaxH = 64; Bright = $false; Note = 'Terminator Thunder Hammer melee weapon' }
        @{ Key = 'wpn_lightningclaws'; Label = 'Lightning Claws';     Category = 'Weapons';         ActorClass = 'LightningClaws';           ExtraClasses = @(); MpClass = ''; SourceFile = ''; Kind = 'weapon'; SizeOnly = $false; RuntimeSwap = $true; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'LCWA[0'; ClassicSrc = 'tc'; DefaultHeight = 20; MinH = 10; MaxH = 64; Bright = $false; Note = 'Twin Lightning Claws melee weapon' }
        @{ Key = 'wpn_narthecium';     Label = 'Narthecium Drill';    Category = 'Weapons';         ActorClass = 'SH_Narthecium';            ExtraClasses = @('Narthecium'); MpClass = ''; SourceFile = ''; Kind = 'weapon'; SizeOnly = $false; RuntimeSwap = $true; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'NLDAA0'; ClassicSrc = 'tc'; DefaultHeight = 20; MinH = 10; MaxH = 64; Bright = $false; Note = 'Apothecary Narthecium drill (AltFire: Squad Heal)' }
        @{ Key = 'wpn_auspex';         Label = 'Auspex Scanner';      Category = 'Weapons';         ActorClass = 'Auspex';                   ExtraClasses = @(); MpClass = ''; SourceFile = ''; Kind = 'weapon'; SizeOnly = $false; RuntimeSwap = $true; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'SCOAA0'; ClassicSrc = 'tc'; DefaultHeight = 18; MinH = 10; MaxH = 64; Bright = $false; Note = 'Wrist Auspex motion scanner' }
        @{ Key = 'wpn_plasmagun';      Label = 'Plasma Gun';          Category = 'Weapons';         ActorClass = 'SH_PlasmaGun';             ExtraClasses = @('PlasmaGun'); MpClass = ''; SourceFile = ''; Kind = 'weapon'; SizeOnly = $false; RuntimeSwap = $true; Loyalist = $false; Apothecary = $false; DefaultSprite = 'PL2G';    ClassicSprite = 'ARCBA0'; ClassicSrc = 'tc'; DefaultHeight = 20; MinH = 10; MaxH = 64; Bright = $false; Note = 'Playable Plasma Gun (AltFire: Overcharge)' }
        @{ Key = 'wpn_meltagun';       Label = 'Melta Gun';           Category = 'Weapons';         ActorClass = 'SH_MeltaGun';              ExtraClasses = @('MeltaGun'); MpClass = ''; SourceFile = ''; Kind = 'weapon'; SizeOnly = $false; RuntimeSwap = $true; Loyalist = $false; Apothecary = $false; DefaultSprite = 'CLASSIC'; ClassicSprite = 'SHMGA0'; ClassicSrc = 'tc'; DefaultHeight = 20; MinH = 10; MaxH = 64; Bright = $false; Note = 'Playable Melta Gun (high close-range anti-armor)' }
    )
}

function Get-SHSpriteFriendlyNames {
    return @{
        # --- Character / Unit Sprites: [Faction] Role ---
        MARS = '[Imperium] Tactical Marine (Bolter)'
        MARF = '[Imperium] Tactical Marine (Flamer)'
        MARA = '[Imperium] Tactical Marine (Cannon)'
        BRCS = '[Imperium] Heavy Breacher (Bolter)'
        BRCF = '[Imperium] Heavy Breacher (Flamer)'
        BRCA = '[Imperium] Heavy Breacher (Cannon)'
        CAPN = '[Imperium] Squad Captain'
        ASLT = '[Imperium] Assault Breacher'
        PLAS = '[Imperium] Plasma Gunner'
        PLSG = '[Imperium] Plasma Gunner (Legacy)'
        MEDI = '[Imperium] Apothecary'
        MEDC = '[Imperium] Apothecary (Legacy)'
        FLAK = '[Imperium] Guard Trooper'
        PDFM = '[Imperium] PDF Militia'

        SWAM = '[Tyranid] Swarm Bio-Hunter'
        STLK = '[Tyranid] Ambush Stalker'
        HIVG = '[Tyranid] Bio-Spitter'
        HIVM = '[Tyranid] Ripper Guard'
        HIVE = '[Tyranid] Bio-Trooper'
        BRUD = '[Tyranid] Brood Alpha (Boss)'
        HIVT = '[Tyranid] Hive Tyrant (Boss)'

        BCTL = '[Cult] Hive Cultist'
        CULT = '[Cult] Cultist Zealot'

        CLTZ = '[Chaos] Cultist Zealot'
        RNGR = '[Chaos] Renegade Rifleman'
        RNGH = '[Chaos] Renegade Heavy'
        RNGM = '[Chaos] Renegade Marine'
        RNGL = '[Chaos] Dread-Champion (Boss)'

        GRTC = '[Ork] Gretchin'
        GRTG = '[Ork] Gretchin Blaster'
        ORCS = '[Ork] Shoota Boy'
        ORCC = '[Ork] Choppa Boy'
        ORCB = '[Ork] Ork Brute'
        ORBW = '[Ork] Warboss (Boss)'

        # --- Pickups & Props: [Type] Name ---
        AMMO = '[Pickup] Ammo Crate'
        CELL = '[Pickup] Energy Cell'
        MEDK = '[Pickup] Medikit'
        ARMR = '[Pickup] Armor Vest'
        ARMS = '[Pickup] Heavy Armor'
        DRUM = '[Pickup] Supply Drum'
        FUEL = '[Pickup] Fuel Can'
        KEYC = '[Pickup] Keycard / Data-Slate'
        BARL = '[Prop] Hazard Barrel'
        BEAC = '[Prop] Signal Beacon'
        BULK = '[Prop] Bulkhead Console'
        CRPM = '[Prop] Fallen Marine'
        EGGS = '[Prop] Xeno Egg Cluster'
        GORP = '[Prop] Gore Pile'
        TERM = '[Prop] Cogitator Terminal'
        VENT = '[Prop] Deck Vent Grate'

        # --- Weapon Sprites: [Source] Name ---
        BOLA = '[OG] Stormbolter'
        ASCA = '[OG] Assault Cannon'
        HFLA = '[OG] Heavy Flamer'
        PFIA = '[OG] Powerfist'
        FSWA = '[OG] Force Sword'
        CHFA = '[OG] Chainfist'
        THUA = '[OG] Thunder Hammer'
        LCWA = '[OG] Lightning Claws'
        SSHA = '[OG] Stormshield'

        SB2G = '[FPS] Stormbolter'
        AC2G = '[FPS] Assault Cannon'
        FL2G = '[FPS] Heavy Flamer'
        PL2G = '[FPS] Plasma Gun'
        TH2G = '[FPS] Thunder Hammer'
        LC2G = '[FPS] Lightning Claws'
        NR2G = '[FPS] Narthecium Drill'
        AU2G = '[FPS] Auspex Scanner'
        PF2L = '[FPS] Powerfist (L)'
        FS2L = '[FPS] Force Sword (L)'
        CF2L = '[FPS] Chainfist (L)'
        SS2L = '[FPS] Stormshield (L)'

        SLGG = '[DB] Stormbolter (Idle)'
        SLGF = '[DB] Stormbolter (Fire)'
        SLGR = '[DB] Stormbolter (Reload)'
        RSLG = '[DB] Stormbolter (R)'
        ACNG = '[DB] Assault Cannon (Idle)'
        ACNF = '[DB] Assault Cannon (Fire)'
        ACNR = '[DB] Assault Cannon (Reload)'
        RACN = '[DB] Assault Cannon (R)'
        FLMG = '[DB] Heavy Flamer (Idle)'
        FLMF = '[DB] Heavy Flamer (Fire)'
        FLMR = '[DB] Heavy Flamer (Reload)'
        RFLM = '[DB] Heavy Flamer (R)'
        RPLS = '[DB] Plasma Gun (R)'
        LSHD = '[DB] Stormshield (L)'
        LCHN = '[DB] Chainfist (L)'
        LSWD = '[DB] Force Sword (L)'
        LFST = '[DB] Powerfist (L)'
        PWRF = '[DB] Powerfist (Swing)'
        LAUS = '[DB] Auspex Scanner (L)'
        AUSP = '[DB] Auspex Scanner (Screen)'
        LMED = '[DB] Narthecium Drill (L)'

        # --- FX (filtered from picker via $skip) ---
        FLMJ = '[FX] Heavy Flamer Jet'
        PLBS = '[FX] Plasma Blast'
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
    $skip = @('ACID','BIOP','BLDG','BLDP','BLDR','EXPL','FLMJ','MUZF','PLBS','PUFF','SPKC','TRCR')
    $weaponPrefs = @('AC2G','ACNF','ACNG','ACNR','AU2G','AUSP','CF2L','FL2G','FLMF','FLMG','FLMJ','FLMR','FS2L','LAUS','LC2G','LCHN','LFST','LMED','LSHD','LSWD','NR2G','PF2L','PL2G','PLBS','PWRF','RACN','RFLM','RPLS','RSLG','SB2G','SLGF','SLGG','SLGR','SS2L','TH2G','BOLA','ASCA','HFLA','PFIA','FSWA','CHFA','THUA','LCWA','SSHA')

    $sources = New-Object System.Collections.Generic.List[string]
    if ($ActivePackPath -and (Test-Path -LiteralPath $ActivePackPath)) { $sources.Add($ActivePackPath) }
    $packDir = Get-SHPackDir -GameDir $GameDir -Kind 'sprite'
    if ($packDir -and (Test-Path -LiteralPath $packDir)) {
        Get-ChildItem -LiteralPath $packDir -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Extension -match '^(?i)\.(pk3|zip)$' -and $_.Name -notmatch '^(?i)sh_asset_overrides\.pk3$' } |
            Sort-Object Name |
            ForEach-Object {
                if (-not ($sources -contains $_.FullName)) { $sources.Add($_.FullName) }
            }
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
                $fnNorm = $fn -replace '\\', '/'
                if ($fnNorm -notmatch '(?i)^sprites/(?:.*/)?([A-Z0-9]{4})([A-Z])([0-8])([A-Z][0-8])?\.png$') { continue }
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
                $kind = if ($weaponPrefs -contains $pref) { 'weapon' } elseif ($info.Count -ge 8) { 'unit' } else { 'prop' }
                $desc = if ($names.ContainsKey($pref)) { $names[$pref] } else { 'Pack Sprite' }
                $found[$pref] = @{
                    Prefix       = $pref
                    Description  = $desc
                    Label        = ('{0} ({1}f)' -f $desc, $info.Count)
                    Kind         = $kind
                    FrameCount   = $info.Count
                    FrameLetters = @($info.Frames | Sort-Object)
                    SourcePack   = $src
                    SampleEntry  = $info.Sample
                    Entries      = @($info.Entries)
                }
            }
        }
        catch { Write-LauncherLog -GameDir $GameDir -Level 'WARN' -Message ('Failed scanning sprite pack ' + $src + ': ' + $_.Exception.Message) }
        finally { if ($zip) { $zip.Dispose() } }
    }

    # Also expose original Space Hulk TC animated weapon sprites so new weapons
    # (Plasma Gun, Melta Gun, etc.) can reuse OG Stormbolter / Assault Cannon / Heavy Flamer etc.
    $tcPk3 = Join-Path $GameDir 'spacehulktest.pk3'
    $ogWeaponPrefs = @('BOLA','ASCA','HFLA','PFIA','FSWA','CHFA','THUA','LCWA','SSHA')
    if (Test-Path -LiteralPath $tcPk3) {
        $tcZip = $null
        try {
            $tcZip = [System.IO.Compression.ZipFile]::OpenRead($tcPk3)
            $byOg = @{}
            foreach ($ent in $tcZip.Entries) {
                $fnNorm = $ent.FullName -replace '\\', '/'
                if ($fnNorm -notmatch '(?i)^sprites/weapons/(?:.*/)?([A-Z0-9]{4})([A-G])0\.png$') { continue }
                $pref = $matches[1].ToUpperInvariant()
                if ($ogWeaponPrefs -notcontains $pref) { continue }
                $frm = $matches[2].ToUpperInvariant()
                if (-not $byOg.ContainsKey($pref)) {
                    $byOg[$pref] = @{ Frames = (New-Object System.Collections.Generic.HashSet[string]); Count = 0; Sample = ''; Entries = (New-Object System.Collections.Generic.List[string]) }
                }
                [void]$byOg[$pref].Frames.Add($frm)
                $byOg[$pref].Count++
                $byOg[$pref].Entries.Add($ent.FullName)
                if (-not $byOg[$pref].Sample -or $ent.FullName -match '(?i)A0\.png$') {
                    $byOg[$pref].Sample = $ent.FullName
                }
            }
            foreach ($pref in ($byOg.Keys | Sort-Object)) {
                $info = $byOg[$pref]
                $desc = if ($names.ContainsKey($pref)) { $names[$pref] } else { 'OG Weapon Sprite' }
                $found[$pref] = @{
                    Prefix       = $pref
                    Description  = $desc
                    Label        = ('{0} ({1}f)' -f $desc, $info.Count)
                    Kind         = 'weapon'
                    IsOgWeapon   = $true
                    FrameCount   = $info.Count
                    FrameLetters = @($info.Frames | Sort-Object)
                    SourcePack   = $tcPk3
                    SampleEntry  = $info.Sample
                    Entries      = @($info.Entries)
                }
            }
        }
        catch { Write-LauncherLog -GameDir $GameDir -Level 'WARN' -Message ('Failed scanning OG weapons in spacehulktest.pk3: ' + $_.Exception.Message) }
        finally { if ($tcZip) { $tcZip.Dispose() } }
    }

    $result = New-Object System.Collections.Generic.List[hashtable]
    $result.Add(@{
        Prefix       = 'CLASSIC'
        Description  = 'Classic / Base Game Default'
        Label        = 'Default / Built-in (Classic)'
        Kind         = 'classic'
        FrameCount   = 0
        FrameLetters = @()
        SourcePack   = ''
        SampleEntry  = ''
        Entries      = @()
    })
    foreach ($sp in ($found.Values | Sort-Object { $_.Description }, { $_.Prefix })) {
        $result.Add($sp)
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

function Get-SHPngWidth {
    param([byte[]]$Bytes)
    if ($null -eq $Bytes -or $Bytes.Length -lt 24) { return 0 }
    if ($Bytes[0] -eq 0x89 -and $Bytes[1] -eq 0x50 -and $Bytes[2] -eq 0x4E -and $Bytes[3] -eq 0x47) {
        return ([int]$Bytes[16] -shl 24) -bor ([int]$Bytes[17] -shl 16) -bor ([int]$Bytes[18] -shl 8) -bor [int]$Bytes[19]
    }
    return 0
}

function Remove-SHPngGrabChunk {
    param([byte[]]$Bytes)
    if ($null -eq $Bytes -or $Bytes.Length -lt 33) { return $Bytes }
    if (-not ($Bytes[0] -eq 0x89 -and $Bytes[1] -eq 0x50 -and $Bytes[2] -eq 0x4E -and $Bytes[3] -eq 0x47)) { return $Bytes }
    $ms = New-Object System.IO.MemoryStream
    $ms.Write($Bytes, 0, 8)
    $idx = 8
    while ($idx + 12 -le $Bytes.Length) {
        $clen = ([int]$Bytes[$idx] -shl 24) -bor ([int]$Bytes[$idx + 1] -shl 16) -bor ([int]$Bytes[$idx + 2] -shl 8) -bor [int]$Bytes[$idx + 3]
        $total = 12 + $clen
        if ($idx + $total -gt $Bytes.Length) { break }
        $ctype = [System.Text.Encoding]::ASCII.GetString($Bytes, $idx + 4, 4)
        if ($ctype -ne 'grAb') {
            $ms.Write($Bytes, $idx, $total)
        }
        $idx += $total
        if ($ctype -eq 'IEND') { break }
    }
    $out = $ms.ToArray()
    $ms.Dispose()
    return $out
}

function Get-SHPngGrabOffset {
    param([byte[]]$Bytes)
    $res = @{ X = 0; Y = 0; HasGrab = $false }
    if ($null -eq $Bytes -or $Bytes.Length -lt 33) { return $res }
    if (-not ($Bytes[0] -eq 0x89 -and $Bytes[1] -eq 0x50 -and $Bytes[2] -eq 0x4E -and $Bytes[3] -eq 0x47)) { return $res }
    $idx = 8
    while ($idx + 12 -le $Bytes.Length) {
        $clen = ([int]$Bytes[$idx] -shl 24) -bor ([int]$Bytes[$idx + 1] -shl 16) -bor ([int]$Bytes[$idx + 2] -shl 8) -bor ([int]$Bytes[$idx + 3])
        $total = 12 + $clen
        if ($idx + $total -gt $Bytes.Length) { break }
        $ctype = [System.Text.Encoding]::ASCII.GetString($Bytes, $idx + 4, 4)
        if ($ctype -eq 'grAb' -and $clen -eq 8) {
            $res.X = ([int]$Bytes[$idx + 8] -shl 24) -bor ([int]$Bytes[$idx + 9] -shl 16) -bor ([int]$Bytes[$idx + 10] -shl 8) -bor ([int]$Bytes[$idx + 11])
            $res.Y = ([int]$Bytes[$idx + 12] -shl 24) -bor ([int]$Bytes[$idx + 13] -shl 16) -bor ([int]$Bytes[$idx + 14] -shl 8) -bor ([int]$Bytes[$idx + 15])
            $res.HasGrab = $true
            break
        }
        $idx += $total
        if ($ctype -eq 'IEND') { break }
    }
    return $res
}

function Get-SHPngAlphaBottomY {
    param([byte[]]$Bytes)
    if ($null -eq $Bytes -or $Bytes.Length -lt 33) { return -1 }
    try {
        Add-Type -AssemblyName System.Drawing
        $ms = New-Object System.IO.MemoryStream (,$Bytes)
        $bmp = New-Object System.Drawing.Bitmap($ms)
        try {
            $w = $bmp.Width
            $h = $bmp.Height
            for ($y = $h - 1; $y -ge 0; $y--) {
                for ($x = 0; $x -lt $w; $x += 2) {
                    if ($bmp.GetPixel($x, $y).A -gt 10) { return $y }
                }
            }
            return ($h - 1)
        }
        finally {
            $bmp.Dispose()
            $ms.Dispose()
        }
    }
    catch {
        return -1
    }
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
            $bytes = Get-SHArchiveEntryBytes -Archive (Join-Path $GameDir 'spacehulktest.pk3') -Pattern ('(?i)^' + [regex]::Escape($classicLump) + '(\.(png|lmp))?$')
        }
        if (-not $bytes) {
            $bytes = Get-SHArchiveEntryBytes -Archive (Join-Path $GameDir 'freedoom2.wad') -Pattern ('(?i)^' + [regex]::Escape($classicLump) + '$')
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
        catch { Write-LauncherLog -GameDir $GameDir -Level 'WARN' -Message ('Failed inspecting active pack ' + $activePack + ': ' + $_.Exception.Message) }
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
        catch { Write-LauncherLog -GameDir $GameDir -Level 'WARN' -Message ('Failed reading sprite prefixes from ' + $activePack + ': ' + $_.Exception.Message) }
    }

    $srcZscriptDir = Join-Path (Get-GzdSquadAiSourceDir) 'zscript'
    $zsClasses  = New-Object System.Collections.Generic.List[string]
    $mapLines   = New-Object System.Collections.Generic.List[string]
    $scaleLines = New-Object System.Collections.Generic.List[string]
    $copyJobs   = New-Object System.Collections.Generic.List[hashtable]
    $copiedPrefixes = New-Object System.Collections.Generic.HashSet[string]
    $propSlot = 0
    $wpnSlot = 0
    $hudWriteJobs = New-Object System.Collections.Generic.List[hashtable]
    $swapLines = New-Object System.Collections.Generic.List[string]
    $swapPrefixes = New-Object System.Collections.Generic.HashSet[string]
    $wpnInitLines = New-Object System.Collections.Generic.List[string]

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
            [void]$swapPrefixes.Add($sp.Prefix)
            if ($role.Kind -eq 'weapon') {
                # Weapon roles swap the player's first-person PSprite layer AND dropped pickup actor,
                # NEVER GenestealerBase.
                # Copy the HUD weapon sprite (plus matching Fire/Reload sibling frames from the pack
                # when present, e.g. SLGG->SLGFB0/SLGRC0, ACNG->ACNFB0/ACNRC0, FLMG->FLMFB0/FLMRC0)
                # under a private HWxx prefix with grAb chunks stripped so the origin is top-left (0,0)
                # in Doom's 320x200 PSprite space.
                $wpnSlot++
                $hwPref = ('HW{0:D2}' -f $wpnSlot)
                $sampleBytes = Read-SHZipEntryBytes -ZipPath $sp.SourcePack -EntryName $sp.SampleEntry
                $pixW = Get-SHPngWidth $sampleBytes
                if ($pixW -le 0) { $pixW = 100 }
                $isOgWeapon = ($sp.ContainsKey('IsOgWeapon') -and [bool]$sp.IsOgWeapon)
                $zeroBytes = if ($isOgWeapon) { $sampleBytes } else { Remove-SHPngGrabChunk $sampleBytes }
                $hudWriteJobs.Add(@{ DestPath = ('sprites/' + $hwPref + 'A0.png'); Bytes = $zeroBytes })

                $hasFire = $false
                $hasReload = $false
                $hasFull7 = $false
                # Bundle all same-prefix animation frames B0..G0 when present
                foreach ($ep in $sp.Entries) {
                    $leaf = [System.IO.Path]::GetFileName($ep).ToUpperInvariant()
                    if ($leaf -match '^[A-Z0-9]{4}([B-G])0\.PNG$') {
                        $frmLet = $matches[1]
                        $fBytes = Read-SHZipEntryBytes -ZipPath $sp.SourcePack -EntryName $ep
                        if ($null -ne $fBytes) {
                            $outBytes = if ($isOgWeapon) { $fBytes } else { Remove-SHPngGrabChunk $fBytes }
                            $hudWriteJobs.Add(@{ DestPath = ('sprites/' + $hwPref + $frmLet + '0.png'); Bytes = $outBytes })
                            if ($frmLet -eq 'B') { $hasFire = $true }
                            elseif ($frmLet -eq 'C') { $hasReload = $true }
                            elseif ($frmLet -in @('D','E','F','G')) { $hasFull7 = $true }
                        }
                    }
                }
                # Bundle split-prefix HUD Fire/Reload siblings (SLGG/SLGF/SLGR, ACNG/ACNF/ACNR, FLMG/FLMF/FLMR)
                $siblingMap = @{
                    'SLGG' = @{ F = 'SLGF'; R = 'SLGR' }
                    'ACNG' = @{ F = 'ACNF'; R = 'ACNR' }
                    'FLMG' = @{ F = 'FLMF'; R = 'FLMR' }
                }
                if ($siblingMap.ContainsKey($sp.Prefix)) {
                    $sib = $siblingMap[$sp.Prefix]
                    if (-not $hasFire -and $spriteMap.ContainsKey($sib.F)) {
                        $fSp = $spriteMap[$sib.F]
                        $fBytes = Read-SHZipEntryBytes -ZipPath $fSp.SourcePack -EntryName $fSp.SampleEntry
                        if ($null -ne $fBytes) {
                            $hudWriteJobs.Add(@{ DestPath = ('sprites/' + $hwPref + 'B0.png'); Bytes = (Remove-SHPngGrabChunk $fBytes) })
                            $hasFire = $true
                        }
                    }
                    if (-not $hasReload -and $spriteMap.ContainsKey($sib.R)) {
                        $rSp = $spriteMap[$sib.R]
                        $rBytes = Read-SHZipEntryBytes -ZipPath $rSp.SourcePack -EntryName $rSp.SampleEntry
                        if ($null -ne $rBytes) {
                            $hudWriteJobs.Add(@{ DestPath = ('sprites/' + $hwPref + 'C0.png'); Bytes = (Remove-SHPngGrabChunk $rBytes) })
                            $hasReload = $true
                        }
                    }
                }
                $wpnFlags = 0
                if ($hasFire) { $wpnFlags = $wpnFlags -bor 1 }
                if ($hasReload) { $wpnFlags = $wpnFlags -bor 2 }
                if ($hasFull7) { $wpnFlags = $wpnFlags -bor 4 }
                [void]$swapPrefixes.Add($hwPref)

                $fullFramePrefs = @('SB2G','AC2G','FL2G','PL2G','TH2G','LC2G','NR2G','AU2G','PF2L','FS2L','CF2L','SS2L')
                $isFullCanvas = (-not $isOgWeapon) -and (($fullFramePrefs -contains $sp.Prefix) -or ($pixW -ge 300 -and $pixH -ge 200 -and ([Math]::Abs(([double]$pixW / [double]$pixH) - (4.0 / 3.0)) -lt 0.02)))
                $alphaBotY = Get-SHPngAlphaBottomY $sampleBytes
                if ($alphaBotY -lt 0 -or $alphaBotY -ge $pixH) { $alphaBotY = $pixH - 1 }
                if ($isOgWeapon) {
                    # Original Space Hulk TC weapon sprites carry native grAb offsets for 320x200 PSprite space.
                    # Anchor the visible bottom edge flush to y=200 so swapping onto any weapon never floats above the HUD.
                    $hudScX = 1.0
                    $hudScY = 1.0
                    $hudX   = 0.0
                    $grab   = Get-SHPngGrabOffset $sampleBytes
                    $visBot = [double]($alphaBotY + 1 - $grab.Y)
                    $hudY   = [Math]::Round([Math]::Max(0.0, 200.0 - $visBot), 1)
                }
                elseif ($isFullCanvas) {
                    # Full-canvas 4:3 HUD sprites (e.g. 320x240 from SH_FPS_Weapons_v2_AB.pk3) align
                    # edge-to-edge across Doom's 320x200 PSprite space, pinning visible bottom to y=200.
                    # Divide Y scale by 1.2 to counteract Doom's default WeaponScaleY = 1.2 aspect stretch.
                    $hudScX = [Math]::Round((320.0 / [double]$pixW), 4)
                    $hudScY = [Math]::Round(((200.0 / [double]$pixH) / 1.2), 4)
                    $hudX   = 0.0
                    $padBot = [double]($pixH - 1 - $alphaBotY) * ($hudScY * 1.2)
                    $hudY   = [Math]::Round([Math]::Max(0.0, $padBot), 1)
                }
                else {
                    $isOffHand = ($role.Key -in @('wpn_powerfist','wpn_forcesword','wpn_chainfist','wpn_stormshield'))
                    $targetHudH = if ($isOffHand) { 125.0 } else { 112.0 }
                    $hudScX = [Math]::Max(0.15, [Math]::Min(2.5, [Math]::Round(($targetHudH / [double]$pixH), 4)))
                    # Divide Y scale by 1.2 to counteract Doom's default WeaponScaleY = 1.2 aspect stretch
                    $hudScY = [Math]::Round(($hudScX / 1.2), 4)
                    $rendW  = [double]$pixW * $hudScX
                    $visH   = [double]($alphaBotY + 1) * $hudScX
                    $hudX   = if ($isOffHand) { [Math]::Round(8.0, 1) } else { [Math]::Round([Math]::Max(120.0, 320.0 - $rendW - 8.0), 1) }
                    $hudY   = [Math]::Round([Math]::Max(20.0, 200.0 - $visH), 1)
                }

                $wtKeyMap = @{ wpn_assaultcannon = 'cannon'; wpn_chainfist = 'chainfist'; wpn_narthecium = 'narthecium'; wpn_forcesword = 'forcesword'; wpn_stormshield = 'shield'; wpn_plasmagun = 'plasma'; wpn_meltagun = 'melta'; wpn_heavyflamer = 'flamer'; wpn_stormbolter = 'bolter'; wpn_powerfist = 'powerfist'; wpn_thunderhammer = 'thunderhammer'; wpn_lightningclaws = 'lightningclaws'; wpn_auspex = 'auspex' }
                $wtFile = Join-Path (Join-Path $GameDir 'state') 'weapon_tuning.json'
                $tOx = 0.0; $tOy = 0.0; $tSc = 1.0; $tRot = 0.0
                if ($wtKeyMap.ContainsKey($role.Key) -and (Test-Path -LiteralPath $wtFile)) {
                    try {
                        $wtAll = Get-Content -LiteralPath $wtFile -Raw | ConvertFrom-Json
                        $wtK = $wtKeyMap[$role.Key]
                        if ($wtAll.PSObject.Properties[$wtK]) {
                            $wto = $wtAll.$wtK
                            if ($null -ne $wto.PSObject.Properties['offsetX'])  { $tOx  = [double]$wto.offsetX }
                            if ($null -ne $wto.PSObject.Properties['offsetY'])  { $tOy  = [double]$wto.offsetY }
                            if ($null -ne $wto.PSObject.Properties['scale'])    { $tSc  = [Math]::Max(0.25, [Math]::Min(2.5, [double]$wto.scale)) }
                            if ($null -ne $wto.PSObject.Properties['rotation']) { $tRot = [double]$wto.rotation }
                        }
                    } catch { Write-LauncherLog -GameDir $GameDir -Level 'WARN' -Message ('Failed reading weapon_tuning.json for ' + $role.Key + ': ' + $_.Exception.Message) }
                }
                                if ($isFullCanvas -and [Math]::Abs($tSc - 1.0) -lt 0.001 -and $tOx -eq 0.0 -and $tOy -eq 0.0) {
                    if ($role.Key -in @('wpn_assaultcannon','wpn_heavyflamer','wpn_stormbolter','wpn_plasmagun','wpn_meltagun')) {
                        $tSc = 0.72; $tOx = 64.0; $tOy = 34.0
                    } elseif ($role.Key -in @('wpn_chainfist','wpn_powerfist','wpn_forcesword','wpn_stormshield')) {
                        $tSc = 0.80; $tOx = -16.0; $tOy = 24.0
                    }
                }
                $fScX = [Math]::Round($hudScX * $tSc, 4)
                $fScY = [Math]::Round($hudScY * $tSc, 4)
                $fX   = [Math]::Round($hudX + $tOx, 2)
                $fY   = [Math]::Round($hudY + $tOy, 2)
                $fRot = [Math]::Round($tRot, 2)
                $wpnInitLines.Add(("        AddWeaponSwap('{0}', Actor.GetSpriteIndex('{1}'), {2}, {3}, {4}, {5}, {6}, {7});" -f $role.ActorClass, $hwPref, $fScX.ToString($inv), $fScY.ToString($inv), $fX.ToString($inv), $fY.ToString($inv), $wpnFlags, $fRot.ToString($inv)))
                foreach ($xc in @($role.ExtraClasses)) {
                    if ($xc) {
                        $wpnInitLines.Add(("        AddWeaponSwap('{0}', Actor.GetSpriteIndex('{1}'), {2}, {3}, {4}, {5}, {6}, {7});" -f $xc, $hwPref, $fScX.ToString($inv), $fScY.ToString($inv), $fX.ToString($inv), $fY.ToString($inv), $wpnFlags, $fRot.ToString($inv)))
                    }
                }
                $swapLines.Add(("        if (c == '{0}') {{ TrackSwap(mo, Actor.GetSpriteIndex('{1}'), {2}, 0); return; }}" -f $role.ActorClass, $sp.Prefix, $sc))
            }
            else {
                $bc = if ($role.Key -eq 'terminator') { 'TerminatorBase' } else { 'GenestealerBase' }
                $cond = "mo is '$bc'"
                if ($role.ContainsKey('PerClass')) { $cond = "c == '$($role.ActorClass)' || c == '$($role.ExtraClasses[0])'" }
                $anim = if ($sp.FrameLetters.Count -ge 12) { 1 } else { 0 }
                $swapLines.Add(("        if ({0}) {{ TrackSwap(mo, Actor.GetSpriteIndex('{1}'), {2}, {3}); return; }}" -f $cond, $sp.Prefix, $sc, $anim))
            }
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

    if ($zsClasses.Count -eq 0 -and $scaleLines.Count -eq 0 -and $swapLines.Count -eq 0 -and $wpnInitLines.Count -eq 0) {
        return $null
    }

    if ($swapPrefixes.Count -gt 0) {
        $regLines = New-Object System.Collections.Generic.List[string]
        foreach ($rp in ($swapPrefixes | Sort-Object)) {
            $regLines.Add(('            {0} A 1;' -f $rp))
        }
        $dummyBody = @(
            'class SH_SpriteRegisterDummy : Actor',
            '{',
            '    States',
            '    {',
            '        Spawn:',
            ($regLines -join $nl),
            '            Stop;',
            '    }',
            '}'
        ) -join $nl
        $zsClasses.Add($dummyBody)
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
    Array<Name> wpnCls;
    Array<int> wpnSpr;
    Array<double> wpnScX;
    Array<double> wpnScY;
    Array<double> wpnX;
    Array<double> wpnY;
    Array<int> wpnFlags;
    Array<double> wpnRot;

    void Add(Actor mo, int spr, double sc, int anim)
    {
        swMo.Push(mo); swSpr.Push(spr); swSc.Push(sc); swAnim.Push(anim); swDead.Push(0); swMode.Push(0);
    }

    void AddWpn(Name cls, int spr, double scx, double scy, double px, double py, int flags, double rot = 0.0)
    {
        if (spr >= 0)
        {
            wpnCls.Push(cls);
            wpnSpr.Push(spr);
            wpnScX.Push(scx > 0.0 ? scx : 1.0);
            wpnScY.Push(scy > 0.0 ? scy : 1.0);
            wpnX.Push(px);
            wpnY.Push(py);
            wpnFlags.Push(flags);
            wpnRot.Push(rot);
        }
    }

    bool InSeq(Actor mo, State st) { return st && mo.CurState && mo.InStateSequence(mo.CurState, st); }

    void ApplySwapPsp(PSprite psp, int w, int fr, double dx, double dy, double drot, double dsc = 1.0)
    {
        psp.sprite = wpnSpr[w];
        psp.frame = fr;
        double finalRot = wpnRot[w] + drot;
        if (abs(finalRot) > 0.01)
        {
            psp.bPivotPercent = true;
            psp.pivot = (0.5, 0.5);
            psp.rotation = finalRot;
        }
        else
        {
            psp.bPivotPercent = false;
            psp.pivot = (0.0, 0.0);
            psp.rotation = 0.0;
        }
        psp.scale = (wpnScX[w] * dsc, wpnScY[w] * dsc);
        double fx = wpnX[w] + dx;
        double fy = wpnY[w] + dy;
        psp.x = fx;
        psp.y = fy;
        psp.oldx = fx;
        psp.oldy = fy;
    }

    override void Tick()
    {
        // First-person held weapon PSprite overrides + off-hand overlays (-10 active, -11 panic cleave)
        if (wpnCls.Size() > 0)
        {
            int chfaIdx = Actor.GetSpriteIndex('CHFA');
            int pfiaIdx = Actor.GetSpriteIndex('PFIA');
            int fswaIdx = Actor.GetSpriteIndex('FSWA');
            for (int p = 0; p < MAXPLAYERS; p++)
            {
                if (!playeringame[p] || !players[p].mo) continue;
                PlayerPawn mo = players[p].mo;
                double spd = clamp(mo.vel.xy.Length() / 8.0, 0.0, 1.0);
                double t = double(level.maptime);
                double bobX = sin(t * 9.0) * 2.2 * spd;
                double bobY = abs(cos(t * 9.0)) * 2.8 * spd;
                bool altAttacking = (players[p].cmd.buttons & BT_ALTATTACK) != 0;

                // Check off-hand overlays: layer -10 (OG idle/active SecondaryWeaponActive) and layer -11 (panic cleave)
                for (int li = 0; li < 2; li++)
                {
                    int layerId = (li == 0) ? -10 : -11;
                    let ovPsp = players[p].FindPSprite(layerId);
                    if (!ovPsp) continue;
                    Name ovCls = 'None';
                    if (ovPsp.sprite == chfaIdx) ovCls = 'SpaceHulkPanicChainfist';
                    else if (ovPsp.sprite == pfiaIdx) ovCls = 'SpaceHulkPanicPowerfist';
                    else if (ovPsp.sprite == fswaIdx) ovCls = 'SpaceHulkPanicForcesword';
                    if (ovCls == 'None') continue;
                    for (int w = 0; w < wpnCls.Size(); w++)
                    {
                        if (wpnCls[w] != ovCls) continue;
                        int fl = wpnFlags[w];
                        bool isActive = (layerId == -11) || altAttacking;
                        int ovFr = 0;
                        double dx = -bobX * 0.8;
                        double dy = bobY * 0.8;
                        double drot = 0.0;
                        double dsc = 1.0;
                        if (isActive)
                        {
                            if (ovCls == 'SpaceHulkPanicChainfist')
                            {
                                // OG Chainfist parity: E wind-up -> B/C/F saw loop -> D/G lunge jitter
                                if (fl & 4) {
                                    int phase = (level.maptime / 2) % 4;
                                    ovFr = (phase == 0) ? 1 : ((phase == 1) ? 2 : ((phase == 2) ? 5 : 3));
                                } else {
                                    int phase = level.maptime % 4;
                                    ovFr = ((fl & 1) && (phase < 3)) ? 1 : 0;
                                }
                                dx += 12.0 + frandom(-3.5, 3.5);
                                dy += -10.0 + frandom(0.0, 4.5);
                                drot = 4.0 + frandom(-2.0, 2.0);
                                dsc = 1.04;
                            }
                            else
                            {
                                // OG Powerfist / ForceSword cleave arc
                                double swing = sin((level.maptime % 12) * 15.0);
                                if (fl & 4) {
                                    int ph = (level.maptime / 2) % 6;
                                    ovFr = (ph == 0) ? 4 : ((ph == 1) ? 1 : ((ph == 2) ? 5 : ((ph == 3) ? 2 : ((ph == 4) ? 3 : 6))));
                                } else {
                                    ovFr = ((fl & 1) && swing > 0.25) ? 1 : 0;
                                }
                                dx += 24.0 * swing;
                                dy += -14.0 * swing;
                                drot = 18.0 * swing;
                                dsc = 1.0 + 0.08 * swing;
                            }
                        }
                        ApplySwapPsp(ovPsp, w, ovFr, dx, dy, drot, dsc);
                        break;
                    }
                }

                if (!players[p].ReadyWeapon) continue;
                Name wc = players[p].ReadyWeapon.GetClassName();
                for (int w = 0; w < wpnCls.Size(); w++)
                {
                    if (wc != wpnCls[w]) continue;
                    let psp = players[p].FindPSprite(PSP_WEAPON);
                    if (!psp) break;
                    // Suppress OG muzzleflash overlay (-2) so custom guns don't render a giant white blob behind them
                    if (wc == 'Stormbolter' || wc == 'AssaultCannon' || wc == 'HeavyFlamer' || wc == 'SH_PlasmaGun' || wc == 'SH_MeltaGun')
                    {
                        let mfPsp = players[p].FindPSprite(-2);
                        if (mfPsp)
                        {
                            mfPsp.alpha = 0.0;
                            mfPsp.scale = (0.01, 0.01);
                        }
                    }

                    int fr = 0;
                    int fl = wpnFlags[w];
                    double dx = bobX;
                    double dy = bobY;
                    double drot = 0.0;
                    double dsc = 1.0;
                    Weapon rw = players[p].ReadyWeapon;
                    bool inReload = (rw && psp.CurState && rw.InStateSequence(psp.CurState, rw.FindState("Reload")));
                    // Only animate firing/alt-firing when the weapon is genuinely in its Fire/AltFire state
                    // (prevents Stormbolter/guns from visually firing when the player presses melee/alt-attack!)
                    bool inFire = (rw && psp.CurState && rw.InStateSequence(psp.CurState, rw.FindState("Fire")));
                    bool inAlt = (rw && psp.CurState && rw.InStateSequence(psp.CurState, rw.FindState("AltFire")));

                    if (inReload)
                    {
                        if (fl & 4) {
                            // E0/F0/G0 already bake reload cant/drop/return motion; add only subtle live sway
                            int rp = (level.maptime / 6) % 3;
                            fr = (rp == 0) ? 4 : ((rp == 1) ? 5 : 6);
                            dy += 2.0;
                            drot = -1.0;
                        } else {
                            fr = (fl & 2) ? 2 : 0;
                            dy += 10.0;
                            drot = -4.0;
                        }
                    }
                    else if (inFire || inAlt)
                    {
                        if (wc == 'Stormbolter')
                        {
                            // OG Stormbolter parity: B 2 -> C 2 -> D 2 -> A 2 recoil rhythm
                            int beat = level.maptime % 8;
                            if (fl & 4) {
                                fr = (beat < 2) ? 1 : ((beat < 4) ? 2 : ((beat < 6) ? 3 : 0));
                            } else {
                                fr = ((fl & 1) && beat < 3) ? 1 : 0;
                            }
                            double kick = (beat < 2) ? 1.0 : ((beat < 4) ? 0.55 : ((beat < 6) ? 0.2 : 0.0));
                            dx += 4.0 * kick;
                            dy += 6.5 * kick;
                            drot = -2.5 * kick;
                            dsc = 1.0 + 0.03 * kick;
                        }
                        else if (wc == 'AssaultCannon')
                        {
                            // OG AssaultCannon parity: rapid B/C/D spin + rotary vibration
                            int beat = level.maptime % 4;
                            if (fl & 4) {
                                fr = (beat == 0) ? 1 : ((beat == 1) ? 2 : ((beat == 2) ? 3 : 1));
                            } else {
                                fr = ((fl & 1) && (beat == 0 || beat == 2)) ? 1 : 0;
                            }
                            dx += 3.5 + frandom(-2.0, 2.0);
                            dy += 3.0 + frandom(-1.6, 2.2);
                            drot = frandom(-1.2, 1.2);
                            dsc = 1.0 + 0.02 * (beat == 0 ? 1.0 : 0.0);
                        }
                        else if (wc == 'HeavyFlamer')
                        {
                            // Steady forward pressure sway while roasting
                            int beat = (level.maptime / 2) % 4;
                            if (fl & 4) {
                                fr = (beat == 0) ? 1 : ((beat == 1) ? 2 : ((beat == 2) ? 1 : 3));
                            } else {
                                fr = ((fl & 1) && (beat % 2 == 0)) ? 1 : 0;
                            }
                            dx += frandom(-1.2, 1.2);
                            dy += 2.5 + sin(t * 24.0) * 1.5;
                            drot = sin(t * 18.0) * 0.8;
                        }
                        else if (wc == 'SH_PlasmaGun' || wc == 'SH_MeltaGun')
                        {
                            // Heavy single-shot kickback + cooldown return
                            int beat = level.maptime % 14;
                            if (fl & 4) {
                                fr = (beat < 3) ? 1 : ((beat < 6) ? 2 : ((beat < 10) ? 3 : 0));
                            } else if ((fl & 2) && beat >= 4 && beat < 9) {
                                fr = 2;
                            } else if ((fl & 1) && beat < 4) {
                                fr = 1;
                            }
                            double kick = (beat < 3) ? 1.0 : max(0.0, 1.0 - double(beat - 3) / 9.0);
                            dx += 7.0 * kick;
                            dy += 10.0 * kick;
                            drot = -4.0 * kick;
                            dsc = 1.0 + 0.05 * kick;
                        }
                        else if (wc == 'SH_Narthecium' || wc == 'Narthecium' || wc == 'Chainfist')
                        {
                            // OG Chainfist/Narthecium drill lunge + saw jitter
                            if (fl & 4) {
                                int phase = (level.maptime / 2) % 4;
                                fr = (phase == 0) ? 1 : ((phase == 1) ? 2 : ((phase == 2) ? 5 : 3));
                            } else {
                                int phase = level.maptime % 4;
                                fr = ((fl & 1) && phase < 3) ? 1 : 0;
                            }
                            dx += -8.0 + frandom(-3.5, 3.5);
                            dy += -10.0 + frandom(0.0, 4.5);
                            drot = 3.5 + frandom(-2.0, 2.0);
                            dsc = 1.05;
                        }
                        else
                        {
                            // Melee cleave arc (Force Sword, Powerfist, Thunder Hammer, Claws)
                            double swing = sin((level.maptime % 10) * 18.0);
                            if (fl & 4) {
                                int ph = (level.maptime / 2) % 6;
                                fr = (ph == 0) ? 4 : ((ph == 1) ? 1 : ((ph == 2) ? 5 : ((ph == 3) ? 2 : ((ph == 4) ? 3 : 6))));
                            } else {
                                fr = ((fl & 1) && swing > 0.2) ? 1 : 0;
                            }
                            dx += -18.0 * swing;
                            dy += -10.0 * swing;
                            drot = -14.0 * swing;
                            dsc = 1.0 + 0.06 * swing;
                        }
                    }

                    ApplySwapPsp(psp, w, fr, dx, dy, drot, dsc);
                    break;
                }
            }
        }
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
            if (swSpr[i] >= 0)
            {
                mo.sprite = swSpr[i];
                mo.frame = fr;
            }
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
    void EnsureTicker()
    {
        if (!ticker) ticker = SH_SwapTicker(level.CreateThinker("SH_SwapTicker", Thinker.STAT_DEFAULT + 10));
    }
    void TrackSwap(Actor mo, int spr, double sc, int anim)
    {
        EnsureTicker();
        if (ticker) ticker.Add(mo, spr, sc, anim);
    }
    void AddWeaponSwap(Name cls, int spr, double scx, double scy, double px, double py, int flags, double rot = 0.0)
    {
        EnsureTicker();
        if (ticker) ticker.AddWpn(cls, spr, scx, scy, px, py, flags, rot);
    }
'@,
        '    override void WorldLoaded(WorldEvent e)',
        '    {',
        ($wpnInitLines -join $nl),
        '    }',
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

        foreach ($hw in $hudWriteJobs) {
            $he = $outZip.CreateEntry($hw.DestPath, [System.IO.Compression.CompressionLevel]::Fastest)
            $hs = $he.Open()
            $hs.Write($hw.Bytes, 0, $hw.Bytes.Length)
            $hs.Dispose()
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
