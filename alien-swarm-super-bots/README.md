# Alien Swarm Super Bots

A challenge addon for Alien Swarm: Reactive Drop. It fills a four-marine squad, takes short chat orders, and can run official-style objectives while you watch, follow, or sit out.

No game files are stored in this folder. Setup copies the addon into your Steam install.

## What you need to do

On Windows, from this folder:

```
powershell -NoProfile -ExecutionPolicy Bypass -File .\install-super-bots.ps1
```

Or double-click `install-super-bots.cmd`. Setup looks up Steam AppID 563560 in the Steam registry and `libraryfolders.vdf`. Pass `-InstallPath "D:\SteamLibrary\steamapps\common\Alien Swarm Reactive Drop"` only when the game lives somewhere setup cannot see. If it fails, the message names `%LOCALAPPDATA%\alien-swarm-super-bots\setup.log`.

On Linux or Proton:

```bash
./install-super-bots.sh
```

`--install-path` is the same override. The Linux log is `$XDG_STATE_HOME/alien-swarm-super-bots/setup.log`, or `~/.local/state/alien-swarm-super-bots/setup.log`.

Then:

1. Start Alien Swarm: Reactive Drop.
2. Open Options, then Add-ons, and enable **Alien Swarm Super Bots**.
3. Create a lobby, open Challenge, and select **Alien Swarm Super Bots**.
4. Pick at least one marine and start the mission.

Uninstall with `uninstall-super-bots.ps1` or `./uninstall-super-bots.sh`.

To publish on the Steam Workshop, build the VPK first. See **Publishing to Steam Workshop** below.

## How the addon is packaged

The official packaging guide says add-ons are usually shipped as `.vpk` files, and that an unpacked add-on can live at `reactivedrop/addons/MyAddon/...`. Loose files lose to packed game files unless the game is started with `-override_vpk`. This addon only adds new file names (`addoninfo.txt`, `resource/challenges/alien_swarm_super_bots.txt`, `scripts/vscripts/challenge_alien_swarm_super_bots.nut`), so a loose folder is enough. Setup copies that folder and enables it in `reactivedrop/addonlist.txt`. `-PackVpk` on the Windows installer builds a `.vpk` when `bin\vpk.exe` is present.

The game loads `scripts/vscripts/challenge_<name>.nut` when the challenge named `<name>` starts. Here `<name>` is `alien_swarm_super_bots`.

## What the bots do

When the mission starts, the challenge sets `rd_add_bots` to 1. The game then fills empty slots with Sarge, Wildcat, Faith, and Crash and gives those four the extra gear listed in the public source (`mines`, `hornet barrage`, `freeze grenades`, `electrified armor`). After the marines spawn, the script upgrades bot loadouts: officers and special weapons get a grenade launcher, the medic keeps heal gear and freeze grenades, and the tech gets an ammo satchel and a welder.

Default mode is `!auto`. Bots look for the current incomplete objective, move as a group, send the tech to locked `trigger_asw_button_area` and `trigger_asw_computer_area` panels, weld or cut `asw_door` entities when needed, shoot `asw_alien_goo`, `asw_egg`, and `asw_queen` targets, and walk into the escape trigger after the other required objectives are complete.

`!follow` puts the bots back on `OrderFollowSquadLeader` and tightens formation with `asw_follow_hint_max_range` and `asw_follow_threshold`.

If you die or spectate, there is no inhabited marine, so auto mode keeps using the first living bot as the movement anchor.

## Chat commands

Any player can type these. If a lobby leader is set, only that leader's commands are accepted.

| Command | What it does |
| --- | --- |
| `!auto` | Bots run objectives. |
| `!follow` | Bots follow your marine. |
| `!hack` | Toggle faster AI hacking and auto-hack. |
| `!form` | Toggle tight follow formation. |
| `!support` | Toggle medkits, heal beacons, ammo, and flares. |
| `!turrets` | Toggle sentry deploys during waves. |
| `!hazards` | Toggle extra avoidance of mines, gas, mortars, boomers, rangers, and acid. |
| `!voice` | Toggle marine speech and squad chat callouts. |
| `!status` | Print the current settings. |
| `!default` | Restore the challenge defaults. |
| `!help` | Print the command list. |

## Voice and radio

Callouts use `CASW_Marine::Speak`, which queues a response-rules concept from `scripts/talker/chatter_response_rules.txt`. Concepts used here include `CHATTER_FOLLOW_ME`, `CHATTER_HACK_STARTED`, `CHATTER_HACK_FINISHED`, `CHATTER_SEALING_DOOR`, `CHATTER_CUTTING_DOOR`, `CHATTER_BIOMASS`, `CHATTER_EGGS`, `CHATTER_TIME_TO_LEAVE`, `CHATTER_SENTRY`, `CHATTER_AMMO`, `CHATTER_MEDKIT`, `CHATTER_HEALING`, `CHATTER_INFESTED`, `CHATTER_RELOADING`, `CHATTER_WATCH_OUT`, `CHATTER_SELECTION`, and `CHATTER_THANKS`. A shared cooldown keeps the squad from talking over itself. Short chat lines ride along so the order is readable even if a concept has no matching line for that marine.

## What VScript handles, and what it does not

Verified server bindings used by this addon:

- `CASW_Marine`: `IsInhabited`, `OrderMoveTo`, `OrderHackArea`, `OrderUseItem`, `OrderFollowSquadLeader`, `OrderHoldPosition`, `Speak`, `GiveWeapon`, `SwitchWeapon`, `GetInventoryTable`, `GetMarineName`, `GetMarineProfile`, `IsInfested`, `IsElectrifiedArmorActive`
- `CBaseEntity`: `GetHealth`, `GetMaxHealth`, `GetOrigin`, `SetAbsOrigin`, `GetClassname`, `entindex`
- `CBaseCombatWeapon`: `Clip1`, `GetMaxClip1`
- `Entities.FindByClassname`, `NetProps` (`GetPropBool`, `GetPropFloat`, `GetPropEntity`, `HasProp`, `GetTable`), `Convars`, `Director`, `ClientPrint`, `Time`, `GetPlayerFromUserID`, `Vector`
- Challenge hooks: `Update`, `OnMissionStart`, `OnGameplayStart`, `OnGameEvent_player_say`, and the other `OnGameEvent_*` functions listed in `ScriptGameEventListener.cpp`

Engine limits that showed up in the public source:

- Challenge VScript starts with the mission. It does not run in the lobby, so squad fill happens at mission start through `rd_add_bots`, not while you are still picking marines.
- `RosterSelect` only works during briefing. After launch the script cannot add more bots.
- `OrderHackArea` ignores a panel farther than 768 units, so the tech has to walk in first.
- `OrderMoveTo` still uses the game navmesh. Custom maps with broken nodes, scripted elevators, or puzzle rooms can stall a bot. The engine already has `rd_stuck_bot_teleport`. This script also nudges a stuck bot, and teleports only after a longer stall when that toggle is on.
- Escape completion needs every living marine inside the escape trigger. A bot left behind will hold the extract.
- There is no VScript `Reload` call. Empty clips make the bot switch weapons; the marine AI still does the actual reload.
- `asw_objective_survive` and mapper-triggered objectives can need a map-specific input the script cannot see.
- Friendly fire, mortars, and acid are reduced by the existing bot avoidance convars plus a short move-away order. Mortars and acid are not made harmless. The challenge turns friendly fire off: it sets `asw_marine_ff_dmg_base 0` and `asw_marine_ff_dmg_step 0` (marine-to-marine damage scales to 0 on every difficulty), `rd_marine_take_damage_from_ai_grenade 0` (bot grenade launchers), and `asw_sentry_friendly_fire_scale 0` (sentries, already the default). The optional `cfg/super_bots.cfg` helper sets the same four.

## Publishing to Steam Workshop

Checked against `ReactiveDrop/reactivedrop_public_src` and the official packaging guide.

The in-game uploader wants a `.vpk` and a JPEG preview. The preview must be a JPEG no larger than 1 MB. The packaging guide asks for 16:9. This repo already includes `workshop/preview.jpg` at 1280x720.

`addoninfo.txt` inside the VPK still needs `addontitle`, `addonauthor`, and `addondescription`. The game will not load an addon without `addoninfo.txt`. No extra Workshop-only keys are required. The Workshop title and description are typed in the uploader, not taken from `addoninfo.txt`.

The uploader rejects `cfg` files unless the file is `cfg/autoexec_<workshopid>.cfg`. `build-workshop-vpk.ps1` leaves `addon/cfg` out of the VPK for that reason. Local installs can still use `cfg/super_bots.cfg`.

The game adds the **Challenge** tag automatically when the VPK contains `resource/challenges/*.txt`.

### Build the VPK

On Windows, from this folder:

```
powershell -NoProfile -ExecutionPolicy Bypass -File .\build-workshop-vpk.ps1
```

Or double-click `build-workshop-vpk.cmd`. The script finds Steam AppID 563560, then looks for `vpk.exe` in the game `bin` folder (the Hammer / HLMV folder named in the packaging guide). If that tool is missing, install the Alien Swarm: Reactive Drop SDK from Steam, or pass `-VpkExe`. `-InstallPath` is the same game-folder override as the installer. `-StageOnly` writes the staged folder and preview without packing.

Output, gitignored:

- `dist\alien-swarm-super-bots.vpk`
- `dist\preview.jpg`

### Upload a new item

1. Accept the Steam Workshop legal agreement if Steam asks.
2. In Alien Swarm: Reactive Drop, enable the developer console. The checkbox is at the bottom of the keyboard settings.
3. Open **Workshop**, then **Manage**.
4. The first time, the game asks for a console command. Open the console and type `rd_workshop_allow_item_creation 1`.
5. Click **Create New Add-On**.
6. Select the new item, then click **Edit**.
7. Choose `dist\alien-swarm-super-bots.vpk` and `dist\preview.jpg`.
8. Use this title: `Alien Swarm Super Bots`
9. Suggested extra tags: `Bots`, `Coop`. Leave **Challenge** to the game.
10. Description snippet:

```
Fills a four-marine bot squad and can run mission objectives.
Select the Alien Swarm Super Bots challenge, pick at least one marine, and start the mission.
Chat: !auto, !follow, !help
```

11. Click **Publish**. The item starts hidden. Change visibility on the Workshop page after the upload finishes.

Console alternative, from the main menu, not while connected:

```
ugc_create "C:\full\path\dist\alien-swarm-super-bots.vpk" "C:\full\path\dist\preview.jpg" "Alien Swarm Super Bots" "Fills a four-marine bot squad and can run mission objectives." "Bots" "Coop"
```

### Push an update

Rebuild the VPK, then edit the same Workshop item and publish again. Put a short change note in the Change Log box.

Console alternative:

```
ugc_update WORKSHOP_ID "C:\full\path\dist\alien-swarm-super-bots.vpk" "C:\full\path\dist\preview.jpg" "Describe the change"
```

`WORKSHOP_ID` is the number in the Workshop page address after `?id=`. Pass `""` instead of the preview path to keep the current image.

## What was checked here

The public Reactive Drop source was read for the bindings, classnames, challenge layout, `rd_add_bots`, speech concepts, addon search paths, Workshop uploader commands, VPK rules, and preview limits named above. The Squirrel file was compiled with Squirrel 3.2. The PowerShell scripts were parsed. A fake Steam library was used to test install and uninstall path logic. The Workshop preview was checked as a 1280x720 JPEG under 1 MB.

Alien Swarm: Reactive Drop was not installed on this machine, so a live mission was not played. Movement, hacking, welding, and extract still need a Windows or Proton run on a real map.
