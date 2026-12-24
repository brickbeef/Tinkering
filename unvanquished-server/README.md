# Unvanquished bot server

A private Unvanquished dedicated server: Humans against Aliens, bots on both teams, and the same settings on Windows and Linux. No game files are stored in this folder. Setup downloads them.

## What you need to do

On the Windows PC:

1. Run setup once as Administrator. Double-click `windows\setup.cmd` and approve the prompt, or open Terminal (Admin) and run `powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\setup.ps1` from this folder. Type `YES` when it asks. The download is about 598 MB. Setup extracts the game into `unvanquished-server\game`. It does not search the rest of the PC. The window stays open until you press a key. If it fails, the message names `%LOCALAPPDATA%\unvanquished-server\setup.log`.
2. Save the printed passwords. The admin password is for rcon in the game console. The game password is what players type to join. They are not shown again.
3. Double-click **Unvanquished Server** on the desktop. Leave that window open. Bots fill Humans and Aliens after the first map loads.
4. Double-click **Join Unvanquished**. The game connects to `127.0.0.1` (or `join_host` in `server.conf`) with the game password. A friend on the same network opens Unvanquished and connects to this PC's address, for example `192.168.1.20`, with the game password. From the console that is `/connect 192.168.1.20:27960` after setting the password.

**Stop Unvanquished** on the desktop stops the server. Closing the server window does the same.

Pass `-InstallPath "D:\Games\Unvanquished"` only when the game should live somewhere other than `unvanquished-server\game`. That is the only override.

## Where the game comes from

Checked on 23 December 2026.

Unvanquished is free software. The recommended installer is the launcher on [unvanquished.net/download](https://unvanquished.net/download/). For an automated dedicated-server install this folder uses the official standalone universal zip instead. The wiki page [Universal zip](https://wiki.unvanquished.net/wiki/Universal_zip) names that archive, and [unvanquished.net/download/zip](https://unvanquished.net/download/zip) currently redirects to the 0.56.2 GitHub release. Setup downloads the same file from the official US mirror. The latest stable release is **0.56.2**, published 12 May 2026.

| File | Bytes | SHA-256 | SHA-512 |
| --- | --- | --- | --- |
| [unvanquished_0.56.2.zip](https://dl.unvanquished.net/release/unvanquished_0.56.2.zip) | 626828717 | `81a82712e774a9c11bbe4ad9e34fc6eca0ec92e69a72cb2a9f320fadf5db66ff` | `4d453e2991f433fe49aa0f767c842298dc71691640beb4d905ef9984fb9cdc08078dd037bdb35662800c9546dcf1234453a850f1164ca42e2521474c1fa70830` |

The SHA-512 is the checksum in the official `unvanquished_0.56.2.sha512sum` file. The SHA-256 is the digest GitHub publishes for that release asset. Setup refuses a file whose size, SHA-256, or SHA-512 does not match. It does not try another site.

The universal zip contains engine archives for each platform plus the `pkg` game packages. Windows setup extracts `windows-amd64.zip`. The Linux service extracts `linux-amd64.zip`. Both copies keep `pkg`, including `unvanquished_0.56.2.dpk` (SHA-256 `ffe4c28547c703dd2b457886269e5d98dadc7067befb4b582fd035d4f133b06c`, computed from the official zip on 23 December 2026).

## Bots

Unvanquished ships bots in the dedicated server. `g_bot_defaultFill` fills both Humans and Aliens with that number of bots at the start of a game. The generated map rotation also runs `bot fill` for `humans` and `aliens` on each map, which is the same team fill command the in-game console documents.

The default is `bot_count=4`. That is four bots on each team. When a person joins a team, a filler bot on that team leaves so the team size stays at 4. `bot_skill=6` is this server's default. The game default is 3. Skill runs from 1 to 9.

Skill breakpoints in 0.56.2, from `g_bot_skillset_baseSkills`:

| Skill | What unlocks |
| --- | --- |
| 1 | Training pace. Prefer armor and medkit. |
| 3 | Game default. Alien bots strafe while attacking. |
| 5 | Jumps and pounces, tyrant charge, fast flee, lucifer cannon tricks, barb aim. |
| 6 | This server. Same unlocks as 5, with tighter aim. |
| 7 | Head aim, predictive aim, and safer barbs. Set `bot_skill=7` for a harder match. |
| 9 | Hardest. |

`g_bot_skillset_budgetHumans` is 54 and `g_bot_skillset_budgetAliens` is 68. The game default for both is 0, which keeps every bot on the base skill list. The budget is skill points, and the base skills are paid for first. A budget of 2 or 3 never leaves leftover points, so it does not add variety. These values leave enough at skill 6 for a bot to pick up an extra skill such as fast aim, seeded by that bot's name.

Human bots buy grenades, firebombs, and flamers. In 0.56.2 those three `g_bot_*` switches default to off.

Each map load runs `home-server/config/map/default.cfg`. That file clears the stock bot names and installs at least 12 pub-style handles per team. The custom `home-server/game/bots/default.bt` keeps the stock combat, building, and healing tree, and adds rare team and all-chat lines. Unvanquished has no bot voice pack, so those lines are text chat.

An empty server is already populated. Join does not have to add bots.

## Staying off the public server list

`advertise=false` is the default. The generated `server.cfg` sets `server.private 1`, so the server does not send heartbeats to the master servers. People who know the address and the game password can still join.

`lan_only=true` is also the default. That sets `sv_networkScope 1`, which accepts packets only from this PC and the local network.

Set `advertise=true` and restart when you want the server listed. The server then sets `server.private 0` and `sv_networkScope 2`. It has to be reachable on UDP 27960 before that is useful.

Set `lan_only=false` and leave `advertise=false` when a friend will connect over a VPN. The server stays off the public list and still accepts the VPN address.

## Change maps, bots, and passwords

Edit `config\server.conf` on Windows. On the Linux server the same file is copied to `/opt/unvanquished/server/config/server.conf` the first time setup runs. Restart the server after saving.

| What you want | What to change |
| --- | --- |
| Server name | `server_name`. At most 60 characters. |
| Port | `port`. The default is 27960. |
| Room for people | `max_clients` includes the bots. It must be higher than `bot_count` times two. The default `16` leaves eight slots when `bot_count` is 4. |
| Bots | `bot_count` is bots per team. `4` is the default. `0` turns bots off. |
| Bot skill | `bot_skill` from 1 to 9. The default is 6. Set 7 for head aim and predictive aim. |
| Where Join connects | `join_host`. `127.0.0.1` is this PC. |
| Maps | `maps`, comma-separated names without a version suffix. These maps ship in the 0.56.2 zip. |
| Public listing | `advertise`. `false` stays off the master. `true` registers. |
| LAN packets only | `lan_only`. `true` is the default. `false` accepts VPN and internet packets. |
| Passwords | Open `local.env` (Windows: `config\local.env`, Linux: `/opt/unvanquished/server/config/local.env`). Change `ADMIN_PASSWORD` or `GAME_PASSWORD`, save, and start the server again. Do not put passwords in `server.conf`. |
| Show the passwords again | Windows: `setup.ps1 -ShowPasswords`. Linux: `sudo ./linux/setup.sh --show-passwords`. |

The default rotation is plat23, parpax, yocto, chasm, antares, and vega.

Admin, once you are in the game, is rcon. Open the console and type `/set rcon.client.password your-admin-password`, then `/rcon status`. There is no separate telnet port.

## Linux home server

Copy this folder to the Linux machine, then:

```bash
sudo ./linux/setup.sh
```

Type `YES` at the download prompt. Setup creates an unprivileged user named `unvanquished`, unpacks the game to `/opt/unvanquished/game`, and registers a systemd service. The service runs `daemonded` as that user, never as root. Unvanquished has a native Linux server, so this does not use Wine. The machine needs to be x86_64.

```bash
sudo systemctl status unvanquished
sudo systemctl stop unvanquished
sudo systemctl start unvanquished
journalctl -u unvanquished -e
```

The dedicated-server log is also `/opt/unvanquished/game/home-server/daemon.log`. Re-running setup updates the scripts and does not replace `server.conf` or the passwords.

`--install-path /some/folder` uses that folder instead of `/opt/unvanquished/game`.

Edit `/opt/unvanquished/server/config/server.conf` and restart the service. `./linux/join-server.sh` starts the Linux client when you are on that machine.

## Firewall

Windows setup adds one inbound rule, scoped to `daemonded.exe`, for UDP on the game port (27960 with the default). It does not open TCP. If you change `port` in `server.conf`, run setup again so the rule matches.

On Linux, setup prints the rule and does not change the firewall unless you pass `--apply-firewall`. That flag adds a ufw rule. It does not turn ufw on. Do not enable ufw on a machine you reach over SSH until you know SSH is allowed.

```bash
sudo ./linux/firewall.sh --apply
```

With the default port:

```bash
ufw allow proto udp from any to any port 27960 comment 'Unvanquished server'
```

The same idea with iptables, without flushing anything already there:

```bash
iptables -A INPUT -p udp --dport 27960 -j ACCEPT
```

The Linux rule is the port, not the program.

## Friends from outside the house

The safer way is a VPN such as Tailscale on the server PC and on your friend's PC. Set `lan_only=false` and restart, then they connect to the server's Tailscale address and the game password. You do not open the router, and with `advertise=false` the server stays off the public list.

Port forwarding is the other option. Set `lan_only=false`, then on the home router forward UDP **27960** only, to the server PC. Do not forward TCP. Your friend connects to your public address with the game password.

## Troubleshooting

- **The server window closes at once.** Read `home-server\daemon.log` in the game folder, or `journalctl -u unvanquished -e` on Linux. A missing map package is the usual cause.
- **The server starts, but there are no bots.** Wait for the navigation mesh. The first start of a map can spend a little time generating bot navigation. Read the log for `generating bot navigation meshes`.
- **Join asks for a password.** Use the game password from setup.
- **A friend cannot find the server in the browser.** `advertise=false`. Give them the address and the game password.
- **A friend on a VPN cannot connect.** `lan_only=true` rejects packets that are not from the local network. Set `lan_only=false`.
- **Setup says the checksum failed.** Do not replace the URL. The hashes above are the official files.

## Versions and sources

Checked on 23 December 2026.

| What | Which version | Where |
| --- | --- | --- |
| Universal zip | Unvanquished 0.56.2 | https://dl.unvanquished.net/release/unvanquished_0.56.2.zip |
| Official SHA-512 | `unvanquished_0.56.2.sha512sum` | GitHub release v0.56.2 |
| Windows engine | `windows-amd64.zip` inside the universal zip | the same archive |
| Linux engine | `linux-amd64.zip` inside the universal zip | the same archive |
| Dedicated server binary | `daemonded` / `daemonded.exe` | Unvanquished wiki Server/Running |
| Game port | UDP 27960 | Unvanquished wiki Server/Running |
| Do not register | `server.private 1` | 0.56.2 `dist/configs/config/server.cfg` |
| LAN packets only | `sv_networkScope 1` | the same sample config |
| Fill both teams | `g_bot_defaultFill` | 0.56.2 `src/sgame/sg_bot.cpp` |
| Team fill command | `bot fill <count> humans` and `bot fill <count> aliens` | in-game `bot` help, and the map rotation mapstart block |
| Bot skill | 1 to 9, game default 3, this server 6 | 0.56.2 `g_bot_defaultSkill` |
| Skill variety budget | `g_bot_skillset_budgetHumans` / `Aliens`, game default 0 | 0.56.2 `src/sgame/sg_bot_skilltree.cpp` |
| Human bot grenade, firebomb, flamer | game default off | 0.56.2 `src/sgame/sg_main.cpp` |
| Per-map config | `config/map/default.cfg` | 0.56.2 `G_MapConfigs`, `g_mapConfigs` default `map` |
| Behavior tree | `bots/default.bt`, loaded from homepath game dir first | 0.56.2 `ReadBehaviorTree` and `BG_FOpenGameOrPakPath` |
| Bot chat | `action say("msg", SAY_TEAM)` | 0.56.2 `BotActionSay` |
| Join with a password | `-set password` then `+connect host:port` | Unvanquished 0.55 RC notes, client `password` cvar |
| Server join password | `g_password` | 0.56.2 `src/sgame/sg_main.cpp` |

## What was run, and what was not

The official universal zip was downloaded from `dl.unvanquished.net`. Its size, SHA-256, and SHA-512 matched the values above. The Linux engine archive and `pkg` were extracted. `linux/setup.sh` was run with `--install-path`. It reused the cached archive, unpacked the engine, wrote `local.env`, and wrote the systemd unit. systemd was not running on this machine, so the service itself did not start. `linux/start-server.sh` then started `daemonded` as the `unvanquished` user from the generated `server.cfg`. The server listened on UDP 27960, required a password (`g_needpass 1`), generated navigation meshes for plat23, and filled both teams: four bots switched to Aliens and four bots switched to Humans. `getstatus` listed those eight bots. The log did not send a master-server heartbeat.

The Windows engine archive was listed from the same zip and contained `daemon.exe` and `daemonded.exe`. The Windows dedicated server was not started here.

The 0.56.2 sources for the skill tree, weapon cvars, map configs, and behavior-tree loader were read from the v0.56.2 tag. The custom `default.bt` keeps the stock tree and adds the chatter branch. PowerShell ran the config renderer, which writes skill 6, the skillset budgets, the weapon switches, `map/default.cfg`, and `bots/default.bt`.

Windows PowerShell 5.1 was not available. The firewall rule, the desktop shortcuts, and a graphical client were not exercised. A live match with the new chatter tree was not started on this machine.
