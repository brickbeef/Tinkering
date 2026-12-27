# Sauerbraten bot server

A private Cube 2: Sauerbraten dedicated server: a small map rotation, bots for the people who join, and the same settings on Windows and Linux. No game files are stored in this folder. Setup downloads them.

## What you need to do

On the Windows PC:

1. Run setup once as Administrator. Double-click `windows\setup.cmd` and approve the prompt, or open Terminal (Admin) and run `powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\setup.ps1` from this folder. Type `YES` when it asks. The download is about 926 MB. Setup extracts the game into `sauerbraten-server\game`. It does not search the rest of the PC. The window stays open until you press a key. If it fails, the message names `%LOCALAPPDATA%\sauerbraten-server\setup.log`.
2. Save the printed passwords. The admin password is for `/setmaster` in the game console. The game password is what players type to join. They are not shown again.
3. Double-click **Sauerbraten Server** in `sauerbraten-server\`. Leave that window open.
4. Double-click **Join Sauerbraten**. The game connects to `127.0.0.1` (or `join_host` in `server.conf`) and adds the bots a couple of seconds after the map loads. A friend on the same network opens Sauerbraten and connects to this PC's address, for example `192.168.1.20`, with the game password.

**Stop Sauerbraten** in `sauerbraten-server\` stops the server. Closing the server window does the same.

Pass `-InstallPath "D:\Games\Sauerbraten"` only when the game should live somewhere other than `sauerbraten-server\game`. That is the only override.

## Where the game comes from

The official files are on SourceForge, in the `sauerbraten/2020_11_29` folder. Checked on 7 December 2026. That folder is still the latest stable release. The Windows installer is the 21 December 2020 build. The Linux archive is the 29 December 2020 build, which is the newer Linux file in the same folder.

| File | Bytes | SHA-256 |
| --- | --- | --- |
| [sauerbraten_2020_12_21_windows.exe](https://downloads.sourceforge.net/project/sauerbraten/sauerbraten/2020_11_29/sauerbraten_2020_12_21_windows.exe) | 970690807 | `89842b3fe5cf591b761b84948e97e3a68e2fa451f5a0afb102a9347efca0a41e` |
| [sauerbraten_2020_12_29_linux.tar.bz2](https://downloads.sourceforge.net/project/sauerbraten/sauerbraten/2020_11_29/sauerbraten_2020_12_29_linux.tar.bz2) | 985823440 | `cdba7c4a47cefd30d0afdd6a912199a1384319cf1619923cb7189e72e468be70` |

Setup refuses a file whose size or SHA-256 does not match. It does not try another site.

The Windows file is an NSIS installer. When 7-Zip is installed, setup extracts it with 7-Zip and does not open the installer. Without 7-Zip, setup runs `installer.exe /S /D=<folder>`. A path with a space is mapped to a drive letter first, because NSIS does not accept quotes on `/D=`.

## Bots

Sauerbraten bots are not simulated by the dedicated server on its own. The server assigns each bot to a connected human, and that person's game runs the bot. The engine does three things that matter here, all in the 2020 source (`src/fpsgame/aiman.h` and `server.cpp`):

- `checkai()` deletes every bot while no human is connected.
- `changemap()` deletes every bot at the start of a map, which includes the first map.
- `addbot` is a client command. The server only accepts it from a master, an admin, or the local player on a listen server. A dedicated server has no local player.

So an empty server looks empty. That is the engine, not a failed start. Bots show up when a human is in the map and that human's client sends `addbot`.

The Join shortcut is what sends them. It writes `home-join.cfg` next to the game and launches the client with `-x"exec home-join.cfg"`. That file defines `mapstart`, which the client runs after each map loads (`fps.cpp` calls `execident("mapstart")`). `mapstart` waits a moment, claims admin with `/setmaster` and the admin password, then sends one `addbot` per `bot_count`. The wait is there so the claim is accepted before the bots are requested. Admin is used because a spectator cannot claim ordinary master, and admin can add bots even when someone else already holds master. `serverbotlimit` is set to the same count so a normal master cannot add more than that.

The default is 16 bots with skills spread from 75 to 95. Skill runs from 1 to 101. 101 is the hardest the engine allows. Each bot gets a different skill in that range, so a match has top fraggers and mid-pack players. `botbalance 1` keeps the teams even. `max_clients` counts humans only, so 18 human slots still leave room to spectate a 16-bot match. The stock maps in the rotation ship with waypoint files (`packages/base/<map>.wpt`). Bots need those. A map without a `.wpt` leaves them with nothing to follow.

A spectator still counts as a connected human. Join claims admin, which a spectator is allowed to do, then adds the 16 bots. The bots keep fighting while you watch. An empty dedicated server still has no bots, because this engine deletes them when nobody is connected.

After a map change the server deletes the bots again, and `mapstart` adds them again. When the last human leaves, the server deletes them until the next person joins with a client that adds them. A friend who connects with an ordinary client, without this `home-join.cfg`, can open the console and type `/setmaster your-admin-password` and then `/addbot 85` once per bot.

## Staying off the public server list

`advertise=false` is the default. The generated `server-init.cfg` sets `updatemaster 0`. That is the switch in the engine (`updatemasterserver()` returns without registering when it is 0). The server does not send `regserv` to the master.

`publicserver 0` is a different setting. It means a player on this server may claim master with `setmaster 1`, and private mastermodes are allowed. It does not register the server, and it does not hide it. Registration is only `updatemaster`.

Set `advertise=true` and restart when you want the server listed. The server then sets `updatemaster 1` and registers with the master. It has to be reachable on the UDP ports below before that is useful.

## Change maps, bots, and passwords

Edit `config\server.conf` on Windows. On the Linux server the same file is copied to `/opt/sauerbraten/server/config/server.conf` the first time setup runs. Restart the server after saving.

| What you want | What to change |
| --- | --- |
| Server name | `server_name` |
| Port | `port`. The info port is the next number. The default pair is 28785 and 28786. |
| Humans | `max_clients`. Bots do not use these slots. The default is 18. |
| Bots | `bot_count`. `0` turns them off. `16` is the default. The engine allows at most 32. |
| Bot skill | `bot_skill_min` and `bot_skill_max`, each from 1 to 101. The default spread is 75 to 95. `bot_skill` is the middle of that range. |
| Team balance | `bot_balance`. `1` moves bots to keep teams even. |
| Master bot cap | `server_bot_limit`. The default `16` matches `bot_count`. |
| Where Join connects | `join_host`. `127.0.0.1` is this PC. |
| Maps | `rotation`, comma-separated `mode:map`. Modes are `ffa`, `instagib`, `capture`, and `ctf`. |
| Start map | `start_map`. `random` is the default and picks from `rotation` on each start. Set a map name or `mode:map` to always start there. `start-server` also accepts a map argument. |
| Public listing | `advertise`. `false` stays off the master. `true` registers. |
| Passwords | Open `local.env` (Windows: `config\local.env`, Linux: `/opt/sauerbraten/server/config/local.env`). Change `ADMIN_PASSWORD` or `GAME_PASSWORD`, save, and start the server again. Do not put passwords in `server.conf`. |
| Show the passwords again | Windows: `setup.ps1 -ShowPasswords`. Linux: `sudo ./linux/setup.sh --show-passwords`. |

Matches last 10 minutes. That limit is set in the engine when a map starts. This folder does not pretend there is a separate time setting.

The default rotation is free-for-all on complex, academy, and metl2, instagib on turbine, capture on dust2, and CTF on dust2. Those stock maps ship with waypoints. Each start picks a random entry from that rotation unless `start_map` or a start-server map argument names one, then sets that mode and map. `lockmaprotation 1` means a map outside that list needs a master to vote it in. Add another `mode:map` only when `packages/base/<map>.wpt` is there.

Admin, once you are in the game, is `/setmaster your-admin-password` in the console (press T, then the slash). There is no telnet port.

## Linux home server

Copy this folder to the Linux machine, then:

```bash
sudo ./linux/setup.sh
```

Type `YES` at the download prompt. Setup creates an unprivileged user named `sauerbraten`, unpacks the game to `/opt/sauerbraten/game`, and registers a systemd service. The service runs `bin_unix/linux_64_server` as that user, never as root. Sauerbraten has a native Linux server, so this does not use Wine.

```bash
sudo systemctl status sauerbraten
sudo systemctl stop sauerbraten
sudo systemctl start sauerbraten
journalctl -u sauerbraten -e
```

The dedicated-server log is also `/opt/sauerbraten/game/server-log.txt`. Re-running setup updates the scripts and does not replace `server.conf` or the passwords.

`--install-path /some/folder` uses that folder instead of `/opt/sauerbraten/game`.

Edit `/opt/sauerbraten/server/config/server.conf` and restart the service. `./linux/join-server.sh` starts the Linux client when you are on that machine.

## Firewall

Windows setup adds one inbound rule, scoped to `sauerbraten.exe`, for UDP on the game port and the next port (28785 and 28786 with the default). It does not open TCP. It does not open UDP 28784, which is only the in-game LAN browser. Join does not need it, because it connects to the game port directly. If you change `port` in `server.conf`, run setup again so the rule matches.

On Linux, setup prints the rule and does not change the firewall unless you pass `--apply-firewall`. That flag adds a ufw rule. It does not turn ufw on. Do not enable ufw on a machine you reach over SSH until you know SSH is allowed.

```bash
sudo ./linux/firewall.sh --apply
```

With the default ports:

```bash
ufw allow proto udp from any to any port 28785:28786 comment 'Sauerbraten server'
```

The same idea with iptables, without flushing anything already there:

```bash
iptables -A INPUT -p udp --dport 28785:28786 -j ACCEPT
```

The Linux rule is the port, not the program.

## Friends from outside the house

The safer way is a VPN such as Tailscale on the server PC and on your friend's PC. They connect to the server's Tailscale address and the game password. You do not open the router, and with `advertise=false` the server stays off the public list.

Port forwarding is the other option. On the home router, forward UDP **28785** and **28786** only, to the server PC. Do not forward TCP. Your friend connects to your public address with the game password.

## Troubleshooting

- **The server window closes at once.** Read `server-log.txt` in the game folder, or `journalctl -u sauerbraten -e` on Linux. A map name that is not in `packages/base` is the usual cause.
- **Nobody is in the server, and there are no bots.** That is how this engine works. Bots are added by the player who joins. Use Join Sauerbraten.
- **Join gets in, but there are still no bots.** Wait a couple of seconds after the map loads. If they still do not appear, open the console and type `/setmaster` with the admin password, then `/addbot 85`.
- **A friend cannot find the server in the browser.** `advertise=false` and UDP 28784 is not opened. Give them the address and the game password.
- **Setup says the checksum failed.** Do not replace the URL. The hashes above are the SourceForge files.

## Versions and sources

Checked on 7 December 2026.

| What | Which version | Where |
| --- | --- | --- |
| Windows game and server | 21 December 2020 NSIS installer | SourceForge `sauerbraten/2020_11_29` |
| Linux game and server | 29 December 2020 tar.bz2 | the same folder |
| Game port and info port | UDP 28785 and 28786 | `docs/config.html` in the release, and `SAUERBRATEN_SERVER_PORT` / `SAUERBRATEN_SERVINFO_PORT` in `src/fpsgame/game.h` |
| LAN browser port, not opened | UDP 28784 | `SAUERBRATEN_LANINFO_PORT` in that header |
| Do not register | `updatemaster 0` | `docs/config.html` and `updatemasterserver()` in `src/engine/server.cpp` |
| Bots need a connected human | `checkai`, `clearai`, `reqadd` | `src/fpsgame/aiman.h` |
| Client hook after a map loads | `mapstart` | `execident("mapstart")` in `src/fpsgame/fps.cpp` |
| Connect with a password | `connect host port password` | `docs/game.html` |

## What was run, and what was not

Shellcheck and the config renderer were run. The Linux archive was unpacked and `linux_64_server` was started from the generated `server-init.cfg`. The log said `dedicated server started, waiting for clients...` and did not look up a master server. While it was up it was listening on UDP 28784, 28785, and 28786. 28784 is the LAN browser port. The firewall scripts do not open it.

The Windows installer was downloaded and its SHA-256 checked. 7-Zip identified it as NSIS and extracted `server.bat`. The full Windows tree was not unpacked here, and the silent NSIS install was not run.

Windows PowerShell 5.1 was not available. PowerShell 7.7 parsed the scripts and ran the config renderer. The firewall rule, the shortcut in `sauerbraten-server\`s, the systemd service, and a graphical client were not exercised, so bots were not watched spawning in a match. The bot steps above are from the 2020 source and from the generated `home-join.cfg`.
