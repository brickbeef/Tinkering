# Project Reality: BF2 Local Co-op

A Windows Local Co-op install of Project Reality: Battlefield 2. There is no dedicated server in this folder. Setup downloads or reuses the official standalone installer, starts `PRLauncher.exe`, and can apply reversible bot presets for offline Co-operative play.

No game files are stored in this folder. Setup downloads them.

## What you need

- Windows 10 or newer, with .NET Framework 4.7.2
- About 40 GB free disk space. The official installer is about 13.9 GB and unpacks to about 20-25 GB
- 6 GB RAM required, 8 GB recommended
- PowerShell 5.1, included with Windows 10

The official manual lists those requirements at [set-up.html](https://www.realitymod.com/manual/en/set-up.html).

## What you need to do

On Windows, double-click `setup.cmd`. Type `YES` when it asks. Setup checks free space first and warns if less than 40 GB is free. It does not need Administrator. The window stays open until you press a key. If it fails, the message names `%LOCALAPPDATA%\prbf2-coop\setup.log`.

If you already downloaded the installer, pass that path:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup-prbf2.ps1 -InstallerPath "D:\Downloads\prbf2_1.9.0.0_full.zip"
```

`-InstallerPath` can be the ModDB zip, the unpacked `prbf2_1.9.0.0_full` folder, or `setup.exe`. Pass `-InstallPath "D:\Games\ProjectRealityBF2"` to install somewhere other than `prbf2-coop\game`. Point the official installer at that same folder when it asks.

Then:

1. Double-click **Project Reality BF2** in `prbf2-coop\`. That starts `PRLauncher.exe`. Starting `BF2.exe` or `PRBF2.exe` does not work.
2. On the first launcher screen, choose offline play if you only want Local Co-op. An online PR account is not required for offline play.
3. Hover **PLAY**, choose **Select Profile**, then **Manage Profiles**, and create an **offline profile**.
4. Double-click `configure-coop-bots.cmd`. The default preset is 64 bots, skill 0.85. That also rewrites `mods\pr\settings\maplist.con` so a co-op map is first. Pass `-Map random` or a map name such as `-Map kashan_desert`.
5. Start the launcher again, click **Play**, then pick **Co-operative** and **Create Local**. Add a map and deploy. Create Local still lets you pick the map in the menu. A local or dedicated server starts on the first `maplist.con` entry.

Starter Co-op maps that are easier to learn on: Kashan Desert INF, Lashkar Valley INF, Ramiel INF, and Muttrah City INF or STD.

Before you play online, restore the original files:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\configure-coop-bots.ps1 -RestoreDefaults
```

PR:BF2 verifies files before online play. Modified files still work offline.

## Where the files come from

Checked on 24 December 2026.

The current official standalone release on [realitymod.org/downloads](https://www.realitymod.org/downloads) is **PR:BF2 v1.9.0.0**, released 27 February 2026. The page lists the file name `prbf2_1.9.0.0_full` and a size of 13.89 GB. It does not publish an MD5 or SHA-256 for that installer.

| Source | URL | Notes |
| --- | --- | --- |
| Official torrent | [prbf2_1.9.0.0_full.torrent](https://files.realitymod.org/builds/r190saa/prbf2_1.9.0.0_full.torrent) | 36613 bytes. Payload is `setup.exe` plus `setup-1.bin` through `setup-8.bin`, 14919659500 bytes. |
| HTTPS mirror page | [ModDB v1.9.0.0 installer](https://www.moddb.com/mods/project-reality/downloads/prbf2-v1900-client-installer) | `prbf2_1.9.0.0_full.zip`, 14918392725 bytes. Extract it, then run `setup.exe`. |
| Download Assistant | [PRBF2-Download-Assistant.exe](https://files.realitymod.org/downloadassistant/PRBF2-Download-Assistant.exe) | Official tool named on the downloads page. 36842184 bytes. Uses the torrent protocol. |

Setup downloads the small torrent file and checks its size and SHA-256. If qBittorrent or aria2c is installed, setup can fetch the torrent payload. Otherwise it downloads the official Download Assistant and checks that file's size and SHA-256. If you already have the zip or the unpacked folder, `-InstallerPath` skips the download.

The SHA-256 values used by setup were computed from the official URLs on 24 December 2026, because the downloads page does not publish hashes:

| File | Bytes | SHA-256 |
| --- | --- | --- |
| `prbf2_1.9.0.0_full.torrent` | 36613 | `a06c0751d2a82eb5b9e4d1105747f4e2d1c4410cb86e4db0d00368571a199fd0` |
| `PRBF2-Download-Assistant.exe` | 36842184 | `fa3b3291dd74f3782e105e4889f08a19fef49ed43ae49dd7f479d767db2386f3` |

When the unpacked installer folder is present, setup also checks these sizes from the official torrent:

| File | Bytes |
| --- | --- |
| `setup.exe` | 2131024 |
| `setup-1.bin` | 2097878784 |
| `setup-2.bin` to `setup-7.bin` | 2100000000 each |
| `setup-8.bin` | 218660297 |

## Bot presets

`configure-coop-bots.ps1` edits `mods\pr\ai\AIDefault.ai` and `mods\pr\settings\ServerSettings.con`. If an offline profile already exists, it also edits `Documents\ProjectReality\Profiles\<id>\ServerSettings.con`. Original files are copied to `%LOCALAPPDATA%\prbf2-coop\backups` the first time a preset is applied.

Applying a preset also turns friendly fire off in those `ServerSettings.con` files: `sv.soldierFriendlyFire`, `sv.vehicleFriendlyFire`, `sv.soldierSplashFriendlyFire`, `sv.vehicleSplashFriendlyFire`, and `sv.friendlyFireWithMines` are set to 0 (profile files use the matching `GameServerSettings.set...` names).

| Preset | Total bots | Even teams | `aiSettings.setMaxNBots` | `sv.coopBotCount` | `sv.coopBotRatio` |
| --- | --- | --- | --- | --- | --- |
| `32` | 32 | 16 vs 16 | 32 | 16 | 100 |
| `64` (default) | 64 | 32 vs 32 | 64 | 32 | 100 |
| `90` | 90 | 45 vs 45 | 90 | 45 | 100 |

Team 1 gets `sv.coopBotCount * sv.coopBotRatio / 100` bots. The rest, up to `aiSettings.setMaxNBots`, go to team 2. `sv.coopBotCount` cannot usefully go above 48. The script also sets `aiSettings.overrideMenuSettings 1`, `aiSettings.maxBotsIncludeHumans 0`, and `aiSettings.setBotSkill`.

| What you want | What to pass |
| --- | --- |
| Default match | `-Preset 64` |
| Smaller fight | `-Preset 32` |
| Large battle | `-Preset 90` |
| Bot skill | `-Skill 0.85` (range 0.1 to 1.0). 0.85 writes difficulty 85. The 0.85 to 0.90 range is the sweet spot for sharper firefights. |
| Team split | `-TeamRatio 100` for even teams |
| Human slots | `-MaxPlayers 4` (keep this at 16 or below for Co-op) |
| Longer rounds | `-TicketRatio 150` |
| Respawn wait | `-SpawnTime 20` |
| Start map | `-Map random` (default) picks a co-op map from `maplist.con` and moves it to the front. A concrete map name, or `map layer`, starts on that entry. |
| Play online later | `-RestoreDefaults` |

Example:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\configure-coop-bots.ps1 -Preset 64 -Skill 0.85 -TeamRatio 100
```

Do not change the in-game bot sliders after a preset is applied. `aiSettings.overrideMenuSettings 1` makes the AI file win, and opening the server setup screen can rewrite `ServerSettings.con`.

PR staff currently describe in-game Local Co-op as unsupported on recent builds and recommend a dedicated Co-op server for stability. This folder still follows the official manual path: PR Launcher, offline profile, Co-operative. If a local match crashes, restore defaults and ask on the official support forum.

## What was run, and what was not

The official downloads page, the setup manual, the 1.9.0.0 torrent, and the Download Assistant URL were checked on 24 December 2026. The 13.89 GB installer was not downloaded.

PowerShell parsed the scripts. The mock-game test applied the default 64 preset at skill 0.85, then the 32 preset, kept the first backup, and restored the original `AIDefault.ai` and `ServerSettings.con` files.

Windows PowerShell 5.1 was not available. The graphical installer, the Download Assistant, the shortcut in `prbf2-coop\`, and a live Co-operative match were not run.
