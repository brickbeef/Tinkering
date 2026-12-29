# Urban Terror bot server

Local Urban Terror **4.3.4** dedicated server with bots, for J. Windows only.

## Shortcuts

Both shortcuts live in this folder, `F:\dev\GitRepos\Tinkering\urban-terror-server\`:

| Shortcut | What it does |
| --- | --- |
| `Urban Terror Server (Start-Stop).lnk` | Starts the bot server if it is stopped, or stops it if it is running. |
| `Urban Terror.lnk` | Opens Urban Terror at the **main menu**, with no auto-connect, so video, audio, and controls can be changed. Join the bot server from **Play -> Local**, or open the console with `~` and type `/connect 127.0.0.1:27960`. |

Start the server first, then open the game and join it.

## Setup

Run `windows\setup.cmd` (or `windows\setup.ps1`). It:

1. Downloads the official full game, `UrbanTerror434_full.zip` (about 1.4 GB), from `https://cdn.urbanterror.info/urt/43/releases/zips/UrbanTerror434_full.zip` into `cache\`, and checks the official MD5 `9bf7f0092161391697d24f6b004a6c6b`. A cached copy that already matches is reused.
2. Extracts it into `game\`. The Windows dedicated server is `game\Quake3-UrT-Ded.exe` and the client is `game\Quake3-UrT.exe`. An existing valid install is left alone.
3. Writes the server config and creates the two shortcuts.

`cache\`, `game\`, `runtime\`, and `*.lnk` are gitignored.

## Settings

Edit `config\server.conf`, then restart the server.

| Setting | Default | Meaning |
| --- | --- | --- |
| `SERVER_NAME` | `J Urban Terror Bots` | Name shown in the server list. |
| `SERVER_PORT` | `27960` | UDP port. |
| `MAX_PLAYERS` | `16` | Slots, humans plus bots. |
| `GAME_MODE` | `3` | `0` Free For All, `3` Team Deathmatch, `4` Team Survivor, `6` Capture and Hold, `7` Capture the Flag, `8` Bomb. Names `ffa`, `tdm`, `ts`, `cah`, `ctf`, `bomb` also work. |
| `BOT_MIN_PLAYERS` | `12` | Players the match is kept filled to, humans plus bots. A bot leaves when a person joins and comes back when they leave. |
| `BOT_SKILL` | `4` | `1` easy to `5` hardest. |
| `FRIENDLY_FIRE` | `0` | Always off. The generated config writes `g_friendlyfire 0` regardless. |
| `RANDOM_START_MAP` | `1` | Shuffle the rotation on each start. |
| `LAN_ONLY` | `1` | LAN dedicated server, master-server addresses cleared. |
| `TIME_LIMIT` | `20` | Minutes per map. |
| `MAP_ROTATION` | 34 maps | Comma-separated maps. |

## Bots and maps

Urban Terror bots are officially unsupported, but 4.3.4 still ships them, and most stock maps include a `maps/<map>.aas` navigation file. The rotation only uses maps where both the `.bsp` and the `.aas` are present in the installed pk3 files. Prague and Mandolin are included at the end of the list; the Urban Terror bot notes say bots can get stuck in their spawns.

`bot_enable 1` is set. In testing, the engine's own `bot_minplayers` stopped adding bots at about 7, and bots it added were skill 2. So `bot_minplayers` is left at `0`, and a hidden helper, `windows\bot-keeper.ps1`, adds bots over local rcon with `addbot <name> <skill> <team>` until the match reaches `BOT_MIN_PLAYERS`, at the configured skill. It tops the bots back up after map changes and removes one bot per joining person. It exits when the server stops. Its log is `runtime\bot-keeper.log`.

The generated files are `runtime\server\q3ut4\server.cfg` and `runtime\server\q3ut4\mapcycle.txt`. The server console log is `runtime\server\q3ut4\qconsole.log`, and the game log is `runtime\server\q3ut4\games.log`. The client keeps its own settings in `runtime\client\`.

## Scripts

- `windows\setup.ps1` downloads, installs, renders config, creates shortcuts.
- `windows\start-server.ps1` renders config with a random start map and starts the server minimized, plus the bot helper.
- `windows\stop-server.ps1` stops the bot helper and the server.
- `windows\toggle-server.ps1` starts or stops, used by the server shortcut.
- `windows\launch-client.ps1` opens the main menu, used by the game shortcut.
- `tests\render-config.ps1` checks the rendered config, friendly fire, rotation, bots, shortcuts, and binaries.

## Test

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tests\render-config.ps1
```
