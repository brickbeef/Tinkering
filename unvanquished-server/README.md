# Unvanquished bot server

A private Unvanquished dedicated server: Humans against Aliens, bots on both teams, and the same settings on Windows and Linux. No game files are stored in this folder. Setup downloads them.

## What you need to do

On the Windows PC:

1. Run setup once as Administrator. Double-click `windows\setup.cmd` and approve the prompt, or open Terminal (Admin) and run `powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\setup.ps1` from this folder. Type `YES` when it asks. The download is about 598 MB. Setup extracts the game into `unvanquished-server\game`. It does not search the rest of the PC. The window stays open until you press a key. If it fails, the message names `%LOCALAPPDATA%\unvanquished-server\setup.log`.
2. Save the printed passwords. The admin password is for rcon in the game console. The game password is what players type to join. They are not shown again.
3. Double-click **Unvanquished Server** in `unvanquished-server\`. Leave that window open. Bots fill Humans and Aliens after the first map loads.
4. Double-click **Join Unvanquished**. The game connects to `127.0.0.1` (or `join_host` in `server.conf`) with the game password. A friend on the same network opens Unvanquished and connects to this PC's address, for example `192.168.1.20`, with the game password. From the console that is `/connect 192.168.1.20:27960` after setting the password.

**Stop Unvanquished** in `unvanquished-server\` stops the server. Closing the server window does the same.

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

The default is `human_bot_count=6` and `alien_bot_count=12`. That is six Human bots against twelve Alien bots. When a person joins a team, a filler bot on that team leaves so that team stays at its configured size. A spectator does not join a team, so the match stays 6 Humans vs 12 Aliens while you watch. `bot_skill=6` is this server's default. The game default is 3. Skill runs from 1 to 9.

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

Each map load runs `home-server/config/map/default.cfg`. That file clears the stock bot names and installs pub-style handles. The custom `home-server/game/bots/default.bt` is a smart-bot tree built on the stock combat, building, and healing logic, and runs `chatter.bt` for team and all-chat lines. The mixed-squad trees `home_build.bt`, `home_defend.bt`, and `home_attack.bt` run the same `chatter.bt`. Each bot waits at least 16 seconds between lines. Lines react to the match: a damaged friendly structure, low health, a recent fight, pushing the enemy base, builders at work, and humans out of ammo, plus idle team banter with separate Human and Alien wording. `chatter.bt` always reports failure, so talking never skips a fight.

### Smart-bot behavior

The behavior trees in `config/` make the bots play the base game more deliberately. `default.bt`, `home_attack.bt`, `home_defend.bt`, `home_build.bt`, and `home_follow.bt` all keep `behavior chatter` first, so the mumble-speech chatter still runs and still never interrupts a fight.

- **Emergency base defense.** When the reactor or overmind is below 95% health, or is gone, `default.bt`, `home_attack.bt`, and `home_defend.bt` send bots back to it. A bot that sees an enemy fights; otherwise it moves to the core and patrols within 500 units. Bots also head back toward a damaged friendly structure (for aliens, a burning one) that is more than 350 units away, and fight if an enemy is close to it.
- **Survival and gear.** Humans below 70% health go to a medistat when they are not in a fresh duel, and below 40% they break off unless they are in the middle of being hit. Aliens do the same toward creep, the overmind, a booster, or a spawn, and still put out fires. Humans holding a laser gun, pulse rifle, or lucifer cannon with less than 25% ammo go to the reactor or a drill to recharge, which fixes the stock `TODO: reload energy weapons at reactor etc`. Ballistic weapons still refill at an armoury, and `equip` still buys better gear when the bot can afford it. Aliens evolve between fights instead of waiting on the stock heal-score check alone.
- **Building.** `default.bt` used to wait 60 seconds and, once a person was on the team, only build while the team had fewer than two spawns. Builders now start after 12 seconds and keep expanding or rebuilding while the team has build points and no teammate is already a builder. `home_build.bt` first replaces a missing reactor, overmind, or spawn, repairs damaged human structures, puts out alien fires, fights if the core is under attack, and flees when a human builder is hurt and an enemy is on it. It then falls through to the stock `build.bt`.
- **Server settings.** `server.cfg` sets `g_bot_buildHumans 1`, `g_bot_buildAliens 1`, `g_bot_buildNumEggs 6`, `g_bot_buildNumTelenodes 3`, `g_bot_extinguishFire 1`, and `g_bot_evolve 1`. Those are the 0.56.2 defaults, written out so they stay on.

Tuning: the 12-second builder delay is `levelTime >= 12000` in `config/default.bt`. The core-defense threshold is `percentHealth( E_H_REACTOR ) < 0.95` and the matching overmind check. Retreat thresholds are the `percentHealth( E_SELF )` values. After editing a tree, start the server again so `home-server/game/bots` is rewritten.

On Windows, `windows/start-server.ps1` and `windows/join-server.ps1` also start `windows/bot-voice.ps1` hidden. That watcher follows `home-server/game/games.log`, and `server.cfg` sets `g_logFileSync 1` so each chat line is written right away. When a bot says something, the watcher plays a short mumble on this PC: a deeper marine radio voice with squelch clicks for Humans, and a higher chittering voice with mandible clicks for Aliens. Each bot name keeps one of five pitches, and longer messages get more syllables, from 2 to 9. Mumbles play one after another, and only the newest few wait in line. The sounds are generated on first start into `cache/bot-voice/`, with a log in `cache/bot-voice/bot-voice.log`. Only one watcher runs at a time, and it exits when the server stops. It uses Windows PowerShell and .NET only. Human chat is not mumbled. The Linux scripts do not start the watcher.

`bot_squad_mode=mixed` is the default. After `bot fill` puts the filler bots in, the server waits six seconds and runs `bot behavior` so the six Humans are one builder, one defender, and four fighters, and the twelve Aliens are one builder, two defenders, and nine attackers. Those roles use `home_build.bt`, `home_defend.bt`, and `home_attack.bt`, which keep the same chatter. `bot fill` still owns team size: when a person joins a team, a filler bot on that team leaves. `bot add` is not used for the squad, because added bots are not fillers and would stay after a person joins. Set `bot_squad_mode=uniform` to leave every bot on `default.bt`. Mixed mode needs 14 or fewer bots on each team so every bot has a reserved name. The custom name list has 14 handles per team.

An empty server is already populated. Join does not have to add bots. The generated `server.cfg` sets `g_doWarmup 0`, `g_warmup 0`, and `g_maxGameClients 0`, so the match starts without waiting for a human to pick a team. A spectator still occupies one of the two spare `max_clients` slots.

### Larger default alien

The free alien spawn is still `PCL_ALIEN_LEVEL0`, so eggs, the level0 navmesh, and the small Dretch collision box stay in place. `config/alien-swarm/` overrides that class inside `alienswarm_1.0.dpk`: the visible model, name, health, regen, speed, and wall-jump are the Marauder (`level2`), and the bite uses Marauder damage and reach. The launchers pass `-set fs_extrapaks alienswarm`. Daemon loads extra paks before the base pak, and the first pak that contains a file wins, so this override replaces the stock Dretch configs on both the server and the client. The collision box stays the Dretch box (`-15 -15 -15` to `15 15 15`) so bots still fit the existing level0 navmesh and tight spaces. Cost is 400, the Marauder cost, so bots do not evolve from this spawn into a cheaper Mantis.

### Marine loadout upgrade

Humans always carry the Blaster as their sidearm, and they spawn with either the Rifle (the stock SMG) or the Construction Kit. 0.56.2 only lets a Human spawn with those two items, and each weapon keeps its own firing code, model, and sounds, so the same `alienswarm_1.0.dpk` retunes the starting guns instead of swapping weapon slots. The Blaster sidearm, which is all a builder has next to the Construction Kit, fires every 300 ms instead of every 600 ms, and each bolt does 24 damage instead of 10, flies at 2600 instead of 1400, and is a little bigger. Seven bolts drop a 150 HP Marauder. The starting Rifle is shown as "Rifle", does 9 damage per bullet instead of 5, has spread 110 instead of 250, holds 40 rounds instead of 30 with 7 spare clips instead of 6, and reloads in 1.5 s instead of 2 s. Both stay free and keep infinite Blaster ammo, so bots use them the same way as before.

## Community maps

`community_maps=true` is the default. Setup downloads these verified packages into the shared `pkg` folder used by both `daemonded` and the Join client (`-pakpath`). A package that is already present and matches its SHA-256 is skipped. If one download fails, setup prints a warning and continues. A map enters the rotation only when its `.dpk` and every package named in that map's `DEPS` file are present.

Checked on 24 December 2026. Every URL below returned HTTP 200. Each `.dpk` was opened and its `DEPS` file was read.

| Map | Package | Bytes | SHA-256 | DEPS |
| --- | --- | --- | --- | --- |
| atcshd | [map-atcshd_1.2.2.dpk](https://gg.illwieckz.net/dl/unvanquished/pkg/map-atcshd_1.2.2.dpk) | 9298999 | `7c6a1fb9b3b4d319a66ee6b7a208aa61f99de1a3e87d7ee6f93fdc63e9e4d20a` | none |
| arachnid2 | [map-arachnid2_1.2.2.dpk](https://gg.illwieckz.net/dl/unvanquished/pkg/map-arachnid2_1.2.2.dpk) | 23314797 | `2f04d6dc90f8708312a83f8ce12ce5d21e1ef9c75b47ef1cc8af7e7aed73c877` | res-tremulous, tex-ex, tex-exm, tex-trak5, tex-pk02 |
| karith | [map-karith_1.2.2.dpk](https://gg.illwieckz.net/dl/unvanquished/pkg/map-karith_1.2.2.dpk) | 4208852 | `ac6e158d4b7bfe4cc8c6d14425a9328c3488aee18af75d2b1afc4cd03ef307b7` | res-tremulous |
| nexus6 | [map-nexus6_1.2.3.dpk](https://gg.illwieckz.net/dl/unvanquished/pkg/map-nexus6_1.2.3.dpk) | 11228415 | `3f9f9ccc8733ccede77d4d77196da3a0de835252b29329086910f616e6b038e0` | res-tremulous |
| niveus | [map-niveus_1.2.2.dpk](https://gg.illwieckz.net/dl/unvanquished/pkg/map-niveus_1.2.2.dpk) | 5536459 | `4b2e086af6db33cc6cd56ca5884b1794ddd8a7a354f3b5678cbc0f840b5e6768` | res-tremulous |
| transit | [map-transit_1.2.2.dpk](https://gg.illwieckz.net/dl/unvanquished/pkg/map-transit_1.2.2.dpk) | 5038357 | `49e0ec0781c0aadcd66b8a1344b64d26f3b6805717c7c892a5930ad2f65d00db` | res-tremulous |
| tremor | [map-tremor_1.2.3.dpk](https://gg.illwieckz.net/dl/unvanquished/pkg/map-tremor_1.2.3.dpk) | 3555553 | `66081bd423a2efde3fd1eb9b9ddbbf8bf0141c5bb7834830d53b071964c6f552` | res-tremulous |
| uncreation | [map-uncreation_1.2.2.dpk](https://gg.illwieckz.net/dl/unvanquished/pkg/map-uncreation_1.2.2.dpk) | 5142459 | `67bf20cdff6443fb467431562f7f305174751ba78328a247567a4ff71b22fffc` | res-tremulous |
| citadel | [map-citadel_0+0.dpk](https://users.unvanquished.net/~kai/bunker/pkg/map-citadel_0+0.dpk) | 6090470 | `99e0a990d20a1d48b80dd3acda816f4aeadd31fdcda461fbf5777fa6c71bbc96` | res-tremulous |
| eden | [map-eden_1+b3.dpk](https://users.unvanquished.net/~kai/bunker/pkg/map-eden_1+b3.dpk) | 7849212 | `26a1b297a0133c3a7672c52d5727ca421c2d91f22cc71b8bdc3ef56bd8cb8ed7` | res-tremulous |
| nano | [map-nano_0+0.dpk](https://users.unvanquished.net/~kai/bunker/pkg/map-nano_0+0.dpk) | 11750369 | `d5af29c86ca0044e2e429f03367ba5edbf96ec57fb98b5667a51e961844f37f1` | res-tremulous |
| pulse | [map-pulse_2+beta3-1.1.0.dpk](https://users.unvanquished.net/~kai/bunker/pkg/map-pulse_2+beta3-1.1.0.dpk) | 17980684 | `79194c865d525d72a3d7c73398009f1b85cdb11576aea621362744808ddaf4f5` | res-tremulous |

[res-tremulous_1.2.3.dpk](https://gg.illwieckz.net/dl/unvanquished/pkg/res-tremulous_1.2.3.dpk) is 24055721 bytes, SHA-256 `c54f5ba99837b056acd112498ace6d989067491948e3d6f78eff1f5ba12dcbff`. Its `DEPS` file lists `tex-common` and `res-ambient`. The 0.56.2 zip already contains those two packages, plus `tex-ex`, `tex-exm`, `tex-trak5`, and `tex-pk02`.

`https://users.unvanquished.net/~sweet/pkg/` returned HTTP 404 on 24 December 2026, so these files come from the live Illwieckz and kai package servers instead. `https://dl.unvanquished.net/pkg/` still hosts the official maps and texture packs.

Most of these community maps ship without navmeshes. `g_bot_navgen_onDemand 1` makes the dedicated server generate a missing mesh when the first bot is added. The first load of such a map can hitch while that runs. `navgen missing` asks for the same generation again.

Set `community_maps=false` and run setup again to keep the stock rotation only.

## Gameplay mode

`gameplay_mode=vampire` is the default. The generated `server.cfg` runs `preset presets/gameplay/vampire.cfg`, the 0.56.2 pak script, and then sets the same cvars that file sets: `g_BPVampire on`, `g_maxMiners 1`, `g_BPBudgetPerMiner 0`, `g_BPInitialBudget 120`.

Set `gameplay_mode=mining` and run setup again for the classic drill and leech economy. That loads `preset presets/gameplay/mining.cfg` and sets `g_BPVampire off`, `g_maxMiners -1`, `g_BPBudgetPerMiner 50`, `g_BPInitialBudget 80`. Restart the server after the change.

Friendly fire is off. 0.56.2 has no `g_friendlyFire` cvar; team damage is controlled by `g_friendlyFireHumanMultiplier` and `g_friendlyFireAlienMultiplier`, and damage to your own team's buildables by `g_friendlyBuildableFire`. The generated `server.cfg` sets all three to 0 after the gameplay preset, so neither `vampire` nor `mining` turns them back on.

## Bot orders in a match

Join writes `home-client/config/bot-orders.cfg`, sets `rcon.client.password` to the admin password, and runs `+exec bot-orders.cfg`. The circle menu on `n` still works. These numpad binds stay off the movement keys:

| Key | Command | What it does |
| --- | --- | --- |
| KP_1 | `tactic follow 1` | One bot on your team follows you. |
| KP_2 | `tactic attack` | Bots on your team switch to attack. |
| KP_3 | `tactic defend` | Bots on your team switch to defend. |
| KP_4 | `tactic build` | Bots on your team switch to build. The server adds `build` to `g_tacticBehaviors`. |
| KP_5 | `tactic default` | Bots on your team return to `default.bt`. |
| KP_0 | `tactic stay_here` | Bots on your team hold near you. |
| KP_6 | `rcon listbots` | Lists bots, their behavior, and skill. |
| KP_7 | `rcon nextmap` | Loads the next map in the rotation. |
| KP_8 | `rcon navgen missing` | Generates any missing bot navmesh. |
| KP_Enter | `rcon listplayers` | Lists client slots. |

Laptop-friendly keys do the same jobs without a numpad. None of them is bound in the 0.56.2 WASD defaults (`presets/input/wasd.cfg`), so movement, the human `1` blaster toggle, `q` use/evolve, F1-F4 votes, F11 screenshot, Tab, chat, and the console stay as they are:

| Key | Command | What it does |
| --- | --- | --- |
| F5 | `tactic follow 1` | One bot on your team follows you. |
| F6 | `tactic attack` | Bots on your team switch to attack. |
| F7 | `tactic defend` | Bots on your team switch to defend. |
| F8 | `tactic build` | Bots on your team switch to build. |
| F9 | `tactic stay_here` | Bots on your team hold near you. |
| F10 | `tactic default` | Bots on your team return to `default.bt`. |
| F12 | `rcon nextmap` | Loads the next map in the rotation. |
| Page Up | bot skill up | Raises bot skill by 1, up to 9. |
| Page Down | bot skill down | Lowers bot skill by 1, down to 1. |
| Insert | bot skill 6 | Puts bot skill back to 6, this server's default. |

The skill keys keep a counter in the client, starting at 6 each time `bot-orders.cfg` loads. 0.56.2 has a `bot skill <level>` command, but on this Windows build it crashed the server game in a headless test, both with no level and with `bot skill 4`. `bot fill 8 * <skill>` left the bots already in the match at their old skill. The server also runs only the first command of an rcon request that chains commands with semicolons, so the later commands go out as separate rcon requests on short delays. So each skill key sets `g_bot_defaultSkill`, runs `bot del all`, refills both teams with `bot fill 8 * <skill>`, and reruns `squad.cfg` three seconds later so mixed roles come back. The bots respawn at the new skill, and the console prints `Bot skill is now <skill> of 9`. The map rotation runs `bot fill 8 humans 6` and `bot fill 8 aliens 6`, so the next map goes back to skill 6. Press a skill key once and give the respawn about four seconds before pressing another; in a test, two Page Down presses one second apart left the bots at the first new skill. The refill uses `human_bot_count` and `alien_bot_count`, 6 and 12 by default.

`/exec bot-orders.cfg` loads the same binds again. A friend who joins from another PC does not get these binds unless they copy the file and set the rcon password themselves.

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
| Room for people | `max_clients` includes the bots. It must be higher than `human_bot_count` plus `alien_bot_count`. The default `20` leaves two slots for 6 Humans and 12 Aliens. |
| Bots | `human_bot_count` and `alien_bot_count` set each team. Defaults are 6 Humans and 12 Aliens. `bot_count` is the fallback when those are missing, and `bot_count=0` turns bots off. |
| Bot skill | `bot_skill` from 1 to 9. The default is 6. Set 7 for head aim and predictive aim. |
| Squad roles | `bot_squad_mode`. `mixed` is the default. `uniform` keeps every bot on `default.bt`. |
| Where Join connects | `join_host`. `127.0.0.1` is this PC. |
| Maps | `maps`, comma-separated names without a version suffix. These maps ship in the 0.56.2 zip. |
| Start map | `start_map`. `random` is the default and picks from the rotation on each start, including community maps that arrived. Set a map name to always start there. `start-server` also accepts a map argument. |
| Community maps | `community_maps`. `true` downloads the curated pack and adds every map that arrived. |
| Gameplay | `gameplay_mode`. `vampire` is the default. `mining` restores drills and leeches. |
| Public listing | `advertise`. `false` stays off the master. `true` registers. |
| LAN packets only | `lan_only`. `true` is the default. `false` accepts VPN and internet packets. |
| Passwords | Open `local.env` (Windows: `config\local.env`, Linux: `/opt/unvanquished/server/config/local.env`). Change `ADMIN_PASSWORD` or `GAME_PASSWORD`, save, and start the server again. Do not put passwords in `server.conf`. |
| Show the passwords again | Windows: `setup.ps1 -ShowPasswords`. Linux: `sudo ./linux/setup.sh --show-passwords`. |

The default stock rotation is plat23, parpax, yocto, chasm, antares, and vega. With `community_maps=true`, setup appends every community map that downloaded cleanly. Each start picks a random map from that full rotation unless `start_map` or a start-server map argument names one. The rotation is turned so the next map is not the one that just started.

Join already sets the rcon password for this PC. Admin from another client is still rcon. Open the console and type `/set rcon.client.password your-admin-password`, then `/rcon status`. There is no separate telnet port.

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
| Gameplay presets | `preset presets/gameplay/vampire.cfg` and `mining.cfg` | 0.56.2 pak, `preset` reads from packages |
| Vampire cvars | `g_BPVampire`, `g_maxMiners`, `g_BPBudgetPerMiner`, `g_BPInitialBudget` | those preset files |
| Bot fill vs add | `bot fill` marks filler bots; `bot add` does not | 0.56.2 `G_BotAdd(..., filler = false)` |
| Bot roles | `bot behavior <name> <tree>` | 0.56.2 `bot` help |
| Player orders | `tactic <behavior> [count]` | 0.56.2 `Cmd_Tactic_f` |
| Allowed tactics | `g_tacticBehaviors` default `default, defend, attack, stay_here, follow` | 0.56.2 `sg_spawn.cpp` |
| Delayed config | `delay <time> <command>` | Daemon `delay` command |
| Missing navmesh | `g_bot_navgen_onDemand 1`, `navgen missing` | 0.56.2 `sg_bot.cpp` and admin help |
| Warmup off | `g_doWarmup 0`, `g_warmup 0` | 0.56.2 `g_doWarmup` default is already off; `g_warmup` is the countdown length |
| Team slots | `g_maxGameClients 0` | 0.56.2 default. A positive value caps players on teams and ignores spectators |
| Community maps | curated `.dpk` files and `DEPS` | Illwieckz and kai package servers, 24 December 2026 |

## What was run, and what was not

The official universal zip was downloaded from `dl.unvanquished.net`. Its size, SHA-256, and SHA-512 matched the values above. The Linux engine archive and `pkg` were extracted. `linux/setup.sh` was run with `--install-path`. It reused the cached archive, unpacked the engine, wrote `local.env`, and wrote the systemd unit. systemd was not running on this machine, so the service itself did not start. `linux/start-server.sh` then started `daemonded` as the `unvanquished` user from the generated `server.cfg`. The server listened on UDP 27960, required a password (`g_needpass 1`), generated navigation meshes for plat23, and filled both teams: four bots switched to Aliens and four bots switched to Humans. `getstatus` listed those eight bots. The log did not send a master-server heartbeat.

The Windows engine archive was listed from the same zip and contained `daemon.exe` and `daemonded.exe`. The Windows dedicated server was not started here.

The 0.56.2 sources for the skill tree, weapon cvars, map configs, and behavior-tree loader were read from the v0.56.2 tag. The custom `default.bt` is the smart-bot tree and adds the chatter branch. PowerShell ran the config renderer, which writes skill 6, the skillset budgets, the weapon switches, `map/default.cfg`, and `bots/default.bt`.

On 24 December 2026 the official 0.56.2 zip was downloaded again. Its SHA-256 matched `81a82712e774a9c11bbe4ad9e34fc6eca0ec92e69a72cb2a9f320fadf5db66ff`. The Linux dedicated server loaded the generated `server.cfg`, ran `preset presets/gameplay/vampire.cfg`, filled four Humans and four Aliens, then applied mixed roles: Brick and Skulk on `home_build`, Beef and Fade on `home_defend`, and the other four bots on `home_attack`. `map karith` loaded from the community package, generated the missing navmeshes, and filled the same eight bots. PowerShell and bash both passed the config renderer, including mining mode, uniform squads, community rotation, and the bot-order binds.

Windows PowerShell 5.1 was not available. The firewall rule, the shortcut in `unvanquished-server\`s, and a graphical client were not exercised.
