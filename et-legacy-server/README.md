# ET: Legacy bot server

A private Wolfenstein: Enemy Territory server using ET: Legacy: objective maps, Omni-bot players on both teams, and the same settings on Windows and Linux. No game files are stored in this folder. Setup downloads them.

## What you need to do

On the Windows PC:

1. Run setup once as Administrator. Double-click `windows\setup.cmd` and approve the prompt, or open Terminal (Admin) and run `powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\setup.ps1` from this folder. Type `YES` when it asks. The download is about 326 MB. Setup extracts ET: Legacy and the original Enemy Territory pak files into `et-legacy-server\game`. It does not search the rest of the PC. The window stays open until you press a key. If it fails, the message names `%LOCALAPPDATA%\et-legacy-server\setup.log`.
2. Save the printed passwords. The admin password is for rcon in the game console. The game password is what players type to join. They are not shown again.
3. Double-click **ET Legacy Server** in `et-legacy-server\`. Leave that window open. Omni-bot fills the match after the first map loads.
4. Double-click **Join ET Legacy**. The game connects to `127.0.0.1` (or `join_host` in `server.conf`) with the game password. A friend on the same network opens ET: Legacy and connects to this PC's address, for example `192.168.1.20`, with the game password. From the console that is `/connect 192.168.1.20:27960` after setting the password.

**Stop ET Legacy** in `et-legacy-server\` stops the server. Closing the server window does the same.

Pass `-InstallPath "D:\Games\ETLegacy"` only when the game should live somewhere other than `et-legacy-server\game`. That is the only override.

## Where the game comes from

Checked on 23 December 2026.

ET: Legacy is the open-source client and server for Enemy Territory. The latest stable release on [etlegacy.com/download](https://www.etlegacy.com/download) is **2.86.2**, published 11 October 2026, and that page says it is bundled with Omni-bot. Setup uses the zip and tar archives, not the graphical installers. The download page publishes the MD5 and SHA-256 of each file. Setup refuses a file whose size or SHA-256 does not match. It does not try another site.

| File | Bytes | SHA-256 |
| --- | --- | --- |
| [etlegacy-v2.86.2-x86.zip](https://www.etlegacy.com/download/file/791) | 70889062 | `9cb1f33a52042531eb612fb6fb246e1e3162fbab045ee7703ae18eed5ef983e3` |
| [etlegacy-v2.86.2-x86_64.tar.gz](https://www.etlegacy.com/download/file/785) | 92464590 | `7f0d5aa3f630cbe6574592d1f41b2feb5542c5e7decada30f84251b3f8908018` |

Windows uses the Win32 zip. The ET: Legacy download page marks Win32 as Recommended. The Linux service uses the x86_64 archive.

ET: Legacy does not ship the original game data. Splash Damage, the studio that made Enemy Territory, still offers the full game as freeware on [its Enemy Territory page](https://www.splashdamage.com/games/wolfenstein-enemy-territory/). Activision and id Software released the game for free in 2003. ET: Legacy's own install notes and FAQ tell you to download those files from that Splash Damage page. The page links to Splash Damage's CDN:

| File | Bytes | SHA-256 |
| --- | --- | --- |
| [WolfET_2_60b_custom.exe](https://cdn.splashdamage.com/downloads/games/wet/WolfET_2_60b_custom.exe) | 270898013 | `c1f31e3c31712d6d30dc7522b90094ffdf495b21f987e248aabd50a1132f84f7` |
| [et260b.x86_full.zip](https://cdn.splashdamage.com/downloads/games/wet/et260b.x86_full.zip) | 275647724 | `2a8fef8e8558efffcad658bb9a8b12df8740418b3514142350eba3b7641eb3e0` |

Setup copies `pak0.pk3`, `pak1.pk3`, and `pak2.pk3` into `etmain` and checks these SHA-256 values:

| File | SHA-256 |
| --- | --- |
| `pak0.pk3` | `712966b20e06523fe81419516500e499c86b2b4fec823856ddbd333fcb3d26e5` |
| `pak1.pk3` | `5610fd749024405b4425a7ce6397e58187b941d22092ef11d4844b427df53e5d` |
| `pak2.pk3` | `a48ab749a1a12ab4d9137286b1f23d642c29da59845b2bafc8f64e052cf06f3e` |

The Windows and Linux Splash Damage packages contained the same three pak files.

The Windows Enemy Territory file is an NSIS installer. When 7-Zip is installed, setup extracts the pak files with 7-Zip and does not open the installer. Without 7-Zip, setup runs `WolfET_2_60b_custom.exe /S /D=<folder>`. A path with a space is mapped to a drive letter first, because NSIS does not accept quotes on `/D=`.

## Bots

Omni-bot is bundled with ET: Legacy 2.86.2. The dedicated server loads `legacy/omni-bot` and fills the match itself. Join does not have to add bots. An empty server is already populated.

The default is `bot_count=18`. That is Omni-bot's `maxbots`: humans plus bots. On an empty server that is eighteen bots, nine against nine. When a person joins, a bot leaves so the total stays at 18. A spectator is not counted, because Omni-bot `CountSpectators` is 0 and `SleepBots` is 0. `g_doWarmup`, `g_warmup`, `match_minplayers`, and `g_minGameClients` are 0, so the match does not wait for a human. `bot_skill=4` is Omni-bot difficulty 4 (standard). Difficulty runs from 0 to 6. 6 is uber. `bot_moveskill=3` is hard combat movement. `bot_chatter=true` lets bots use voice chat. The generated `et_botnames_ext.gm` gives them classic pub handles, and the class mins keep medics, engineers, and field ops on both teams. The Axis and Allied lists plus the overflow names cover more than 18 bots.

The stock maps in the rotation ship with waypoint files (`legacy/omni-bot/et/nav/<map>.way`). Bots need those. A map without a `.way` file leaves them with nothing to follow.

## Staying off the public server list

`advertise=false` is the default. The generated `home-server.cfg` sets `dedicated 1`, `sv_advert 0`, and an empty `sv_master1`. The server log then says it is not sending heartbeats to the master servers. People who know the address and the game password can still join.

Set `advertise=true` and restart when you want the server listed. The server then sets `dedicated 2`, `sv_advert 1`, and `sv_master1 etmaster.idsoftware.com`. It has to be reachable on UDP 27960 before that is useful.

## Change maps, bots, and passwords

Edit `config\server.conf` on Windows. On the Linux server the same file is copied to `/opt/etlegacy/server/config/server.conf` the first time setup runs. Restart the server after saving.

| What you want | What to change |
| --- | --- |
| Server name | `server_name`. At most 26 characters. |
| Port | `port`. The default is 27960. |
| Room for people | `max_clients` includes the bots. It must be higher than `bot_count`. The default `20` leaves two slots when `bot_count` is 18. |
| Bots | `bot_count` is humans plus bots. `18` is the default. `0` turns bots off. |
| Bot skill | `bot_skill` from 0 to 6. |
| Bot movement | `bot_moveskill` from 0 to 4. |
| Bot chatter | `bot_chatter`. `true` turns voice callouts on. |
| Where Join connects | `join_host`. `127.0.0.1` is this PC. |
| Maps | `maps`, comma-separated names without `.bsp`. These maps need Omni-bot waypoints. |
| Start map | `start_map`. `random` is the default and picks from `maps` on each start. Set a map name to always start there. `start-server` also accepts a map argument. |
| Public listing | `advertise`. `false` stays off the master. `true` registers. |
| Passwords | Open `local.env` (Windows: `config\local.env`, Linux: `/opt/etlegacy/server/config/local.env`). Change `ADMIN_PASSWORD` or `GAME_PASSWORD`, save, and start the server again. Do not put passwords in `server.conf`. |
| Show the passwords again | Windows: `setup.ps1 -ShowPasswords`. Linux: `sudo ./linux/setup.sh --show-passwords`. |

The default rotation is objective mode on oasis, battery, goldrush, radar, railgun, and fueldump.

Admin, once you are in the game, is rcon. Open the console and type `/rconpassword your-admin-password`, then `/rcon status`. There is no separate telnet port.

## Linux home server

Copy this folder to the Linux machine, then:

```bash
sudo ./linux/setup.sh
```

Type `YES` at the download prompt. Setup creates an unprivileged user named `etlegacy`, unpacks the game to `/opt/etlegacy/game`, and registers a systemd service. The service runs `etlded.x86_64` as that user, never as root. ET: Legacy has a native Linux server, so this does not use Wine. The machine needs to be x86_64.

```bash
sudo systemctl status etlegacy
sudo systemctl stop etlegacy
sudo systemctl start etlegacy
journalctl -u etlegacy -e
```

The dedicated-server log is also `/opt/etlegacy/game/home-server/legacy/etconsole.log`. Re-running setup updates the scripts and does not replace `server.conf` or the passwords.

`--install-path /some/folder` uses that folder instead of `/opt/etlegacy/game`.

Edit `/opt/etlegacy/server/config/server.conf` and restart the service. `./linux/join-server.sh` starts the Linux client when you are on that machine.

## Firewall

Windows setup adds one inbound rule, scoped to `etlded.exe`, for UDP on the game port (27960 with the default). It does not open TCP. If you change `port` in `server.conf`, run setup again so the rule matches.

On Linux, setup prints the rule and does not change the firewall unless you pass `--apply-firewall`. That flag adds a ufw rule. It does not turn ufw on. Do not enable ufw on a machine you reach over SSH until you know SSH is allowed.

```bash
sudo ./linux/firewall.sh --apply
```

With the default port:

```bash
ufw allow proto udp from any to any port 27960 comment 'ET Legacy server'
```

The same idea with iptables, without flushing anything already there:

```bash
iptables -A INPUT -p udp --dport 27960 -j ACCEPT
```

The Linux rule is the port, not the program.

## Friends from outside the house

The safer way is a VPN such as Tailscale on the server PC and on your friend's PC. They connect to the server's Tailscale address and the game password. You do not open the router, and with `advertise=false` the server stays off the public list.

Port forwarding is the other option. On the home router, forward UDP **27960** only, to the server PC. Do not forward TCP. Your friend connects to your public address with the game password.

## Troubleshooting

- **The server window closes at once.** Read `home-server\legacy\etconsole.log` in the game folder, or `journalctl -u etlegacy -e` on Linux. Missing `pak0.pk3` is the usual cause.
- **The server starts, but there are no bots.** Read that log for `Omni-bot Loaded Successfully` and `Loaded Waypoints`. A map that is not in `legacy\omni-bot\et\nav` is the usual cause.
- **Join asks for a password.** Use the game password from setup.
- **A friend cannot find the server in the browser.** `advertise=false`. Give them the address and the game password.
- **Setup says the checksum failed.** Do not replace the URL. The hashes above are the official files.

## Versions and sources

Checked on 23 December 2026.

| What | Which version | Where |
| --- | --- | --- |
| Windows client and server | ET: Legacy 2.86.2 Win32 zip | etlegacy.com download file 791 |
| Linux client and server | ET: Legacy 2.86.2 x86_64 tar.gz | etlegacy.com download file 785 |
| Windows game data | Enemy Territory 2.60b NSIS installer | Splash Damage CDN, linked from splashdamage.com |
| Linux game data | Enemy Territory 2.60b zip | the same CDN |
| Game port | UDP 27960 | ET: Legacy `etl_server.cfg` |
| Do not register | `sv_advert 0` | ET: Legacy sample server config and the running server log |
| Omni-bot | bundled 0.93, enabled with `omnibot_enable 1` | ET: Legacy wiki Set up Features, and the 2.86.2 archive |
| Connect with a password | `+set password` then `+connect host:port` | ET console connect |

## What was run, and what was not

The ET: Legacy Windows zip, the Linux x86_64 archive, and both Splash Damage packages were downloaded. Each size and SHA-256 matched the values above. 7-Zip identified the Windows Enemy Territory file as NSIS and extracted the three pak files. The Linux zip was unpacked, and the Makeself installer extracted the same three pak files. Those pak hashes matched each other.

`linux/setup.sh` was run with `--install-path`. It reused the cached archives, unpacked the engine, extracted the pak files, wrote `local.env`, and wrote the systemd unit. systemd was not running on this machine, so the service itself did not start. `linux/start-server.sh` then started `etlded.x86_64` as the `etlegacy` user from the generated `home-server.cfg`. The log said Omni-bot loaded, waypoints loaded, and heartbeats were disabled by `sv_advert`. Ten Omni-bot players entered oasis. `getstatus` reported `omnibot_playing` 10 and `g_needpass` 1. An earlier run of the same dedicated server recorded bot kills.

The Windows zip was downloaded and extracted. It contained `etl.exe`, `etlded.exe`, and Omni-bot. The Windows dedicated server was not started here, and the silent NSIS install was not run.

Windows PowerShell 5.1 was not available. PowerShell 7.4 parsed the scripts and ran the config renderer. The firewall rule, the shortcut in `et-legacy-server\`s, and a graphical client were not exercised.
