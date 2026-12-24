#!/usr/bin/env bash
# Install the Alien Swarm Super Bots challenge addon for Steam / Proton.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=linux/lib/common.sh
. "$SCRIPT_DIR/linux/lib/common.sh"

INSTALL_PATH=""

usage() {
  cat <<'EOF'
Usage: ./install-super-bots.sh [options]

  --install-path PATH   Game folder that contains reactivedrop/GameInfo.txt
  -h, --help            Show this help

Finds Steam AppID 563560, copies the loose addon into
reactivedrop/addons/alien-swarm-super-bots, and enables it in addonlist.txt.
EOF
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --install-path)
      INSTALL_PATH=${2:-}
      [[ -n $INSTALL_PATH ]] || sb_die "--install-path needs a folder."
      shift 2
      ;;
    -h | --help) usage; exit 0 ;;
    *) sb_die "Unknown option: $1" ;;
  esac
done

LOG_DIR=$(sb_log_dir)
mkdir -p -- "$LOG_DIR"
LOG_FILE=$LOG_DIR/setup.log
exec > >(tee -a "$LOG_FILE") 2>&1

ROOT=$(sb_project_root)
SOURCE=$ROOT/addon
[[ -f $SOURCE/addoninfo.txt ]] || sb_die "Missing addon source at $SOURCE"

GAME=$(sb_find_game "$INSTALL_PATH") || sb_die "Could not find Alien Swarm: Reactive Drop (Steam AppID $SB_APP_ID). Pass --install-path."
sb_log "Using game folder: $GAME"

ADDONS=$GAME/reactivedrop/addons
DEST=$ADDONS/$SB_ADDON_NAME
mkdir -p -- "$ADDONS"
rm -rf -- "$DEST"
mkdir -p -- "$DEST"
cp -a -- "$SOURCE"/. "$DEST"/
sb_enable_addonlist "$GAME" "$SB_ADDON_NAME"

cat <<EOF

Installed Alien Swarm Super Bots.

Start Alien Swarm: Reactive Drop through Steam or Proton.
Open Options, then Add-ons, and make sure Alien Swarm Super Bots is enabled.
Create a lobby, open Challenge, and select Alien Swarm Super Bots.
Pick at least one marine and start the mission. Empty slots fill with Sarge, Wildcat, Faith, and Crash.

In chat:
  !auto     bots run the mission
  !follow   bots stay with you
  !help     full command list

Log: $LOG_FILE
EOF
