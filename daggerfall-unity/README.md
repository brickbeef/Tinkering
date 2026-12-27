# Daggerfall Unity

A single-player install of Daggerfall Unity. There is no server. Setup downloads the latest stable Windows or Linux build, downloads the freeware game data the DFU project points at, and writes `settings.ini` so the first launch does not ask you to find the game files.

No game files are stored in this folder. Setup downloads them.

## What you need to do

On Windows, double-click `windows\setup.cmd`. Type `YES` when it asks. The download is about 48 MB for Daggerfall Unity and about 145 MB for the game data. Setup extracts both into `daggerfall-unity\game`. It does not search the rest of the PC, and it does not need Administrator. The window stays open until you press a key. If it fails, the message names `%LOCALAPPDATA%\daggerfall-unity\setup.log`.

Then double-click **Daggerfall Unity** in `daggerfall-unity\`.

The first window is the DFU launcher, already on the play screen. Click Play. It does not ask you to browse for a Daggerfall folder. Resolution starts at the engine default, 1920x1080 fullscreen. Change that from the launcher if you need to.

Leave **show options at start** checked. DFU only skips the folder browser when that option is on and `MyDaggerfallPath` is valid. Turning it off makes the next launch open the folder browser again. Run setup again if that happens. Setup puts the path back.

On Linux, from this folder:

```bash
./linux/setup.sh
```

Type `YES` at the prompt. Setup does not need root. It installs into `daggerfall-unity/game`, writes a menu entry named Daggerfall Unity, and copies that entry to the Desktop when that folder exists. Start it with `./linux/start-game.sh` or the menu entry.

Pass `--install-path /some/folder` or, on Windows, `-InstallPath "D:\Games\DaggerfallUnity"` to install somewhere else. That is the only override. Setup does not look at the registry or at other folders.

## Where the files come from

Checked on 7 December 2026.

Daggerfall Unity's latest stable release is **v1.1.1-cve-2025** (5 October 2025), the security rebuild of DFU 1.1.1. The Windows zip replaces `UnityPlayer.dll` (dated 4 October 2025 in that zip) because of the Unity engine issue published in September 2025. The Linux zip was re-uploaded unchanged from v1.1.1. Both files on this page are the ones from that release:

| File | Bytes | SHA-256 |
| --- | --- | --- |
| [dfu_windows_64bit-v1.1.1.zip](https://github.com/Interkarma/daggerfall-unity/releases/download/v1.1.1-cve-2025/dfu_windows_64bit-v1.1.1.zip) | 50240819 | `b4eb2620cdf31f973ed1105d06be8a31f21796915d65c253a93eeb02cb1d64bd` |
| [dfu_linux_64bit-v1.1.1.zip](https://github.com/Interkarma/daggerfall-unity/releases/download/v1.1.1-cve-2025/dfu_linux_64bit-v1.1.1.zip) | 58809717 | `be3c476ae92972f42448757719266ad82c04868eb7b6f3a3c90fcfcf1490849a` |

The game data is the **DaggerfallGameFiles.zip** named in the [DFU cross-platform install guide](https://github.com/Interkarma/daggerfall-unity/wiki/Installing-Daggerfall-Unity-Cross-Platform). Bethesda released classic Daggerfall as freeware. This archive is the cleaned data pack the guide tells you to unzip. It is game data for Daggerfall Unity, not a standalone copy of the original game. The Drive file id is `0B0i8ZocaUWLGWHc1WlF3dHNUNTQ`. The download URL includes `confirm=t` because Google shows a virus-scan warning for a file this size.

| File | Bytes | SHA-256 |
| --- | --- | --- |
| DaggerfallGameFiles.zip | 152372819 | `8be67a4ebb76ed684968f49d29cbbe57b0c10dc4554d111d64356a2355be5083` |

Setup refuses a file whose size or SHA-256 does not match. It does not try another site.

## How the first launch skips the folder browser

The zip's top folder is `arena2`. Setup unpacks it to `game\daggerfall\arena2`.

DFU 1.1 keeps settings in a portable folder when `Portable.txt` sits next to the executable. Setup writes that empty file, then writes `game\PortableAppdata\settings.ini` (the spelling `PortableAppdata` is the one in the DFU 1.1 source) with:

```
[Daggerfall]
MyDaggerfallPath=daggerfall
```

`daggerfall` is relative to the executable. DFU turns that into a full path because the install is portable, then looks for `arena2` inside it. `ShowOptionsAtStart=True` is the other half. With a valid path and that option, DFU opens on the play screen instead of the folder browser. Saves and screenshots stay in `PortableAppdata`, next to the game, not in the user profile.

Re-running setup updates `MyDaggerfallPath` if it is missing or wrong. It leaves a `ShowOptionsAtStart` value you already changed, and it leaves the rest of an existing `settings.ini` alone.

## Linux libraries

The Linux player is `DaggerfallUnity.x86_64`. Setup prints any libraries `ldd` says are missing. On Debian or Ubuntu the usual set is `libglu1-mesa`, `libgtk-3-0`, `libnss3`, `libxcursor1`, `libxrandr2`, and `libxi6`.

## What was run, and what was not

Shellcheck and the settings writer tests were run. Linux setup was run against the cached zips. It checked both SHA-256 values, unpacked Daggerfall Unity and `arena2`, and wrote `Portable.txt` plus `settings.ini` with `MyDaggerfallPath=daggerfall` and `ShowOptionsAtStart=True`. `MAPS.BSA` was 22129312 bytes, the size in the data zip.

The Linux player was then started with `-batchmode -nographics`. Its own log said `Found valid arena2 path at '.../daggerfall/arena2'`, `MyDaggerfallPath` was that folder, and `ShowOptionsAtStart` was true. That is the condition that skips the folder browser. The play button was not clicked, and there was no display.

Windows PowerShell 5.1 was not available. PowerShell 7.7 parsed the scripts and ran the same settings test. The desktop shortcut was not created. The Windows zip was downloaded and its SHA-256 checked. It was not unpacked on this machine.
