# Xonotic bot server

A private Xonotic dedicated server: team deathmatch, capture the flag, and Instagib on a classic map rotation, bots that fill an empty match, and the same settings on Windows and Linux. No game files are stored in this folder. Setup downloads them.

## What you need to do

On the Windows PC:

1. Run setup once as Administrator. Double-click `windows\setup.cmd` and approve the prompt, or open Terminal (Admin) and run `powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\setup.ps1` from this folder. Type `YES` when it asks. The download is about 1182 MB. Setup extracts the game into `xonotic-server\game`. It does not search the rest of the PC. The window stays open until you press a key. If it fails, the message names `%LOCALAPPDATA%\xonotic-server\setup.log`.
2. Save the printed password. The admin password is for rcon in the game console. Xonotic has no join password. It is not shown again.
3. Double-click **Xonotic Server** in `xonotic-server\`. Leave that window open. Bots fill the match after the first map loads.
4. Double-click **Join Xonotic**. The game connects to `127.0.0.1` (or `join_host` in `server.conf`). A friend on the same network opens Xonotic and connects to this PC's address, for example `192.168.1.20`. From the console that is `connect 192.168.1.20:26000`.

**Stop Xonotic** in `xonotic-server\` stops the server. Closing the server window does the same.

Pass `-InstallPath "D:\Games\Xonotic"` only when the game should live somewhere other than `xonotic-server\game`. That is the only override.

## Where the game comes from

Checked on 23 December 2026.

Xonotic is free software. The latest stable standalone release on [xonotic.org/download](https://xonotic.org/download/) is **0.8.6**, published 20 June 2023. That page still lists 0.8.6 as the current download, and it warns that versions older than 0.8.6 should not be used to join online servers. The zip needs no installer. The same archive holds the Windows and Linux client and dedicated server. Setup uses that zip, not an autobuild.

| File | Bytes | SHA-512 | SHA-256 |
| --- | --- | --- | --- |
| [xonotic-0.8.6.zip](https://dl.xonotic.org/xonotic-0.8.6.zip) | 1238439495 | `cb39879e96f19abb2877588c2d50c5d3e64dd68153bec3dd1bebedf4d765e506afa419c28381d7005aed664cb1a042571c132b5b319e4308cab67745d996c2a6` | `50850f8d800e7499722f6ea61e478e96464a375494b5a24da93aa0598cbe964d` |

The SHA-512 is the checksum published at [xonotic-0.8.6.sha512](https://dl.xonotic.org/xonotic-0.8.6.sha512). The SHA-256 was computed from that same file. Setup refuses a file whose size, SHA-512, or SHA-256 does not match. It does not try another site.

## Bots

Xonotic's dedicated server fills the match itself. Join does not have to add bots. An empty server is already populated, because the generated `server.cfg` sets `bot_join_empty 1`.

The default is `bot_count=16`. In team modes that is `minplayers_per_team 8`: eight against eight on an empty server. In Instagib it is `minplayers 16`. When a person joins, a bot leaves so the total stays at 16. A spectator does not replace a bot. `bot_join_empty 1` keeps bots spawning and fighting with 0 active human players. `bot_skill=10` is this server's default. The 0.8.6 default is 8. Skill runs from 0 to 100 for ordinary bots. Skill 10 is above `bot_ai_bunnyhop_skilloffset` 7, so the bots bunny-hop. `skill_auto=false` keeps that skill steady. Set `skill_auto=true` if you want the server to raise or lower skill to match the best human on the map.

The server loads `home-server/data/bots-live-lobby.txt` through `bot_config_file`. That file is a 0.8.6 `bots.txt`: tab-separated name, model, skin, shirt, pants, team, and 12 personality offsets. It has 20 pub-style handles and distinct playstyles, including rushers, rail snipers, rocket jugglers, and dodgers. `bot_prefix` is empty, so the names do not carry the stock `[BOT]` tag. Set `bot_prefix=[BOT]` to put the tag back. `sv_taunt 1` and `sv_autotaunt 1` keep post-frag voice taunts on. Friendly fire is off: the generated config sets `g_friendlyfire 0` (the 0.8.6 default is 0.5, applied as virtual damage only).

The stock maps in the rotation ship with waypoint files (`maps/<map>.waypoints` in the map pack). Bots need those. A map without waypoints is skipped when `g_maplist_check_waypoints` is 1.

## Staying off the public server list

`advertise=false` is the default. The generated `server.cfg` sets `sv_public 0`. That is the switch in the engine: 1 advertises the server on the master servers, 0 allows direct queries only. People who know the address can still join. The generated config also leaves `g_playerstats_gamereport_uri` and `sv_weaponstats_file` empty, so this home server does not send match stats.

Set `advertise=true` and restart when you want the server listed. The server then sets `sv_public 1`. It has to be reachable on UDP 26000 before that is useful.

Xonotic 0.8.6 has no join password. Keep `advertise=false`, and use a VPN if someone outside the house should play.

## Change maps, bots, and passwords

Edit `config\server.conf` on Windows. On the Linux server the same file is copied to `/opt/xonotic/server/config/server.conf` the first time setup runs. Restart the server after saving.

| What you want | What to change |
| --- | --- |
| Server name | `server_name`. At most 64 characters. |
| Port | `port`. The default is 26000. |
| Room for people | `max_clients` includes the bots. It must be higher than `bot_count`. The default `18` leaves two slots when `bot_count` is 16. |
| Bots | `bot_count` is humans plus bots. `16` is the default. `0` turns bots off. |
| Bot skill | `bot_skill` from 0 to 100. The default is 10. |
| Skill that follows the players | `skill_auto`. `false` is the default. |
| Bot name prefix | `bot_prefix`. Empty is the default. Set `[BOT]` for the stock tag. |
| Where Join connects | `join_host`. `127.0.0.1` is this PC. |
| Maps | `rotation`, comma-separated `mode:map`. Modes are `tdm`, `ctf`, and `instagib`. These maps need waypoints. |
| Start map | `start_map`. `random` is the default and picks from `rotation` on each start. Set a map name or `mode:map` to always start there. `start-server` also accepts a map argument. |
| Public listing | `advertise`. `false` stays off the master. `true` registers. |
| Password | Open `local.env` (Windows: `config\local.env`, Linux: `/opt/xonotic/server/config/local.env`). Change `ADMIN_PASSWORD`, save, and start the server again. Do not put the password in `server.conf`. |
| Show the password again | Windows: `setup.ps1 -ShowPasswords`. Linux: `sudo ./linux/setup.sh --show-passwords`. |

Matches last 15 minutes. Map voting and gametype voting are off, so a match filled with bots still advances. After each match the server sets the next mode and map.

The default rotation is team deathmatch on stormkeep, afterslime, and erbium, CTF on dance, courtfun, and go, Instagib on solarium and glowplant, CTF on runningmanctf, and team deathmatch on implosion.

Admin, once you are in the game, is rcon. Open the console and type `rcon_password` followed by the admin password, then `rcon status`. There is no separate telnet port.

## Linux home server

Copy this folder to the Linux machine, then:

```bash
sudo ./linux/setup.sh
```

Type `YES` at the download prompt. Setup creates an unprivileged user named `xonotic`, unpacks the game to `/opt/xonotic/game`, and registers a systemd service. The service runs `xonotic-linux64-dedicated` as that user, never as root. Xonotic has a native Linux server, so this does not use Wine. The machine needs to be x86_64.

```bash
sudo systemctl status xonotic
sudo systemctl stop xonotic
sudo systemctl start xonotic
journalctl -u xonotic -e
```

The dedicated-server log is also `/opt/xonotic/game/home-server/data/server.log`. Re-running setup updates the scripts and does not replace `server.conf` or the password.

`--install-path /some/folder` uses that folder instead of `/opt/xonotic/game`.

Edit `/opt/xonotic/server/config/server.conf` and restart the service. `./linux/join-server.sh` starts the Linux client when you are on that machine.

## Firewall

Windows setup adds one inbound rule, scoped to `xonotic-dedicated.exe`, for UDP on the game port (26000 with the default). It does not open TCP. If you change `port` in `server.conf`, run setup again so the rule matches.

On Linux, setup prints the rule and does not change the firewall unless you pass `--apply-firewall`. That flag adds a ufw rule. It does not turn ufw on. Do not enable ufw on a machine you reach over SSH until you know SSH is allowed.

```bash
sudo ./linux/firewall.sh --apply
```

With the default port:

```bash
ufw allow proto udp from any to any port 26000 comment 'Xonotic server'
```

The same idea with iptables, without flushing anything already there:

```bash
iptables -A INPUT -p udp --dport 26000 -j ACCEPT
```

The Linux rule is the port, not the program.

## Friends from outside the house

The safer way is a VPN such as Tailscale on the server PC and on your friend's PC. They connect to the server's Tailscale address. You do not open the router, and with `advertise=false` the server stays off the public list. Xonotic has no join password, so the VPN is what keeps strangers out.

Port forwarding is the other option. On the home router, forward UDP **26000** only, to the server PC. Do not forward TCP. Your friend connects to your public address. Anyone who can reach that port can join, because there is no join password.

## Troubleshooting

- **The server window closes at once.** Read `home-server\data\server.log` in the game folder, or `journalctl -u xonotic -e` on Linux. A map name that is not in the map pack is the usual cause.
- **The server starts, but there are no bots.** Read that log for bot names. `bot_count=0` turns them off. `bot_join_empty` has to be 1 for an empty server to fill.
- **A friend cannot find the server in the browser.** `advertise=false`. Give them the address.
- **Setup says the checksum failed.** Do not replace the URL. The hashes above are the official file.

## Versions and sources

Checked on 23 December 2026.

| What | Which version | Where |
| --- | --- | --- |
| Windows and Linux client and server | Xonotic 0.8.6 standalone zip | https://dl.xonotic.org/xonotic-0.8.6.zip |
| Official checksum | SHA-512 of that zip | https://dl.xonotic.org/xonotic-0.8.6.sha512 |
| Game port | UDP 26000 | Xonotic `server/server.cfg` and the FAQ |
| Do not register | `sv_public 0` | engine description of `sv_public` |
| Dedicated server command | `+serverconfig server.cfg` | `server/server_linux.sh` and `server/server_windows.bat` |
| Bots on an empty server | `bot_join_empty 1` | `xonotic-server.cfg` in the 0.8.6 data pack |
| Fill until humans join | `minplayers` and `minplayers_per_team` | 0.8.5 release notes, still in 0.8.6 |
| Bot skill default | `skill 8` in 0.8.6, this server uses 10 | `xonotic-server.cfg` in the 0.8.6 data pack |
| Skill that follows the best human | `skill_auto 0` in 0.8.6 | the same file |
| Bunny-hop skill | `bot_ai_bunnyhop_skilloffset 7` | the same file |
| Bot roster file | `bot_config_file`, tab-separated 0.8.6 `bots.txt` | 0.8.6 `bots.txt` and `qcsrc/server/bot/default/bot.qc` |
| Bot name prefix | `bot_prefix [BOT]` in 0.8.6 | `xonotic-server.cfg` |
| Taunts | `sv_taunt 1` and `sv_autotaunt 1` | the same file |
| Connect | `+connect host:port` | Xonotic client console |

## What was run, and what was not

The Xonotic 0.8.6 zip was downloaded. Its size, SHA-512, and SHA-256 matched the values above. The zip was unpacked. It contained `xonotic.exe`, `xonotic-dedicated.exe`, `xonotic-linux64-dedicated`, and the map pack.

`linux/setup.sh` was run with `--install-path`. It reused the cached archive, unpacked the game, wrote `local.env`, and wrote the systemd unit. systemd was not running on this machine, so the service itself did not start. `linux/start-server.sh` then started `xonotic-linux64-dedicated` as the `xonotic` user from the generated `server.cfg`. The log switched to team deathmatch on stormkeep, and ten bots entered, five on each team. `sv_public` was 0. The server was listening on UDP 26000. A separate probe of the same rotation hook switched from team deathmatch on stormkeep to CTF on dance.

The Windows zip contents were listed. The Windows dedicated server was not started here.

The 0.8.6 `bots.txt` schema and `xonotic-server.cfg` defaults were read from the xonotic-v0.8.6 data tree. The custom roster uses one tab between fields and 18 columns.

Windows PowerShell 5.1 was not available. PowerShell parsed the scripts and ran the config renderer, which writes skill 10, `skill_auto 0`, an empty bot prefix, the taunt switches, and `bots-live-lobby.txt`. The firewall rule, the shortcut in `xonotic-server\`s, and a graphical client were not exercised. A live match with the new roster was not started here.
