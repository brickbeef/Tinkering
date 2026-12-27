# UT99 team deathmatch server

A private Unreal Tournament (1999, Game of the Year) dedicated server: team deathmatch, bots on both teams, and the same settings on Windows and Linux. No game files are stored in this folder. Setup downloads them when you do not already have the game.

## Quick start

On the Windows PC:

1. Run setup once as Administrator. Double-click `windows\setup.cmd` and approve the prompt, or open Terminal (Admin) and run `powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\setup.ps1` from this folder. Type `YES` when it asks you to accept the Epic Games terms. The download is about 620 MB. The window stays open until you press a key. If setup fails, the message names `%LOCALAPPDATA%\ut99-tdm\setup.log`.
2. Save the printed passwords. The admin password is for controlling the server. The game password is what players type to join. They are not shown again.
3. Double-click **UT99 TDM Server** in `ut99-tdm-server\`. Leave that window open while you play.
4. Double-click **Join UT99 TDM** to play on this PC. A friend on the same home network opens Unreal Tournament, chooses Multiplayer, Open, and enters your PC's address (for example `192.168.1.20:7777`) plus the game password.
5. Optionally, let a friend connect from outside the house. Use Tailscale (or another VPN) so you do not have to open the router. Port forwarding is the other option, described below.

**Stop UT99 TDM** in `ut99-tdm-server\` stops the server. Closing the server window does the same.

## Where the game comes from

Epic Games said in November 2024 that people may link to and play the Unreal Tournament copy on archive.org. OldUnreal, the group that maintains the community patch (linked from [ut99.org](https://ut99.org)), hosts the installers that download that disc:

- https://www.oldunreal.com/downloads/unrealtournament/full-game-installers/
- The archive item is https://archive.org/details/ut-goty. Only `UT_GOTY_CD1.iso` is needed. Disc 2 is optional bonus mods.

**Do not use download links in the reviews on that archive.org page.** The page itself warns that those links are phishing. This setup never uses them. It downloads the disc from OldUnreal's own servers (`files.oldunreal.net`, then `files2` and `files3`). archive.org is only a fallback, and only for `https://archive.org/download/ut-goty/UT_GOTY_CD1.iso`. The file is checked against the size, SHA-256, and MD5 published in OldUnreal's installer source before it is unpacked.

If you already have the game (a GOG or Steam folder, or a previous OldUnreal install), setup uses that folder instead of downloading. On Windows it also checks the usual install locations and the Unreal Tournament registry key. Pass `-InstallPath "D:\Games\UnrealTournament"` to point at a folder yourself.

The Windows full installer `UT_GOTY.exe` does this same disc download and then applies whatever GitHub currently calls the latest patch. As of 4 December 2026 that latest tag is **v469f Release Candidate 7**, which OldUnreal still describes as a release candidate. This setup instead installs the newest release that is not a release candidate. That is **v469e**, published 11 November 2025, whose notes say to install it to play online. To pin a different tag, set the environment variable `UT_PATCH_TAG` before setup (for example `v469e`).

## Change maps, bots, and passwords

Edit `config\server.conf` on Windows. On the Linux server the same file is copied to `/opt/ut99/tdm/config/server.conf` the first time setup runs. Restart the server after saving.

| What you want | What to change |
| --- | --- |
| Server name | `server_name` |
| Bots | `min_players` is the number of humans plus bots. `16` uses the full classic roster. When you join a team, a bot leaves. `0` turns bots off. Keep `max_players` higher than `min_players` so someone can join or spectate. The default `max_players` is 18. |
| Bot skill | `bot_skill` from 0 to 7: Novice, Average, Experienced, Skilled, Adept, Masterful, Inhuman, Godlike. The names are the ones in the v469 `Botpack.int`. `4` is Adept. `bot_skill_spread=true` lets each roster bot sit a bit above or below that. |
| Taunts | `bot_taunts=true` turns on auto-taunts and voice callouts. |
| SmartStockBots | `smart_stock_bots=true` loads the mutator when `SmartStockBots.u` is already in `System`. Setup does not download it. |
| Teams | `balance_teams` and `players_balance_teams` are both on, so bots and people are split across the two teams. |
| Maps | `maps`, separated by commas, without `.unr`. The name must match a file in `Maps`, brackets included, such as `DM-Deck16][`. |
| Start map | `start_map`. `random` is the default and picks from `maps` on each start. Set a map name to always start there. `start-server` also accepts a map argument. |
| Match length | `goal_team_score` (team score), `time_limit` (minutes), `frag_limit` (`0` means no frag limit). |
| Passwords | Open `local.env` (Windows: `config\local.env`, Linux: `/opt/ut99/tdm/config/local.env`). Change `ADMIN_PASSWORD` or `GAME_PASSWORD`, save, and start the server again. Do not put passwords in `server.conf`. |
| Show the passwords again | Windows: `setup.ps1 -ShowPasswords`. Linux: `sudo ./linux/setup.sh --show-passwords`. |

The in-game admin password is the admin password. Join the server, press the chat key, and type `adminlogin` followed by that password. Then `kick playername` and the other usual admin commands work.

## Staying off the public server list

`advertise=false` is the default. The server does not register with the community master servers, so strangers will not find it in the in-game browser. People who know the address and the game password can still join.

Set `advertise=true` and restart when you want it listed. The master-server lines are the ones shipped in the v469e `Default.ini` (`master.333networks.com`, `master.oldunreal.com`, `master.errorist.eu`, and the other hosts in that file). `DoUplink` in the server ini is the switch. It can take about 15 minutes to show up.

## Web admin

Web admin is off. The v469 default is `bEnabled=False`, and the server guide tells you to leave it that way until you need it. The old default login was `admin` / `admin`. This setup never writes that password.

Set `web_admin=true` and restart to turn it on. It listens on TCP port 8080 (change `web_admin_port` if 8080 is taken). The game has no setting to bind that port to one address, so the firewall does it: Windows allows the port only for `ucc.exe` and only from the home network, and the Linux rules below do the same. Do not forward this port on the router. On the server PC, open `http://127.0.0.1:8080/ServerAdmin` and sign in with username `utadmin` and the admin password.

## Linux home server

Copy this folder to the Linux machine, then:

```bash
sudo ./linux/setup.sh
```

Type `YES` at the terms prompt. Setup installs curl, tar, jq, and 7-Zip if they are missing, downloads the same disc and the stable Linux patch, creates an unprivileged user named `ut99`, and registers a systemd service that runs the server as that user (never as root).

```bash
sudo systemctl status ut99-tdm
sudo systemctl stop ut99-tdm
sudo systemctl start ut99-tdm
journalctl -u ut99-tdm -e
```

The game log is also `TDMServer.log` next to `ucc`. On the v469e Linux patch that program is `System64/ucc-bin-amd64`. Later patches moved it to `System/`. The scripts look in both places.

If the machine already has a copy of the game owned by your user, setup keeps that owner and runs the service as that user instead of `ut99`.

Edit `/opt/ut99/tdm/config/server.conf` and restart the service. Re-running setup updates the scripts and does not replace that file or the passwords.

## Firewall

Windows setup adds one inbound rule, scoped to `ucc.exe`, for UDP on the game port, the next two ports, and the LAN query port (7777, 7778, 7779, and 8777 with the default port). It does not open UDP 27900. That port is only used outbound, when the server talks to a master server.

On Linux, setup prints the rules and does not change the firewall unless you pass `--apply-firewall`. That flag adds ufw rules. It does not turn ufw on. Do not enable ufw on a machine you reach over SSH until you know SSH is allowed.

```bash
sudo ./linux/firewall.sh --apply
```

With the default port, the rules you want are:

```bash
ufw allow proto udp from any to any port 7777:7779 comment 'UT99 TDM'
ufw allow proto udp from any to any port 8777 comment 'UT99 TDM LAN query'
```

The same idea with iptables, without flushing anything already there:

```bash
iptables -A INPUT -p udp --dport 7777:7779 -j ACCEPT
iptables -A INPUT -p udp --dport 8777 -j ACCEPT
```

If web admin is on, allow TCP 8080 only from the machine itself and from private addresses (`127.0.0.0/8`, `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`). `linux/firewall.sh` prints those lines too.

## Friends from outside the house

The safer way is a VPN. Install [Tailscale](https://tailscale.com/) (or another VPN you already use) on the server PC and on your friend's PC. They join your tailnet, then connect to the server's Tailscale address, for example `100.x.y.z:7777`, with the game password. You do not open the router, and with `advertise=false` the server stays off the public list. The game password still matters: it is what stops other people on the tailnet from walking in.

Port forwarding is the other option. On the home router, forward UDP **7777, 7778, and 7779** to the server PC. Do not forward 8777 (that is only for the LAN browser), do not forward 27900, and do not forward the web-admin port. Your friend connects to your public IP address and port 7777, with the game password. If everyone's ping climbs, lower `max_client_rate` in `server.conf` before you raise the player count. 10000 bytes per second per player is the default here; the old server guide treats 20000 as the top of the useful range.

## Troubleshooting

- **The server window closes at once.** Open `TDMServer.log` in the `System` folder (or `System64` on the v469e Linux build). A missing map name is the usual cause. The name in `server.conf` must match the file, including `][`.
- **Nobody can join.** The server window has to stay open. The friend needs the game password. On Windows, the firewall rule is for `ucc.exe` only, so the server must be the one setup installed. A VPN or a forwarded UDP port is required from outside the house.
- **Bots are missing.** `min_players` counts you as well. Set it to 16 and you play with 15 bots until someone else joins. A spectator does not replace a bot. The generated ini sets `bTournament=False`, `bRequireReady=False`, and `MaxSpectators=2`, so the match starts without waiting for a ready click.
- **SmartStockBots is not loaded.** The published zip is on ModDB and the UT99.org thread. Both sit behind Cloudflare or a forum login from this setup's downloader, so the file is a manual drop-in. Unpack it into the game folder, confirm `System\SmartStockBots.u` exists, leave `smart_stock_bots=true`, and start the server again.
- **Windows Defender warns about the download.** OldUnreal's signed installers are sometimes flagged. This setup checks the published checksums and stops if the file does not match. Do not replace those URLs with a link from a comment or a review.
- **Setup says the folder is a release candidate.** That happens if `UT_GOTY.exe` already installed the newer candidate. Leave it, or re-run with `-ForceStablePatch` (Windows) or `--force-stable-patch` (Linux) to unpack v469e on top. A fresh download from this setup does not install the candidate.
- **Linux will not start.** The patch needs a 64-bit CPU and glibc 2.19 or newer. The service user must be able to read `/opt/ut99/tdm` and write the game folder. `journalctl -u ut99-tdm -e` shows the reason.
- **Bonus pack 4 did not unpack on Windows.** That pack is a 7-Zip file. Install 7-Zip and run setup again, or ignore it. The maps in `server.conf` are all on disc 1.

## Versions and sources

Checked on 4 December 2026.

| What | Which version | Where |
| --- | --- | --- |
| Stable patch this setup installs | **v469e** (11 November 2025) | https://github.com/OldUnreal/UnrealTournamentPatches/releases/tag/v469e |
| Newer tag that was not selected | v469f Release Candidate 7 (26 November 2026). GitHub does not mark it prerelease, but the release title calls it a release candidate. OldUnreal's own installers follow `releases/latest` and would install it. | https://github.com/OldUnreal/UnrealTournamentPatches/releases |
| How to install the patch | Unpack the zip (Windows) or tar.bz2 (Linux) on top of the game folder. Linux dedicated server binary in v469e is `System64/ucc-bin-amd64`. | https://github.com/OldUnreal/UnrealTournamentPatches/blob/v469e/README.md |
| Disc download | `UT_GOTY_CD1.iso`, 649633792 bytes, SHA-256 `e184984ca88f001c5ddd52035d76cd64e266e26c74975161b5ed72366c74704f`, MD5 `e5127537f44086f5ed36a9d29f992c00` | https://github.com/OldUnreal/FullGameInstallers/blob/master/Linux/install-ut99.sh and https://github.com/OldUnreal/FullGameInstallers/blob/master/Windows/UT_GOTY.nsi |
| Installer page | OldUnreal full-game installers | https://www.oldunreal.com/downloads/unrealtournament/full-game-installers/ |
| Epic's confirmation | "people are free to independently link to and play these versions" (14 November 2024) | https://www.polygon.com/news/479060/unreal-tournament-epic-games-internet-archive-free/ |
| Archive item, including the phishing warning | https://archive.org/details/ut-goty | |
| Dedicated server command line, web admin left off, map list, bots filling to a minimum | OldUnreal server guide | https://www.oldunreal.com/wiki/index.php?title=UnrealTournament_Server_Guide |
| `DoUplink` and the master-server lines | 333networks, and the v469e `Default.ini` inside the Linux patch (`System64/Default.ini`) | https://333networks.com/instructions/ut/s |
| `MinPlayers` is what fills a net game with bots. It is `globalconfig` on `DeathMatchPlus`. Team settings are on `TeamGamePlus`. Bot skill is `Difficulty` on `ChallengeBotInfo` in User.ini. | v469e `System/Botpack.u` and `SystemLocalized/int/Botpack.int` | the v469e Linux tarball |
| Spectator-live match | `bTournament=False`, `bRequireReady=False`, `MaxSpectators=2` | v469 `DeathMatchPlus` and `GameInfo` |
| Web admin has `bEnabled` and `ListenPort` and no bind address. `DoUplink=False` skips the master server. | v469e `UWeb.u` and `IpServer.u` | the same tarball |
| `UseNetMovingBrushTracker` | 469e release notes | https://github.com/OldUnreal/UnrealTournamentPatches/blob/v469e/ReleaseNotes.md |
| UDP 7777-7779, 8777, and TCP 8080 for web admin | PCGamingWiki, matching the v469e default `Listenport=8080` | https://www.pcgamingwiki.com/wiki/Unreal_Tournament |

The Windows zip for v469e is `OldUnreal-UTPatch469e-Windows-x86.zip`. Setup reads the SHA-256 digest from the GitHub release at download time and rejects the file if it does not match. The digest published for that zip on 4 December 2026 is `8c94eb7e990f5480b1fb7bcb1bd15c2512da134dbf01bfa16e7f99f0a8a0ee86`. The Linux amd64 tarball digest checked the same day is `08c806aa3721b1970045aa158ad90051329d982e8a9a3661153900e9ccbf6b0c`.

## What was not run against a real game

The scripts were checked with shellcheck and PSScriptAnalyzer, and the ini renderer was run against the shared templates. The v469e Linux patch was downloaded and its `Default.ini`, `Botpack.u`, and `Botpack.int` were read so the settings match that build. `ucc` itself was not started, because this copy of the project does not include the game, and the Windows firewall, project-folder shortcuts, and systemd service were not exercised on a Windows PC or a second Linux machine.
