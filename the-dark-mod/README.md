# The Dark Mod

A single-player install of The Dark Mod, the free standalone stealth game. There is no server. Setup downloads the official `tdm_installer` from thedarkmod.com, checks its SHA-256, and runs it with `--unattended` so the game installs into `the-dark-mod\game` without the installer wizard.

No game files are stored in this folder. Setup downloads them.

## What you need to do

On Windows, double-click `windows\setup.cmd`. Type `YES` when it asks. The installer zip is about 1.2 MB. The game download is about 5.1 GB. Setup extracts the installer into `the-dark-mod\game` and runs `tdm_installer.exe --unattended`. It does not search the rest of the PC, and it does not need Administrator. Do not run setup as Administrator: the official installer warns that admin rights will then be needed to play. The window stays open until you press a key. If it fails, the message names `%LOCALAPPDATA%\the-dark-mod\setup.log`.

Then double-click **The Dark Mod** in `the-dark-mod\`.

The game ships with a training mission. Play that first if you have not played a stealth game like this before. Community missions are separate. In the game, open **New Mission**, then download a mission from the in-game mission downloader. The downloads page recommends that menu. Each mission is usually 10 MB to 400 MB. You do not need to download every mission.

On Linux, from this folder:

```bash
./linux/setup.sh
```

Type `YES` at the prompt. Setup does not need root. It installs into `the-dark-mod/game`, writes a menu entry named The Dark Mod, and copies that entry to the Desktop when that folder exists. Start it with `./linux/start-game.sh` or the menu entry. The Linux installer is a graphical program, so it needs a display. If `DISPLAY` is unset and `xvfb-run` is installed, setup uses that.

Pass `--install-path /some/folder` or, on Windows, `-InstallPath "D:\Games\TheDarkMod"` to install somewhere else. That is the only override. Setup does not look at the registry or at other folders. The official installer refuses a path that contains a period, and it should not be pointed at Program Files.

To update later, run `tdm_installer.exe` or `tdm_installer.linux64` in the game folder, or run setup again after deleting the game folder. Old saved games from before 2.14 do not load in 2.14.

## Where the files come from

Checked on 23 December 2026.

The Dark Mod is free to download and play. The official install method is the `tdm_installer` package on [thedarkmod.com/downloads](https://www.thedarkmod.com/downloads/). That page links to these zips on `update.thedarkmod.com`. Both zips were last modified on 26 April 2026. The installer inside is version 1.16. Setup refuses a zip whose size or SHA-256 does not match. It does not try another site, and it does not use the unofficial Windows installer listed on that page.

| File | Bytes | SHA-256 |
| --- | --- | --- |
| [tdm_installer.exe.zip](https://update.thedarkmod.com/zipsync/tdm_installer.exe.zip) | 1279781 | `c50113b343a6138cadda21d43c8f7c3eec7183dcc728556643a97a1c4153d47f` |
| [tdm_installer.linux64.zip](https://update.thedarkmod.com/zipsync/tdm_installer.linux64.zip) | 2258894 | `7ae4be6d8d45c7ed0e1a911e2dd6e8df3c0bf5247d7f37f2ae408c822bf035f7` |

The Windows zip contains `tdm_installer.exe`. The Linux zip contains `tdm_installer.linux64`. After extraction, setup also checks those binaries:

| File | SHA-256 |
| --- | --- |
| `tdm_installer.exe` | `61f1597015ef57c091fe7e3285eef031438dff216f9b909abb9832e334ac44f1` |
| `tdm_installer.linux64` | `628624890d07f206eb38ddf5e20b84c14e68126982de6fb886ea99d52b720980` |

The installer help lists `--unattended`: install the most recent stable version into the folder where the installer sits, with no confirmation. The official config at [tdm_installer.ini](https://update.thedarkmod.com/zipsync/tdm_installer.ini) marks **release214** (The Dark Mod 2.14, 20 March 2026) as the default. The installer downloads that version from the official mirrors named in the config. A fresh Linux install on 23 December 2026 downloaded 5122238119 bytes, about 5.1 GB, and the finished game folder was 4.9 GB. The wiki estimates 4-6 GB of disk space.

`--unattended` is documented in the installer itself. The Steam Deck notes on the [installer wiki page](https://wiki.thedarkmod.com/index.php?title=Installer_and_Manual_Installation) use the same flag.

## Community missions

The base install includes the training mission, A New Job, and Tears of St. Lucia. Well over 100 community missions are available. Download them from **New Mission** in the game. That is the method the official downloads page recommends. A mission package is a `.pk4` file. Size varies from about 10 MB to 400 MB.

## Linux libraries

The Linux player is `thedarkmod.x64`. Setup prints any libraries `ldd` says are missing. On Debian or Ubuntu the usual set is `libgl1`, `libopenal1`, `libx11-6`, `libxcursor1`, `libxrandr2`, and `libxi6`. The installer itself needs `libx11-6`.

## What was run, and what was not

Shellcheck, the bash URL checks, and the PowerShell URL checks were run. The official Windows and Linux installer zips were downloaded from `update.thedarkmod.com`. Each size and SHA-256 matched the values above. Both zips contained the expected installer binary and `hash.txt`. Both binaries contain the `--unattended` flag. `tdm_installer.ini` was downloaded, and `release214` is the version marked `default=1`.

Linux setup was run with `--accept-tos`. It checked the installer zip, extracted `tdm_installer.linux64`, and ran `tdm_installer.linux64 --unattended`. The installer log said it was running in unattended mode, selected `release214`, downloaded 5122238119 bytes, and closed after a successful install. `thedarkmod.x64` and `tdm_base01.pk4` were present. A second setup run reused that install. The Linux player then started on this machine with Mesa llvmpipe, loaded `default.cfg`, and wrote `Darkmod.log`. A Desktop folder was not present, so only the menu entry was written.

Windows PowerShell 5.1 was not available. PowerShell 7.4 parsed the scripts and ran the same URL and zip checks. The Windows desktop shortcut was not created. `tdm_installer.exe --unattended` was not run on this machine.
