# Tribes 2 bot server

A private Tribes 2 dedicated server: CTF, stock AI bots on both teams, and the same settings on Windows and Linux. No game files are stored in this folder. Setup downloads them when you do not already have the game.

Tribes 2 is a Windows game. On Linux the service runs it with Wine.

## What you need to do

On the Windows PC:

1. Run setup once as Administrator. Double-click `windows\setup.cmd` and approve the prompt, or open Terminal (Admin) and run `powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\setup.ps1` from this folder. Type `YES` when it asks you to accept the freeware download and the patch license. The download is about 539 MB. Setup extracts the game into `tribes2-server\game` and applies the patch there. It does not open the setup wizards, and it does not search the rest of the PC. The window stays open until you press a key. If it fails, the message names `%LOCALAPPDATA%\tribes2-server\setup.log`.
2. Save the printed passwords. The admin password is for the in-game console. The game password is what players type to join. They are not shown again.
3. Double-click **Tribes 2 Server** in `tribes2-server\`. Leave that window open while you play.
4. Double-click **Join Tribes 2** to play on this PC. That shortcut starts the client windowed (`-w`) with `-nologin -mod ...`, the Solo/LAN launch. Windowed mode is used so Windows 11 OpenGL can start the game. The client then joins `127.0.0.1` with `-connect` and sends the game password. A friend on the same home network opens Tribes 2 with the Solo/LAN shortcut (or `-nologin`) and connects to your PC's address (for example `192.168.1.20:28000`) with that password. From the console that is `JoinGame("192.168.1.20:28000");`.
5. Optionally, let a friend connect from outside the house. Use Tailscale (or another VPN) so you do not have to open the router. Port forwarding is the other option, described below.

**Stop Tribes 2** in `tribes2-server\` stops the server. Closing the server window does the same.

## Where the game comes from

Sierra and Dynamix released Tribes 2 as freeware in 2004. The TribesNEXT project (https://www.tribesnext.com/) is the community login and master server that replaced the old WON service, and its home page is the canonical download page. Checked on 5 December 2026.

The "Download TRIBES 2 (539mb)" button on that page points at:

- https://depot.tribes2.net/legacy/tribes2gsi.exe

That file is 564721416 bytes. Its MD5 is `93460541ddd3bdff9b30829ba04f2186`, the same checksum the TribesNEXT Linux-server thread has quoted since 2010. Its SHA-256, computed from that download on 5 December 2026, is `fe054cc0263a5a97e54d793a898ce9a471a8a5c76ad9920a64810e614b9ad58d`. Setup refuses the file if either hash does not match. It does not try any other site.

The installer is a Wise Installation System setup (the stub says "Wise Installation Wizard", version 8 style). It includes build 25034, which is the build the patch requires. Wise's own switch `/X directory` extracts the cabinet without the wizard. That extract uses each file's base name, so setup then copies the files into the GameData layout from `config\wise-layout.txt` (the paths in the installer's WiseScript). The folder that contains `Tribes2.exe` and `base` is `tribes2-server\game`. Pass `-InstallPath "D:\Games\Tribes2\GameData"` only if you already have a folder and want setup to patch that one instead.

## The patch

You need a TribesNEXT patch for logins. The home page, on 5 December 2026, still labels **RC2a** as the stable patch and tells you to apply it to play online. It also links a newer preview for modern PCs.

| Patch | What it is | File |
| --- | --- | --- |
| Preview, installed by default | Newest patch. Installer file version **2025.9.22.1**, dated 22 September 2025. The publish post says it is RC2-compatible and that Wine works. | https://www.tribesnext.com/files/TribesNEXT_20250922_preview.exe |
| RC2a, optional | The build the website still calls stable. The file on the site was last modified 25 September 2024. It is not the 2009 binary: the old MD5 no longer matches. | https://www.tribesnext.com/files/TribesNext_rc2a.exe |

Setup installs the preview. Both hashes are checked before the installer runs. The preview SHA-256 is `8ddeffa98416ee82e607b044e39209524f380a9aaf5065d37d9566b49759d86d` (6428104 bytes, MD5 `28c9a242c26e08124553941b6a758d3e`). The RC2a SHA-256 is `1425a61a31b521322766c14ad0f8a17b846405f75a5bcdd631e8d9adfe4bb7d5` (771296 bytes, MD5 `6ab4600aa0ea70861f7fe86fae63cf71`).

The preview asks for a CPU with AVX (roughly 2011 or newer). To install RC2a instead, set `T2_PATCH` to `rc2a` or `stable` before setup. On Linux, RC2a has a long history of needing a replacement Ruby DLL under Wine. The preview is the one this folder uses there for that reason. Use the same patch on the server and on every player's PC.

Publish post for the preview: https://www.tribesnext.com/forum/discussion/4430/preview-qol-fixes-update

## Change maps, bots, and passwords

Edit `config\server.conf` on Windows. On the Linux server the same file is copied to `/opt/tribes2/server/config/server.conf` the first time setup runs. Restart the server after saving.

| What you want | What to change |
| --- | --- |
| Server name | `server_name` |
| Bots | `bot_count` is how many bots are in the match. `20` is ten against ten. They stay when you join. `0` turns bots off. The advanced pack allows up to 63. |
| Room for people | `max_players` includes the bots. It must be higher than `bot_count`. The default `24` leaves four slots for people. |
| Bot skill | `bot_skill` from 0 to 7. `0` is the easiest the game allows. `7` is `0.99`. `5` is the default. The generated prefs spread min and max around that so the lobby is not clones. |
| Bot pack | `bot_pack=advbasebots` downloads Roboto's Advanced Bot Maps for Base. `stock` keeps the original Base bots. |
| Chatter | `bot_chatter=true` lets bots use VGS callouts and taunts. |
| Game type | `mission_type`. `CTF` is the default. Stock bots also have navigation graphs for some DM, Hunters, TeamHunters, and Bounty maps. |
| Maps | `maps`, separated by commas, without `.mis`. The first map is the one the server starts on. The name must match the mission file, including capitals. |
| Match length | `time_limit` in minutes. `0` means the clock does not end the match. The score target is inside each map. |
| Friendly fire | `team_damage`. `0` is off. `1` is full damage to teammates. |
| Passwords | Open `local.env` (Windows: `config\local.env`, Linux: `/opt/tribes2/server/config/local.env`). Change `ADMIN_PASSWORD` or `GAME_PASSWORD`, save, and start the server again. Do not put passwords in `server.conf`. |
| Show the passwords again | Windows: `setup.ps1 -ShowPasswords`. Linux: `sudo ./linux/setup.sh --show-passwords`. |

Admin is in the game, not on a network port. Join the server, open the console (the tilde key), and type `SAD("your-admin-password");` including the quotes and the semicolon. This setup does not enable telnet, and it does not open a TCP port.

The generated prefs set `$Host::BotsEnabled` from `bot_count`, `$Host::BotCount`, and `$Host::TournamentMode = 0`. The dedicated server starts the mission itself, so bots play CTF even if the human stays in Observer. The custom bot profile list has 24 names, enough for the default 20.

The default maps are `Katabatic_AIV`, `Sanctuary_RV`, `RiverDance_AI`, `Minotaur_AI`, `Raindance_AIV`, `Beggars_Run_RI`, and `Tombstone_RI`. Those names belong to the advanced bot pack. Setup downloads that pack from the TribesNEXT attachment, checks SHA-256 `c5d6f2fea23a205c79ab62972196f17f46ece5902c3de321f255c51d473d3f49` (40682210 bytes), and unpacks it into `advbasebots`. Set `bot_pack=stock` and use the original names (`Katabatic`, `Sanctuary`, `RiverDance`, and the rest) if you want the stock Base bots instead.

Stock bots need a `terrains\<name>.nav` graph. Those graphs are inside `base\missions.vl2`, not loose files next to the exe. That archive has 26 of them, including Katabatic and BeggarsRun. `Slapdash` and `ThinIce` are not among them, so they are not in the stock rotation. `RiverDance` has a capital D.

Classic Bots v1.3.699 is a different mod. It needs Classic 1.5.2 and extra map packs, so this folder does not install it. The TribesNEXT attachment is https://www.tribesnext.com/forum/uploads/editor/v2/nabz4nwjc2cg.zip if you want to drop it in yourself.

## Staying off the public server list

`advertise=false` is the default. The generated prefs point `$Host::TN::master` at `master.invalid` (a name that does not resolve) and the startup script replaces `StartHeartbeat` so it does not register the server. The launch command does not include `-online`. Strangers will not find the server in the in-game browser. People who know the address and the game password can still join.

The patch still does its own outbound "what is my address" request. That is not a server listing. The listing request is the heartbeat to `/add/<port>`, and that is the call this setup suppresses.

Set `advertise=true` and restart when you want it listed. The launch command then includes `-online`, the master is `master.tribesnext.com`, and heartbeats go out every 5 minutes. The server has to be reachable on UDP 28000 from the internet before the master will keep it on the list.

The dedicated server keeps the `-dedicated` launch. On some builds `-nologin` is a LAN-only mode, and a Tailscale address is outside a home LAN, so the dedicated server leaves that flag off and suppresses the heartbeat instead. The local **Join Tribes 2** shortcut (in `tribes2-server\`) passes `-w -nologin` because that client is joining `127.0.0.1` on this PC, and windowed mode avoids a Windows 11 OpenGL fullscreen crash. `windows\join-server.ps1` also checks UDP `28000` and auto-starts `start-server.ps1` minimized if the local server is not already running, so you drop straight into the bot match instead of Training. Modern WASD FPS keybinds are kept in `game\base\prefs\MyConfig.cs` and `game\advbasebots\prefs\MyConfig.cs`.

## Linux home server

Copy this folder to the Linux machine. Setup extracts the same Wise cabinet with `/X`, lays out `/opt/tribes2/game`, and applies the patch with NSIS `/S`. It does not search the disk for an old install. Then:

```bash
sudo ./linux/setup.sh
```

Type `YES` at the download prompt. Setup installs curl and Wine if they are missing, creates an unprivileged user named `tribes2`, downloads the same installer and the preview patch, and registers a systemd service. The service runs `Tribes2.exe` under Wine as that user, on a virtual display (`xvfb-run`), never as root. There is no native TribesNEXT server. The TribesNEXT Linux thread says the native Linux build cannot use the patch.

```bash
sudo systemctl status tribes2
sudo systemctl stop tribes2
sudo systemctl start tribes2
journalctl -u tribes2 -e
```

The dedicated-server window is that journal. Re-running setup updates the scripts and does not replace `server.conf` or the passwords.

Wine is a 32-bit Windows loader. If setup says the prefix could not be created, install 32-bit Wine (`sudo dpkg --add-architecture i386` and the `wine32` package on Debian or Ubuntu) and run it again. The preview also wants an AVX CPU.

Edit `/opt/tribes2/server/config/server.conf` and restart the service.

## Firewall

Windows setup adds one inbound rule, scoped to `Tribes2.exe`, for UDP on the game port (28000 with the default). It does not open TCP. It does not open a range. If you change `port` in `server.conf`, run setup again so the rule matches.

On Linux, setup prints the rule and does not change the firewall unless you pass `--apply-firewall`. That flag adds a ufw rule. It does not turn ufw on. Do not enable ufw on a machine you reach over SSH until you know SSH is allowed.

```bash
sudo ./linux/firewall.sh --apply
```

With the default port:

```bash
ufw allow proto udp from any to any port 28000 comment 'Tribes 2 server'
```

The same idea with iptables, without flushing anything already there:

```bash
iptables -A INPUT -p udp --dport 28000 -j ACCEPT
```

The Linux rule is the port, not the program. The server is `wine` on that side, and a rule for every Wine process would be wider than this game.

## Friends from outside the house

The safer way is a VPN. Install [Tailscale](https://tailscale.com/) (or another VPN you already use) on the server PC and on your friend's PC. They join your tailnet, then connect to the server's Tailscale address, for example `100.x.y.z:28000`, with the game password. You do not open the router, and with `advertise=false` the server stays off the public list. The game password still matters: it is what stops other people on the tailnet from walking in.

The preview's connection check treats an address whose first two characters are `10` as a private network when the other side matches. A Tailscale address starts with `100.`, so a friend connecting to the server's Tailscale address from their own Tailscale address passes that check. Connecting to `192.168.x.x` from another `192.168.x.x` machine does too.

Port forwarding is the other option. On the home router, forward UDP **28000** only, to the server PC. Do not forward TCP. Do not forward a telnet port. There isn't one. Your friend connects to your public IP address and port 28000, with the game password. If the game says the connection looks like a man-in-the-middle, the address they typed is not one the server considers its own. Use the Tailscale address, or the public address the server actually has.

## Troubleshooting

- **The server window closes at once.** Read the console text in that window, or `journalctl -u tribes2 -e` on Linux. A mission name that does not match a file is the usual cause. `RiverDance` has a capital D.
- **Bots stand still or never appear.** That map has no navigation graph. Use a name from `server.conf`, or build one with `Tribes2.exe -navBuild MapName CTF` and keep the `.nav` it writes.
- **Nobody can join.** The server window has to stay open. The friend needs the game password and the TribesNEXT patch. A VPN or a forwarded UDP port is required from outside the house.
- **The join shortcut sits on the menu.** Confirm the server window is still open, then open the console and type `JoinGame("127.0.0.1:28000");`. The shortcut starts the client windowed with `-w -nologin -connect` for this local join.
- **The join shortcut closes after the EULA.** Fullscreen OpenGL can exit on Windows 11 before the game saves the EULA choice. The shortcut passes `-w` so the client starts in a window.
- **A friend is told the server is not reasonable.** They reached a different address than the one the server expects. Use the Tailscale address from another Tailscale machine, or the server's real public address.
- **Setup says the checksum failed.** Do not replace the URL with a link from a comment. The hashes above are the files from tribesnext.com and depot.tribes2.net.
- **Linux will not start.** The service user must be able to read the game folder and write the Wine prefix. `journalctl -u tribes2 -e` shows the reason. RC2a under Wine is the build that historically needed a Ruby DLL swap; use the preview unless you set `T2_PATCH=rc2a` on purpose.

## Versions and sources

Checked on 5 December 2026.

| What | Which version | Where |
| --- | --- | --- |
| Freeware game | Installer dated 29 November 2023 on the server, 564721416 bytes, build 25034 inside | https://depot.tribes2.net/legacy/tribes2gsi.exe linked from https://www.tribesnext.com/ |
| Patch this setup installs | Preview **2025.9.22.1** | https://www.tribesnext.com/files/TribesNEXT_20250922_preview.exe |
| Stable patch that was not selected by default | RC2a, file last modified 25 September 2024 | https://www.tribesnext.com/files/TribesNext_rc2a.exe |
| Why the preview is the default | Newest patch, RC2-compatible, and the post says Wine works | https://www.tribesnext.com/forum/discussion/4430/preview-qol-fixes-update |
| Only UDP 28000 is required | TribesNEXT FAQ | https://www.tribesnext.com/ |
| Dedicated server, bots, join password, no master listing with `-nologin` | Community server FAQ. The dedicated server suppresses the heartbeat instead of passing `-nologin`. The local join shortcut passes `-w -nologin -connect` so the client starts windowed in LAN mode and joins this PC | https://www.tribesnext.com/forum/discussion/306/server-setup |
| Heartbeat posts to `/add/<port>` unless the script replaces `StartHeartbeat` | `t2csri/serverList.cs` inside the preview | the preview installer |
| Bots need `terrains/<mission>.nav` | Tribes 2 modding handbook, matching the files named in the freeware installer | https://modding.tribes2wiki.com/05-gameplay-systems/ai-bots.html |
| Linux needs Wine | TribesNEXT Linux server thread | https://www.tribesnext.com/forum/discussion/762/linux-server-setup |
| Admin command | `SAD("password");` in the game console | the same server FAQ |
| Private-address check used for Tailscale | `ipv4_reasonableConnection` in the preview's `t2csri/ipv4.cs` | the preview installer |

## What was run, and what was not

Shellcheck, PSScriptAnalyzer, and the config renderer were run. On this machine, Wise `/X` extracted `tribes2gsi.exe` under Wine without any wizard clicks, and the laid-out `Tribes2.exe` matched SHA-256 `7ad1d40a6aa74a25d089af6bd6f34fcc20a172fd5932ded82c69fca673e7f8f9`. The preview installer was then run as `TribesNEXT_20250922_preview.exe /S /D=C:\t2gd`. It exited 0, wrote `IFC22.dll` and `base\t2csri.vl2`, and left that `Tribes2.exe` hash unchanged. A path with a space was not accepted by `/D=`, so setup maps those folders with `subst` or stages the install under `C:\Windows\Temp`. The 26 bot graphs were listed from `base\missions.vl2`.

`Tribes2.exe` was not started as a server. The Windows firewall rule, the shortcut in `tribes2-server\`s, and the systemd service were not exercised. Windows PowerShell 5.1 itself was not available here. The strict-mode crash on the Uninstall registry keys is avoided because setup no longer reads those keys, and the same `.PSObject.Properties.Name` lookup in the UT99 scripts now uses the property indexer.
