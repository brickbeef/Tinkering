# GZDoom Aliens and Space Hulk

A single-player GZDoom install that runs two free total conversions on Freedoom Phase 2: Aliens: Eradication TC and Space Hulk: Deathwing TC. Extra Doom II map packs are downloaded with them. No paid Doom IWAD is required. No game files are stored in this folder. Setup downloads them.


## Space Hulk UZDoom Overhaul (Quick Controls & Features)

Launch via `Space Hulk.lnk` (opens the launcher to generate a fresh 4-map Obsidian v20 Space Hulk pack with DarkDoomZ lighting, Armory overrides, and class selection).

### Controls (matches `mods/spacehulk_squad_ai/keyconf.txt`)
- **Left-Click**: Primary ranged weapon (unlimited reserve ammo with real magazine sizes)
- **J** (or **Right-Click** if bound): **Off-Hand Melee Cleave** (Power Fist / Force Sword / Chainfist)
- **R**: Tactical Reload
- **C**: Context Command (BiA)
- **Q**: Throw Tactical Flare (unlimited with short cooldown; lights dark corridors for ~40s)
- **G**: Throw Frag / Melta Charge
- **H**: Weld / Unseal Bulkhead Door (Genestealers claw and bash welded bulkheads until they breach)
- **X**: Chaplain Charge Burst (short armored bull-rush that slams/staggers Genestealers)
- **K**: Medicae Stimm (+40 HP)
- **F**: Shoulder Flashlight / Torch toggle (`SwitchTorch`)
- **V**: Cycle Squad Helmet-Cam
- **T**: Toggle Tactical HUD
- **Z / B / N**: Squad Orders — Follow / Hold Position / Regroup On Me

### Included Systems
- **4 Terminator Classes**: Tactical (Stormbolter & Power Fist), Heavy (Assault Cannon, Heavy Flamer & Power Fist), Apothecary (Stormbolter, Chainfist, 5 Stimms & passive squad aura), Librarian (Stormbolter, Force Sword & faster Charge).
- **4-Mode Random Mission Rotation**: Evac / Extraction, Purge Brood Nests, Relic / Gene-Seed Recovery, and Holdout / Last Stand (selectable via `Space Hulk Options` menu or `sh_mission_mode` cvar).
- **Autonomous Battle-Brother Squad**: 3 AI Terminator squadmates (4-man squad total) that flank, cover, sidestep doorways, and never deal or take friendly fire, with deep helmet-vox comms.
- **Melee-First Genestealer Swarm**: Ranged spit is strictly locked to **fallback-only** when melee is unreachable (vertical height gap or stalled/blocked for ~2.5s+).
- **Terminator Tactical HUD**: Wall-penetrating Auspex motion tracker + distance-scaled ping audio, objective compass, clean magazine bar, tool strip, squad integrity bars, and zero killfeed/obituary clutter.

## What you need to do

On Windows, double-click `windows\setup.cmd`. Type `YES` when it asks. Setup does not need Administrator. The window stays open until you press a key. If it fails, the message names `%LOCALAPPDATA%\gzdoom\setup.log`.

Then use the shortcuts in this project's top-level folder (`gzdoom\`):

- **Aliens Eradication** starts the eight-map Eradication campaign.
- **Space Hulk Deathwing TC** opens on the main menu so you can pick a Terminator class with New Game. NashGore NEXT loads when that file is installed. Pass `-Warp` to jump straight to MAP03, Suicide Mission.
- **Space Hulk - Random Mission** runs Obsidian v20 in batch mode, writes `game/maps/generated/spacehulk_run.pk3` (Obsidian v20 packs the ZDoom map that way even when the batch path ends in `.wad`), and warps to MAP01. Launch also accepts `spacehulk_run.wad` if that file is present. Pass `-Seed 12345` to `launch-spacehulk.ps1 -GenerateHulk` to repeat a layout.

Pass `-InstallPath "D:\Games\GZDoomAliens"` to install somewhere other than `gzdoom\game`. That is the only install-path override.

## Extra maps and addons

The folder shortcuts use the dedicated campaigns. Other maps are launch switches.

Aliens: Eradication:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\launch-aliens.ps1 -MapPack oatb
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\launch-aliens.ps1 -MapPack d2twid
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\launch-aliens.ps1 -MapPack doomedinspace
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\launch-aliens.ps1 -MapPack freedoom2
```

Space Hulk: Deathwing TC:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\launch-spacehulk.ps1 -MapPack sargasso
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\launch-spacehulk.ps1 -MapPack oatb
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\launch-spacehulk.ps1 -MapPack d2twid
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\launch-spacehulk.ps1 -MapPack doomedinspace
```

| Pack | What it adds | Used with |
| --- | --- | --- |
| Eradication mapset | The eight-map Aliens campaign | Aliens, default |
| Freedoom Phase 2 | The 32 Freedoom maps | either TC |
| OOPS All TechBase | 32 techbase maps | either TC |
| Doom II The Way Id Did | 32 classic Doom II style maps | either TC |
| Doomed in SPACE | Space-station maps | either TC |
| Sargasso | Space-station episode | Space Hulk |
| NashGore NEXT | Gore effects recommended by the Space Hulk thread | Space Hulk, default when present |
| DarkDoomZ | Extra darkness and a flashlight | optional `-DarkDoomZ` |

DarkDoomZ is installed but left off the default shortcuts. Aliens: Eradication already has a flashlight, and Space Hulk already uses dark lighting. Add `-DarkDoomZ` only if you want the extra mutator.

Dark Universe Part 1 was left out. A load test with Aliens: Eradication produced duplicate actor-class warnings.

Space Hulk keeps its own MAP01-MAP03 even when an extra wad is loaded after it. Extra Space Hulk launches with `-Warp` therefore start on MAP04.

## Load order

Aliens campaign:

```
-iwad freedoom2.wad -file ALIENS_ERADICATION_TC_2_0.pk3 ERADICATION_MAPSET_2_0.wad
```

The pk3 loads first. That is the order the mod instructions require.

Aliens with an extra map pack loads the pk3, then the extra wad, and does not load the Eradication mapset.

Space Hulk:

```
-iwad freedoom2.wad -file spacehulktest.pk3 spacehulk_squad_ai.pk3 spacehulktextures.pk3 nashgore.pk3
```

`spacehulktest.pk3` still loads first. The squad AI pk3 loads immediately after it and never replaces that file. NashGore stays last among the TC files. Extra map wads load after NashGore. Launchers also set mouselook, dynamic lights, and dark sector lighting. Pass `-NoSquadAI` to skip the squad addon.

## Manual downloads

ModDB often blocks scripted downloads. Setup then uses a GitHub zip that contains the same Aliens pk3 and wad. If both automatic paths fail:

1. Download `ALIENS_ERADICATION_TC_2_0.zip` from [ModDB](https://www.moddb.com/mods/aliens-eradication-tc/downloads/aliens-eradication-tc-20) or the [itch.io Fireteam Edition](https://miimoka.itch.io/aliens-eradication-fireteam-edition) page.
2. Put the zip in `game\downloads` or your Windows Downloads folder, or pass `-AliensZip`.
3. Run setup again.

If the Space Hulk Drive files fail:

1. Open the [ZDoom thread](https://forum.zdoom.org/viewtopic.php?t=73447).
2. Download `spacehulktest.pk3` and `spacehulktextures.pk3`.
3. Put both files in `game\downloads`, or pass `-SpaceHulkDir` with that folder.
4. Run setup again.

If NashGore NEXT fails, download `nashgore_next.zip` from [ModDB](https://www.moddb.com/mods/nashgore-next/downloads/nashgore-next-v10), put it in `game\downloads`, and run setup again. Space Hulk still starts without it.

## Engine layout

- **Space Hulk: Deathwing TC** runs on side-by-side **UZDoom 5.0.5** (`game\uzdoom\uzdoom.exe`) when present, avoiding GZDoom 4.14.2 stability issues.
- **Aliens: Eradication TC** stays on **GZDoom 4.14.2** (`game\gzdoom.exe` with `openal32.dll` 1.23.1).
- On built-in maps with no `Next` map in `MAPINFO`, the mission director announces sector purge instead of calling `ExitLevel` (which would kick back to the main menu).

## Controls and tips

Aliens: Eradication needs mouselook, jump, and crouch. Open the Aliens options in the controls menu and bind flashlight, flares, turrets, adrenaline, and drones. Freed colonists can be ordered to follow or hold with the use key.

The Space Hulk shortcut opens on the main menu so you can pick a Terminator class. Pass `-Warp` to jump straight to MAP03. Fellow Terminators follow and fight. Genestealers pathfind toward you. The original thread notes that early builds had weak genestealer melee; treat the TC as a proof-of-concept framework with one main test map plus the extra packs.

The squad AI addon fills a Deathwing squad on every map, including the extra packs. Setup and `launch-spacehulk.ps1` pack `mods/spacehulk_squad_ai/` into `game/mods/spacehulk_squad_ai.pk3` when the pk3 is missing or a source file is newer. Default squad size is 3. If a map already has friendly Terminators, the addon only spawns the missing members and fills unused roles first: `TerminatorSergeant4`, `Terminator3`, `Terminator2`, `Terminator1`, then `Terminator6`.

| Key | Order |
| --- | --- |
| Z | Follow / Advance |
| B | Hold Position / Overwatch |
| N | Regroup on Player |

| CVar | Scope / Type | Default | Meaning |
| --- | --- | --- | --- |
| `sh_squad_size` | `server int` | `3` | Friendly Terminators/allies to keep on the map (1–5 in launcher, 0–5 supported) |
| `sh_squad_regen` | `server bool` | `true` | Slow out-of-combat armor repair |
| `sh_squad_chatter` | `user bool` | `true` | Named squad radio callouts with per-category throttling |
| `sh_enemy_ai` | `server bool` | `true` | Hostile monsters hunt both the player and the Terminator squad |
| `sh_fallback_spit_only` | `server bool` | `true` | Lock Genestealer ranged spit to fallback-only when melee is unreachable |
| `sh_spitter_chance` | `server int` | `0` | Percent chance a Genestealer keeps its dedicated spit attack (0–100) |
| `sh_squad_hud` | `user bool` | `true` | Tactical overlay: objective compass, squad bars, motion tracker, vox feed |
| `sh_mission_director` | `server bool` | `true` | Enable Mission Director objectives and extraction across maps |
| `sh_mission_mode` | `server int` | `0` | `0` = random rotation (1–4), `1` = Evac, `2` = Purge, `3` = Relic, `4` = Holdout, `5` = Assault, `6` = Siege |
| `sh_swarm_level` | `server int` | `2` | Swarm density (`1` = Standard, `2` = Relentless, `3` = Overwhelming) |
| `sh_enemy_faction` | `server int` | `0` | `0` = Pure Genestealers, `1` = Cult Uprising, `2` = Mixed Brood, `3` = Chaos Warband, `4` = Ork Boarding Party, `5` = Exterminatus |
| `sh_force_type` | `server int` | `0` | `0` = Terminator Squad, `1` = Astartes Strike Force, `2` = Combined Arms |
| `sh_chapter` | `server int` | `0` | `0` = Dark Angels, `1` = Blood Angels, `2` = Ultramarines, `3` = Space Wolves, `4` = Black Templars |
| `sh_loadout` | `server int` | `0` | `0` = Balanced, `1` = Heavy Assault, `2` = Purge, `3` = Spearhead, `4` = Plasma, `5` = Melta |
| `sh_melee_loadout` | `server int` | `0` | `0` = Class default, `1` = Power Fist, `2` = Force Sword, `3` = Chainfist, `4` = Thunder Hammer, `5` = Lightning Claws |
| `sh_req_perk` | `server int` | `0` | Requisition perk (`0` = None, `1` = Reinforced Squad, `2` = Orbital Auspex, `3` = Master-Crafted, `4` = Enhanced Narthecium) |
| `sh_operation_stages` | `server int` | `1` | Number of stages in a multi-stage operation |
| `sh_campaign_sector` | `server int` | `0` | Active campaign sector index |
| `sh_power_outages` | `server bool` | `true` | Enable flickering/outage lighting events |
| `sh_guard_allies` | `server bool` | `false` | Spawn allied Imperial Guard troopers |
| `sh_dynamic_events` | `server bool` | `true` | Enable mid-mission dynamic events |
| `sh_vet_ranks` | `server string` | `""` | Serialized veteran rank overrides (e.g. `"Gideon:2,Titus:1,Barachiel:R"`) |
| `sh_squad_vox` | `user bool` | `true` | Radio-filtered mumble syllables for squad and mission callouts |
| `sh_auspex_ping` | `user bool` | `true` | Enable Auspex motion tracker radar/pings |
| `sh_unlimited_reserve` | `server bool` | `true` | Unlimited reserve ammo with magazine reloads |
| `sh_door_weld_hp` | `server int` | `240` | Hit points for welded bulkhead doors |
| `sh_keybind_hint` | `user bool` | `true` | Show on-screen keybind hint strip |
| `sh_auspex_audio` | `user bool` | `true` | Play distance-scaled Auspex ping audio |
| `sh_helmet_cam` | `user bool` | `true` | Show squad helmet-cam picture-in-picture feed |
| `sh_vox_feed` | `user bool` | `true` | Show bottom-left radio vox transcript feed |
| `sh_mutator` | `server int` | `0` | `0` = None, `1` = Lights Out, `2` = Hunting Grounds, `3` = Elite Vanguard, `4` = Ironman (no regen) |
| `sh_hulk_ambience` | `user bool` | `true` | Enable ambient Space Hulk audio bed |
| `sh_ai_director` | `server bool` | `true` | Enable dynamic AI Director pacing |
| `sh_squad_stance` | `server int` | `0` | Squad engagement stance (`0`–`2`) |
| `sh_boss_intensity` | `server int` | `0` | Boss spawn intensity (`0`–`1`) |
| `sh_custom_chapter` | `server bool` | `false` | Enable custom Armory chapter armor/trim recolor |
| `sh_custom_armor_rgb` | `server string` | `"46,107,62"` | Custom chapter primary armor RGB |
| `sh_custom_trim_rgb` | `server string` | `"212,175,55"` | Custom chapter trim RGB |
| `sh_chapter_classic` | `server bool` | `false` | Use classic un-recolored chapter sprites |
| `sh_chapter_label` | `server string` | `""` | Custom display label overriding `sh_chapter` badge |

Weapon Lab tuning CVars (set by **Armory -> Weapons & Stats Lab**; `0` leaves stock weapon values unchanged for Bolter, Cannon, and Flamer):

| Weapon | Damage CVar (Default) | Rate of Fire CVar (Default) | Magazine CVar (Default) |
| --- | --- | --- | --- |
| Plasma Gun | `sh_wpn_dmg_plasma` (`65`) | `sh_wpn_rof_plasma` (`1.0`) | `sh_wpn_mag_plasma` (`64`) |
| Narthecium | `sh_wpn_dmg_narthecium` (`40`) | `sh_wpn_rof_narthecium` (`1.0`) | `sh_wpn_mag_narthecium` (`1`) |
| Force Sword | `sh_wpn_dmg_forcesword` (`70`) | `sh_wpn_rof_forcesword` (`1.0`) | `sh_wpn_mag_forcesword` (`1`) |
| Breacher Shield | `sh_wpn_dmg_shield` (`52`) | `sh_wpn_rof_shield` (`1.0`) | `sh_wpn_mag_shield` (`1`) |
| Storm Bolter | `sh_wpn_dmg_bolter` (`0`) | `sh_wpn_rof_bolter` (`1.0`) | `sh_wpn_mag_bolter` (`0`) |
| Assault Cannon | `sh_wpn_dmg_cannon` (`0`) | `sh_wpn_rof_cannon` (`1.0`) | `sh_wpn_mag_cannon` (`0`) |
| Heavy Flamer | `sh_wpn_dmg_flamer` (`0`) | `sh_wpn_rof_flamer` (`1.0`) | `sh_wpn_mag_flamer` (`0`) |
| Melta Gun | `sh_wpn_dmg_melta` (`120`) | `sh_wpn_rof_melta` (`1.0`) | `sh_wpn_mag_melta` (`12`) |

Stuck Terminators, or Terminators left behind a door or lift, relocate to a clear spot near Player 1. Close visible hostiles, especially Genestealers, take targeting priority. Friendly fire between the player and the squad is blocked. Pass `-NoSquadAI` to launch without the addon.

When `sh_enemy_ai` is on, hostile monsters evaluate both Player 1 and friendly `TerminatorBase` squadmates. They pick the closest visible threat, switch to a Terminator who engages at close range, and leave a blocked target when another brother is in sight. A hostile that spots the squad or takes fire alerts unalerted hostiles within 512 units so Genestealers rush as a pack. If a hostile stalls or loses line of sight for several seconds while another squad member is closer and visible, it retargets that active threat.

Each tracked Terminator keeps a callsign and role: Sgt. Gideon (Sergeant, storm bolter and force sword), Bro. Barachiel (assault cannon), Bro. Nahaman (heavy flamer), Bro. Claudio (storm bolter), and Bro. Leon (thunder hammer). With `sh_squad_chatter` on, those brothers call rear and flank contact, role-flavored combat barks, kill and player-assist lines, heavy damage or armor below 40 percent, armor-seal recovery, a brother down, G/H/J order acknowledgements, and a short all-clear after a real skirmish. Global and per-category cooldowns keep the radio lively without flooding the screen.

If Player 1 dies, the addon keeps the secondary weapon overlay from reading a missing weapon sprite, stands the Terminators down, and leaves the death view up with `TERMINATOR DOWN — PRESS USE (E/SPACE) TO RESTART OR ESC FOR MENU`. Space Hulk has no separate spitter class: `Genestealer1` and `Genestealer2` both inherit `GenestealerBase` and can spit. `sh_spitter_chance` keeps that spit on the given percent of spawns and otherwise throttles ranged spit in `WorldThingSpawned` on the unmodified `Genestealer1`/`Genestealer2` actors so gibs and death states stay intact.

The tactical HUD uses 640x360 virtual coordinates so the text stays readable at 1080p, 1440p, and 4K. The top-center box shows the current mission step, progress, and gold-marker guidance. The top-left squad box shows the current order, key hints, and filled health bars. The bottom-left radio box shows the last named Terminator transmissions. The motion tracker is a framed radar with range rings, a forward cone, bold blips, and a nearest-contact readout. Straight ahead plots at the top of the tracker. Blip and hostile scans refresh every 6 tics.

The mission director works on TC maps, extra packs, and Obsidian maps. Phase 1 reads `MISSION: PURGE HOSTILES (n / quota KILLED)` and points the gold marker at the nearest threat. Phase 2 reads `MISSION: REACH EXTRACTION` and points at an exit switch, or at a visible gold extraction beacon if the map has none. Walking within 96 units of that beacon ends the map. Obsidian and other Doom II maps spawn Zombiemen, Imps, and the other stock monsters; the addon replaces those with Genestealers so the squad is not fighting a Doom II bestiary, and so hitscanners do not drop Player 1 in the opening rooms. Friendly Terminators are spawned as safe subclasses that keep a living target, which stops the TC See/Spawn state loop from overflowing the stack when a fight ends and Player 1 has already moved into the next room.

Squad vox uses the public [mumble-speech](https://github.com/basteez/mumble-speech) alphabet model as the reference: Italian vowel formants, a sawtooth source, and a short pitch glide, then a radio squelch. The built-in banks live in `mods/spacehulk_squad_ai/sounds/vox/` and are listed in `SNDINFO`. Sgt. Gideon is pitched lower than the other brothers. Rebuild the clips with `python3 tools/generate_vox_mumble.py`.

Obsidian v20 is downloaded from the official release zip and checked against SHA-256 `a79bbf0f8c1080865dee6ee0d84d06ae043b23caa9636d2e6088ffa3b6842378`. Setup extracts it to `game/tools/obsidian/`. Batch generation uses `obsidian.exe --batch <wad> --load config/obsidian-spacehulk.txt`. A seed is passed as `seed=<int>` on that command line. Obsidian v20 writes `spacehulk_run.pk3` for this config; the launcher loads that pk3, or `spacehulk_run.wad` if a wad is present instead.

The Aliens readme says the flashlight did not work on some 64-bit GZDoom builds. This setup installs the current 64-bit Windows GZDoom. If the flashlight stays dark, use flares.

## Where the files come from

Checked on 25 December 2026.

| File | Bytes | SHA-256 |
| --- | --- | --- |
| [gzdoom-4-14-2-windows.zip](https://github.com/ZDoom/gzdoom/releases/download/g4.14.2/gzdoom-4-14-2-windows.zip) | 21879627 | `6d01c5bb48610cebfa9dfd0b7705a1e20bfd56032a74484ac256d8c4e3c51bee` |
| [freedoom-0.13.0.zip](https://github.com/freedoom/freedoom/releases/download/v0.13.0/freedoom-0.13.0.zip) | 24143781 | `3f9b264f3e3ce503b4fb7f6bdcb1f419d93c7b546f4df3e874dd878db9688f59` |
| [ALIENS_ERADICATION_TC_2_0.zip](https://www.moddb.com/mods/aliens-eradication-tc/downloads/aliens-eradication-tc-20) | 184818943 | `e26cdba6690d10c652a87f7dc19c22b46e3e7c8e828e86095244c2c457b81199` |
| [AliensEradication.zip](https://github.com/scandro1d/AliensEradication/releases/download/v1.0/AliensEradication.zip) | 251213882 | `3abf34e0f805d7e11dbfd3a73ce5e37726f95efef26eac78207267c749efb1c9` |
| [spacehulktest.pk3](https://drive.google.com/file/d/15svCsEISs7o-ZwT4xg4HpN5oG15WORY8/view) | 92152245 | `185044029ac91c66536e4ef39032835810db32c782c58d614b1150d2d3f08d96` |
| [spacehulktextures.pk3](https://drive.google.com/file/d/1IJqGA7NSIOfkKzIPKO_0FTTyrnST9NZv/view) | 68292290 | `5b620bdf46c8eb775edeaee2e4b0a834d7f92e2793fcb0ad782e2bd5eb153cf2` |
| [nashgore_next.zip](https://www.moddb.com/mods/nashgore-next/downloads/nashgore-next-v10) | 863200 | `9cb2199071efa195b8329000018acda3dd408571ea18a9d6234b6b60a5f0ae1e` |
| [darkdoomz_v1.10.pk3](https://github.com/caligari87/darkdoomz/releases/download/v1.10/darkdoomz_v1.10.pk3) | 57988 | `4d5f1977bba9534e3092e7ab4e20ff4b5b2914c70e96f1fa7113182ef4fa1838` |
| [oatb.zip](https://ftp.fu-berlin.de/pc/games/idgames/levels/doom2/megawads/oatb.zip) | 4180697 | `331aefca59686da3bc996f88a7f1f302d6cf5dde5a7fec87d365b6122113bba2` |
| [d2twid.zip](https://ftp.fu-berlin.de/pc/games/idgames/levels/doom2/megawads/d2twid.zip) | 1964344 | `e5ef240143640e537ab5b47239967ec9e70ba84a314ee40d3a2acb66757aed32` |
| [d_space_v2.zip](https://ftp.fu-berlin.de/pc/games/idgames/levels/doom2/Ports/d-f/d_space_v2.zip) | 7233028 | `ab50aa5c80c96894a37ed8856f691585e2ac150d5b68d7d06160b58401900b7b` |
| [sargasso.zip](https://ftp.fu-berlin.de/pc/games/idgames/levels/doom2/Ports/s-u/sargasso.zip) | 6344082 | `3305350dfd5db4187a6188e38fc49fca9aa646d25aeac5b9785c986d0c91c0d1` |
| [obsidian-v20-win64.zip](https://github.com/obsidian-level-maker/Obsidian/releases/download/Obsidian-v20-20250522/obsidian-v20-win64.zip) | 51798145 | `a79bbf0f8c1080865dee6ee0d84d06ae043b23caa9636d2e6088ffa3b6842378` |

The Freedoom zip SHA-256 matches the official `freedoom-0.13.0-CHECKSUM` file. The Aliens zip MD5 on ModDB is `7bf8b006da143b1f175543f5965c8dca`. The NashGore NEXT zip MD5 on ModDB is `192990ab3d7c34f5b17e5d769e2758a6`. The GitHub Aliens zip contains the same pk3 and wad as the ModDB zip.

The old Dropbox links from the Space Hulk thread now show a deleted-file page. The live thread, last edited 23 July 2026, points at the Google Drive files above.

## What was run, and what was not

The GZDoom Windows zip, Freedoom zip, DarkDoomZ pk3, both Space Hulk pk3 files, and the four map-pack zips were downloaded. Each size and SHA-256 matched the table above. The Freedoom checksum file listed the same zip hash. The official Aliens zip and NashGore NEXT zip were downloaded from ModDB in a browser. Their sizes and MD5 values matched the ModDB pages. The Aliens pk3 and wad inside that zip matched the files inside the GitHub zip.

GZDoom 4.14.2 loaded Freedoom Phase 2 with each TC. The Aliens campaign reached MAP01. Space Hulk reached MAP03 with NashGore NEXT. Extra packs reached their maps with the load orders above. Dark Universe produced duplicate-class warnings with Aliens and was not included.

Windows PowerShell 5.1 was not available. PowerShell 7 parsed the scripts and ran the launch-argument tests, including squad AI packing with `zscript.txt` at the pk3 root and `-NoSquadAI` omitted from the launch list. The Windows project-folder shortcuts were not created. A live ModDB download from `setup.ps1` was not possible here: curl received a Cloudflare 403.

GZDoom 4.14.2 compiled `spacehulktest.pk3` plus `spacehulk_squad_ai.pk3` with no errors or warnings from the squad addon. `+map MAP01` loaded Space Hulk Test, spawned Sgt. Gideon beside the map's assault-cannon and heavy-flamer Terminators, and printed named kill callouts during the opening fight. Without NashGore NEXT, the TC itself still reports missing `NashGoreGibs`, `NashGoreBloodSpurt`, and `NashGoreBloodSpot` classes.

## Armory Asset Picker

- **How to open:** Launch `Space Hulk.lnk` -> **Armory & Visuals** tab -> **Asset Picker...** button (in the Squad & Enemy Preview panel).
- **Config file:** `game\state\asset_overrides.json` stores per-role overrides (`{ "version": 1, "roles": { "<roleKey>": { "sprite": "<4-char prefix or CLASSIC>", "height": <worldUnits> } } }`). Marine reference height is `56u`.
- **How overrides apply:** Every deploy path calls `Get-SHVisualLaunchArgs` (`windows\lib\Common.ps1`), which calls `Write-SHAssetOverridePack` (`windows\lib\AssetPicker.ps1`) to build `game\state\sh_asset_overrides.pk3` on the fly without rebuilding the master packs.
- **Built-in defaults:** Replaces the old `PLSG` Magus stand-in with `CULT` (`62u`), normalizes oversized pickups/props (`ClipBox`/`AMMO` to `20u`, `Cell`/`CELL` to `18u`, barrels/beacons/nests) using private `OV01..OV12` sprite slots to prevent `TEXTURES` double-scaling or IWAD collisions, and maps missing animation frames safely to existing frames.
- **Code map:** Backend in `windows\lib\AssetPicker.ps1`; WinForms dialog in `windows\lib\AssetPickerUI.ps1`.
