# UT2004 bot server

A private Unreal Tournament 2004 dedicated server: Onslaught by default, bots on both teams, and the same settings on Windows and Linux. Space Hulk Invasion and Space Hulk Assault are optional presets on top of that default. No game files are stored in this folder. Setup downloads them.

## What you need to do

On the Windows PC:

1. Install [7-Zip](https://www.7-zip.org) if it is not already there. Setup uses it to unpack the official installer tools and the disc image.
2. Run setup once as Administrator. Double-click `windows\setup.cmd` and approve the prompt, or open Terminal (Admin) and run `powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\setup.ps1` from this folder. Type `YES` when it asks you to accept the Epic Games terms. The disc image is about 2.8 GB. Setup extracts the game into `ut2004-server\game`. It does not search the rest of the PC. The window stays open until you press a key. If setup fails, the message names `%LOCALAPPDATA%\ut2004-server\setup.log`.
3. Save the printed passwords. The admin password is for controlling the server. The game password is what players type to join. They are not shown again.
4. Double-click **UT2004 Server** in `ut2004-server\`. Leave that window open while you play. For a Space Hulk match, double-click **UT2004 Space Hulk Invasion** or **UT2004 Space Hulk Assault** instead.
5. Double-click **Join UT2004** to play on this PC. A friend on the same home network opens Unreal Tournament 2004 and enters your PC's address (for example `192.168.1.20:7777`) plus the game password.

**Stop UT2004** in `ut2004-server\` stops the server. Closing the server window does the same. Re-run setup after an update if the Space Hulk desktop icons are missing.

Pass `-InstallPath "D:\Games\UT2004"` only when the game should live somewhere other than `ut2004-server\game`. That is the only override.

## Where the game comes from

Epic Games gave OldUnreal permission to make Unreal Tournament 2004 available to download for free. OldUnreal hosts installers that download the original ECE disc image from its own file servers:

- https://www.oldunreal.com/downloads/ut2004/full-game-installers/
- https://github.com/OldUnreal/FullGameInstallers/releases

The Windows installer `UT2004.exe` is an NSIS downloader. It has no documented silent flags that skip the graphical pages, so this setup does not run it. It downloads the same disc, unpacks the InstallShield files with the `unshield.exe` that ships inside that official installer, and then applies the OldUnreal patch.

The disc is `UT2004.ISO`, 2995322880 bytes, SHA-256 `43e9182ae20bcbc0f6f4588fee6c1b336c261f1465403118a1973b09b1a22541`, MD5 `4ad34b16d757e0752809eb9bf5fb1fba`. Setup tries `files.oldunreal.net`, then `files2` and `files3`. archive.org is only a fallback, and only for the redump zip of that same disc. The file is checked against those published values before it is unpacked.

The official installer applies whatever GitHub currently calls the latest patch. As of 23 December 2026 that latest tag is **3374-rc3**, which OldUnreal still describes as a release candidate. There is no final 3374 release yet. This setup installs the newest tag that is not a preview. That is **3374-rc3**, published 3 November 2026. To pin a different tag, set the environment variable `UT2004_PATCH_TAG` before setup (for example `3374-rc3`).

## Change maps, bots, and passwords

Edit `config\server.conf` on Windows. On the Linux server the same file is copied to `/opt/ut2004/server/config/server.conf` the first time setup runs. Restart the server after saving.

| What you want | What to change |
| --- | --- |
| Server name | `server_name` |
| Game type | `game_type`: `onslaught`, `ctf`, `assault`, `tdm`, or `invasion`. The default is Onslaught. |
| Space Hulk | `preset`: leave empty for the default match. `space-hulk-invasion` is squad-vs-horde Invasion. `space-hulk-assault` is multi-stage Assault. See below. |
| Bots | `min_players` is the number of humans plus bots. `16` fills a full 8v8. When you join a team, a bot leaves. `0` turns bots off. Keep `max_players` higher than `min_players` so someone can join or spectate. The default `max_players` is 18. |
| Bot skill | `bot_skill` from 0 to 7: Novice, Average, Experienced, Skilled, Adept, Masterful, Inhuman, Godlike. The names are the ones in the 3374 `GUI2K4.int`. `4` is Adept. Target leading unlocks at Adept. |
| Smarter Bots | `smarter_bots`. `true` is the default. Setup downloads Wormbo's package and the server loads `SmarterBots.SmarterBots` when `SmarterBots.u` is present. `false` leaves the stock controller. |
| Maps | Leave `maps` empty to use the built-in rotation for `game_type`. Or set a comma-separated list, without `.ut2`. |
| Start map | `start_map`. `random` is the default and picks from the active rotation on each start. Set a map name to always start there. `start-server` also accepts a map argument. |
| Match length | `time_limit` (minutes). `goal_score` `0` uses the usual default for the game type. |
| Passwords | Open `local.env` (Windows: `config\local.env`, Linux: `/opt/ut2004/server/config/local.env`). Change `ADMIN_PASSWORD` or `GAME_PASSWORD`, save, and start the server again. Do not put passwords in `server.conf`. |
| Show the passwords again | Windows: `setup.ps1 -ShowPasswords`. Linux: `sudo ./linux/setup.sh --show-passwords`. |

Bot voice callouts, team chatter, and auto-taunts are turned on. The 3374 `DefUser.ini` turns voice taunts and auto-taunts off. `TeamVoicePack` reads those flags on the receiving client, where they default to muted. Join writes the unmuted keys into the client's `User.ini` and keeps a one-time backup named `User.ini.ut2004-server.bak`. `HomeUser.ini` is not passed as `userini`, because that file is not a full `User.ini` and would drop binds and video settings.

## Space Hulk presets

The default `server.conf` still starts Onslaught. Space Hulk is two optional presets built on the stock Invasion and Assault game types. They need no extra packages.

| Preset | What it starts |
| --- | --- |
| `space-hulk-invasion` | `SkaarjPack.Invasion` horde waves on dark industrial maps: `DM-Deck17`, `DM-Corrugation`, `DM-Metallurgy`, `DM-Asbestos`, `DM-Rankin`, `DM-Rrajigar`, `DM-IronDeity`. Squad of 8, skill 5, weapons stay, bigger escalating waves. Mutators: Arena minigun, Super Berserk, No Superweapons. |
| `space-hulk-assault` | `UT2k4Assault.ASGameInfo` multi-stage objectives on `AS-MotherShip`, `AS-RobotFactory`, `AS-Convoy`, `AS-FallenCity`, `AS-Junkyard`. Squad of 12, skill 5, 15-minute rounds. Mutators: Super Berserk, No Superweapons. Arena stays off so Assault objectives that need the Link Gun still work. |

Leave `maps` empty to use the preset rotation. A non-empty `maps` list still wins. A preset also fills squad size and skill when those keys are still the stock defaults (`min_players=16`, `max_players=18`, `bot_skill=4`).

Windows setup puts two extra shortcuts in the project folder next to **UT2004 Server**:

- **UT2004 Space Hulk Invasion** runs `windows\start-server.ps1 -Preset space-hulk-invasion`
- **UT2004 Space Hulk Assault** runs `windows\start-server.ps1 -Preset space-hulk-assault`

Leave that server window open, then double-click **Join UT2004**. The same launches from this folder are:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\start-server.ps1 -Preset space-hulk-invasion
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\start-server.ps1 -Preset space-hulk-assault
```

Or set `preset=space-hulk-invasion` in `config\server.conf` and use the **UT2004 Server** shortcut in the project folder as usual.

Linux:

```bash
./linux/start-server.sh --preset space-hulk-invasion
./linux/start-server.sh --preset space-hulk-assault
```

Or set `preset=` in `/opt/ut2004/server/config/server.conf` and restart `ut2004.service`. `--preset` on `start-server.sh` overrides `server.conf` for that launch only.

Invasion is one life per wave. If the whole squad is down, the match is lost. Between waves the squad respawns. Weapons stay on the floor.

### Squad orders

The bot squad answers the stock UT2004 orders. Press **V** for the speech menu, then Orders. Cover Me is the Follow order.

| Order | Speech menu | Console / bind |
| --- | --- | --- |
| Defend | Defend the base | `speech order 0` |
| Hold | Hold this position | `speech order 1` |
| Attack | Assault the base | `speech order 2` |
| Follow / Cover | Cover me | `speech order 3` |
| Freelance | Search and destroy | `speech order 4` |

Example binds, typed in the game console:

```
set input F5 speech order 3
set input F6 speech order 1
set input F7 speech order 0
```

Join does not rewrite those binds. Voice chat, bot taunts, and auto-taunts stay on, so the squad keeps radio chatter.

The dedicated server uses a curated roster: `XGame.TeamRedConfigured`, `XGame.TeamBlueConfigured`, and `XGame.DMRosterConfigured`. The start URL sets `RedTeam`, `BlueTeam`, and `DMTeam` to those classes. Red is Gorge, Brock, Kane, Rae, Frostbite, Outlaw, Drekorig, and Axon. Blue is Malcolm, Jakob, Xan, Tamika, Sapphire, ClanLord, Othello, and Enigma. Deathmatch uses both lists, 16 distinct characters.

`smarter_bots=true` installs Wormbo's Smarter Bots from Unreal Archive. The zip is `SmarterBots.zip`, 19128 bytes, SHA-256 `de33b52726da113dce4344c89ee2b3e9dc7b409acba4a611fd0aae7bee15d06c`. It contains `SmarterBots.u`, `SmarterBots.ucl`, and `SmarterBots.txt`. There is no `.int` file. The dedicated-server actor is `SmarterBots.SmarterBots`. The mutator class in the `.ucl` is `SmarterBots.MutSmartBots`. The package readme's `MutSmarterBots` name is not the class in the archive. If the download fails, setup and start continue with the stock bots.

The in-game admin password is the admin password. Join the server, press the chat key, and type `adminlogin Admin` followed by that password.

## Staying off the public server list

`advertise=false` is the default. The server does not register with the community master servers, so strangers will not find it in the in-game browser. People who know the address and the game password can still join.

Set `advertise=true` and restart when you want it listed. The master-server lines are the ones shipped in the 3374 `Default.ini` (`ut2004master.333networks.com` and the other hosts in that file). `DoUplink` in the server ini is the switch.

## Web admin

Web admin is off. The 3374 default is `bEnabled=False`. This setup never writes the old `Admin` / `Admin` password.

Set `web_admin=true` and restart to turn it on. It listens on TCP port 8080 (change `web_admin_port` if 8080 is taken). The firewall then allows that port only from the home network, and on Windows only for `UCC.exe`. Do not forward this port on the router. On the server PC, open `http://127.0.0.1:8080/ServerAdmin` and sign in with username `Admin` and the admin password.

## Linux home server

Copy this folder to the Linux machine, then:

```bash
sudo ./linux/setup.sh
```

Type `YES` at the terms prompt. Setup installs curl, tar, jq, 7-Zip, and unshield if they are missing, downloads the same disc and the current Linux patch, creates an unprivileged user named `ut2004`, and registers a systemd service that runs the server as that user (never as root).

```bash
sudo systemctl status ut2004
sudo systemctl stop ut2004
sudo systemctl start ut2004
journalctl -u ut2004 -e
```

The game log is also `HomeServer.log` next to `UCC` in the `System` folder. On the 3374 Linux patch that program is `System/UCC`.

`--install-path /some/folder` uses that folder instead of `/opt/ut2004/game`.

Edit `/opt/ut2004/server/config/server.conf` and restart the service. Re-running setup updates the scripts and does not replace that file or the passwords.

## Firewall

Windows setup adds one inbound rule, scoped to `UCC.exe`, for UDP on the game port, the query port, the old GameSpy query port, and the LAN query port (7777, 7778, 7787, and 10777 with the default port). It does not open TCP 28902. That port is only used outbound, when the server talks to a master server.

On Linux, setup prints the rules and does not change the firewall unless you pass `--apply-firewall`. That flag adds ufw rules. It does not turn ufw on. Do not enable ufw on a machine you reach over SSH until you know SSH is allowed.

```bash
sudo ./linux/firewall.sh --apply
```

With the default port, the rules you want are:

```bash
ufw allow proto udp from any to any port 7777 comment 'UT2004'
ufw allow proto udp from any to any port 7778 comment 'UT2004 query'
ufw allow proto udp from any to any port 7787 comment 'UT2004 GameSpy query'
ufw allow proto udp from any to any port 10777 comment 'UT2004 LAN query'
```

The same idea with iptables, without flushing anything already there:

```bash
iptables -A INPUT -p udp --dport 7777 -j ACCEPT
iptables -A INPUT -p udp --dport 7778 -j ACCEPT
iptables -A INPUT -p udp --dport 7787 -j ACCEPT
iptables -A INPUT -p udp --dport 10777 -j ACCEPT
```

If web admin is on, allow TCP 8080 only from the machine itself and from private addresses (`127.0.0.0/8`, `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`). `linux/firewall.sh` prints those lines too.

## Friends from outside the house

The safer way is a VPN. Install [Tailscale](https://tailscale.com/) (or another VPN you already use) on the server PC and on your friend's PC. They join your tailnet, then connect to the server's Tailscale address, for example `100.x.y.z:7777`, with the game password. You do not open the router, and with `advertise=false` the server stays off the public list. The game password still matters: it is what stops other people on the tailnet from walking in.

Port forwarding is the other option. On the home router, forward UDP **7777, 7778, and 7787** to the server PC. Do not forward 10777 (that is only for the LAN browser), do not forward 28902, and do not forward the web-admin port. Your friend connects to your public IP address and port 7777, with the game password.

## Troubleshooting

- **The server window closes at once.** Open `HomeServer.log` in the `System` folder. A missing map name is the usual cause. The name in `server.conf` must match the file. Linux is case-sensitive: the ECE disc uses `CTF-Grassyknoll`, not `CTF-GrassyKnoll`.
- **Nobody can join.** The server window has to stay open. The friend needs the game password. On Windows, the firewall rule is for `UCC.exe` only, so the server must be the one setup installed. A VPN or a forwarded UDP port is required from outside the house.
- **Bots are missing.** `min_players` counts you as well. Set it to 16 and you play with 15 bots until someone else joins. A spectator does not replace a bot. The server also passes `QuickStart=True` so bots start the match before anyone connects. The generated ini sets `bPlayersMustBeReady=False` and `MaxSpectators=2`.
- **Windows setup says 7-Zip is missing.** Install 7-Zip and run setup again.
- **Setup says the checksum failed.** Do not replace the URL. The hashes above are the official files.
- **Linux will not start.** The 3374 patch needs a 64-bit CPU. The service user must be able to read `/opt/ut2004/game` and write the game folder. `journalctl -u ut2004 -e` shows the reason.

## Versions and sources

Checked on 23 December 2026.

| What | Which version | Where |
| --- | --- | --- |
| Patch this setup installs | **3374-rc3** (3 November 2026). GitHub does not mark it prerelease, but the release title calls it a release candidate. There is no final 3374 yet. | https://github.com/OldUnreal/UT2004Patches/releases/tag/3374-rc3 |
| Newer tags that were not selected | 3374 previews 9, 17, and 23. This setup skips preview tags. | https://github.com/OldUnreal/UT2004Patches/releases |
| How to install the patch | Unpack the zip (Windows) or tar.bz2 (Linux) on top of the game folder. Linux dedicated server binary is `System/UCC`. | https://github.com/OldUnreal/UT2004Patches/blob/main/README.md |
| Disc download | `UT2004.ISO`, 2995322880 bytes, SHA-256 `43e9182ae20bcbc0f6f4588fee6c1b336c261f1465403118a1973b09b1a22541`, MD5 `4ad34b16d757e0752809eb9bf5fb1fba` | https://github.com/OldUnreal/FullGameInstallers/blob/master/Linux/src/entrypoints/install-ut2004.sh and https://github.com/OldUnreal/FullGameInstallers/blob/master/Windows/Installer/install.php |
| Windows installer | `UT2004.exe`, 33743368 bytes, SHA-256 `b48126fb32629e050c789269fcd4f25b35295281d6ed85541347edca07c9fc49`. Setup extracts `unshield.exe` from it and does not run the graphical installer. | https://github.com/OldUnreal/FullGameInstallers/releases/tag/windows-game-installers |
| Installer page | OldUnreal full-game installers | https://www.oldunreal.com/downloads/ut2004/full-game-installers/ |
| Epic's permission | OldUnreal was given permission to make UT2004 available for free (February 2026) | https://www.videogameschronicle.com/news/fan-group-makes-unreal-tournament-2004-available-to-play-for-free-and-in-4k-with-epics-permission/ |
| Dedicated server command line, `MinPlayers`, `NumBots`, `QuickStart` | UnrealAdmin | https://wiki.unrealadmin.org/Commandline_Parameters_(UT2004) |
| Onslaught start line | UnrealAdmin server setup | https://wiki.unrealadmin.org/Server_Setup_(UT2004) |
| `DoUplink` and the master-server lines | 3374 `Default.ini` inside the Linux patch | the 3374-rc3 Linux tarball |
| UDP 7777, 7778, 7787, and 10777 | PCGamingWiki, matching the 3374 default `Port=7777`, `QueryPort=7778`, and `LANServerPort=10777` | https://www.pcgamingwiki.com/wiki/Unreal_Tournament_2004 |
| Voice flags on the receiving client | `UnrealGame.TeamVoicePack.ClientInitialize` checks `bNoVoiceMessages`, `bNoVoiceTaunts`, and `bNoAutoTaunts` | UT2004 UnrealScript |
| Configured bot roster | `[XGame.TeamRedConfigured]`, `TeamBlueConfigured`, `DMRosterConfigured`, URL `RedTeam` / `BlueTeam` / `DMTeam` | UnrealAdmin UT2004 server ini reference, `XGame.TeamRedConfigured` |
| Smarter Bots | Wormbo, March 2016. Zip SHA-256 `de33b52726da113dce4344c89ee2b3e9dc7b409acba4a611fd0aae7bee15d06c`. Actor `SmarterBots.SmarterBots`. Mutator `SmarterBots.MutSmartBots`. | https://unrealarchive.org/unreal-tournament-2004/mutators/S/smarter-bots_72c225f9.html |
| Invasion class, waves, and map list | `SkaarjPack.Invasion`, `SkaarjPack.MapListSkaarjInvasion` | UT2004 UnrealScript |
| Assault class | `UT2k4Assault.ASGameInfo` | UnrealAdmin UT2004 server guide |
| Built-in mutators | `XWeapons.MutArena`, `UnrealGame.MutBerserk`, `XWeapons.MutNoSuperWeapon` | https://wiki.unrealadmin.org/Mutator_List_(UT2004) |
| Squad orders | `speech order 0`–`4` | UT2004 speech bindings |

The Windows zip for 3374-rc3 is `OldUnreal-UT2004Patch3374-Windows-d906d39a.zip`. Setup reads the SHA-256 digest from the GitHub release at download time and rejects the file if it does not match. The digest published for that zip on 23 December 2026 is `16bd65fcf736163e1f00fbb9404a492489bea6869d87496dcd15c2fed4d96dd2`. The Linux tarball digest checked the same day is `d79eb45fda3ace2b7a68e6a0b9730b7d6602004b111e0b16f3f7cc28f3111572`.

## What was run, and what was not

The ECE disc image was downloaded from `files.oldunreal.net`. Its size, SHA-256, and MD5 matched the values above. 7-Zip listed the ISO, including `Disk1` through `Disk5`. unshield unpacked `data1.cab`. The extracted `Maps` folder contained `ONS-Torlan.ut2` and the other maps in the default rotations. The 3374-rc3 Windows zip, Linux tarball, and official `UT2004.exe` were downloaded, and each size and SHA-256 matched GitHub.

The Linux patch was unpacked onto the extracted game files. `UCC` started a dedicated Onslaught match on `ONS-Torlan` from the generated `HomeServer.ini`. The log said `DoUplink is False`, `Query Port 7778`, and `START MATCH` after `QuickStart=True`. Bot meshes loaded after the match started. The process listened on UDP 7777, 7778, and 10777.

SmarterBots.zip was downloaded from the Unreal Archive Azure US mirror. Its size and SHA-256 matched the values above. The zip contained `SmarterBots.u`, `SmarterBots.ucl`, and `SmarterBots.txt`. The `.ucl` names the mutator `SmarterBots.MutSmartBots`. The package text names the server actor `SmarterBots.SmarterBots`.

The scripts were checked with shellcheck. PowerShell parsed the scripts and ran the config renderer, including the roster, skill 4, the User.ini unmute and backup, the Smarter Bots actor once `SmarterBots.u` is present, stock Invasion, and both Space Hulk presets. Launch-argument tests covered `--preset` / `-Preset` without starting the game, and checked that Windows setup writes the Space Hulk desktop shortcut lines. Windows PowerShell 5.1 was not available. The Windows dedicated server, firewall rule, live desktop shortcut creation, and graphical client were not exercised. systemd was not running on this machine, so the Linux service itself did not start. A live Invasion or Assault match was not started here. A live match with Smarter Bots was not started here.
