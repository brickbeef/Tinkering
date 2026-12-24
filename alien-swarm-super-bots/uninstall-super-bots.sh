#!/usr/bin/env bash
# Remove the Alien Swarm Super Bots challenge addon.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=linux/lib/common.sh
. "$SCRIPT_DIR/linux/lib/common.sh"

INSTALL_PATH=""

usage() {
  cat <<'EOF'
Usage: ./uninstall-super-bots.sh [options]

  --install-path PATH   Game folder that contains reactivedrop/GameInfo.txt
  -h, --help            Show this help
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

GAME=$(sb_find_game "$INSTALL_PATH") || sb_die "Could not find Alien Swarm: Reactive Drop (Steam AppID $SB_APP_ID). Pass --install-path."
ADDONS=$GAME/reactivedrop/addons
for name in "$SB_ADDON_NAME" "$SB_ADDON_NAME.vpk"; do
  if [[ -e $ADDONS/$name ]]; then
    rm -rf -- "${ADDONS:?}/$name"
    sb_log "Removed $ADDONS/$name"
  fi
  sb_disable_addonlist "$GAME" "$name"
done
sb_log "Uninstall finished. Log: $LOG_FILE"
