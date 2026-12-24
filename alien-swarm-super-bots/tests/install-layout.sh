#!/usr/bin/env bash
# Install and uninstall against a fake Steam library. Does not start the game.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
WORKDIR=$(mktemp -d)
trap 'rm -rf -- "$WORKDIR"' EXIT

GAME="$WORKDIR/steamapps/common/Alien Swarm Reactive Drop"
mkdir -p -- "$GAME/reactivedrop/addons" "$WORKDIR/steamapps"
printf '"GameInfo"\n{\n}\n' >"$GAME/reactivedrop/GameInfo.txt"
printf '"libraryfolders"\n{\n\t"0"\n\t{\n\t\t"path"\t"%s"\n\t}\n}\n' "$WORKDIR" >"$WORKDIR/steamapps/libraryfolders.vdf"

export STEAM_DIR="$WORKDIR"
export XDG_STATE_HOME="$WORKDIR/state"

"$ROOT/install-super-bots.sh" --install-path "$GAME"
test -f "$GAME/reactivedrop/addons/alien-swarm-super-bots/addoninfo.txt"
test -f "$GAME/reactivedrop/addons/alien-swarm-super-bots/scripts/vscripts/challenge_alien_swarm_super_bots.nut"
grep -q 'alien-swarm-super-bots' "$GAME/reactivedrop/addonlist.txt"

"$ROOT/uninstall-super-bots.sh" --install-path "$GAME"
if [[ -e $GAME/reactivedrop/addons/alien-swarm-super-bots ]]; then
  echo "addon folder still present after uninstall" >&2
  exit 1
fi

echo "install-layout ok"
