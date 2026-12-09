#!/usr/bin/env bash
# Download the Linux Daggerfall Unity build and the freeware game data,
# and point the launcher at that data.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

INSTALL_PATH=""
ACCEPT_TOS=0

usage() {
  cat <<'EOF'
Usage: ./linux/setup.sh [options]

  --install-path PATH   Install into this folder instead of daggerfall-unity/game
  --accept-tos          Accept the download terms without a prompt
  -h, --help            Show this help

Downloads the Linux build of Daggerfall Unity v1.1.1-cve-2025 and the
DaggerfallGameFiles.zip the DFU install guide points at. Checksums are
verified before anything is unpacked. This does not need root.
EOF
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --install-path)
      INSTALL_PATH=${2:-}
      [[ -n $INSTALL_PATH ]] || dfu_die "--install-path needs a folder."
      shift 2
      ;;
    --accept-tos) ACCEPT_TOS=1; shift ;;
    -h | --help) usage; exit 0 ;;
    *) dfu_die "Unknown option: $1" ;;
  esac
done

accept_tos() {
  cat <<'EOF'

Daggerfall Unity is the free engine from https://github.com/Interkarma/daggerfall-unity
(release v1.1.1-cve-2025, the stable 1.1.1 security update).

The game data is the DaggerfallGameFiles.zip the DFU install guide points at.
Bethesda released classic Daggerfall as freeware. The archive is game data
for Daggerfall Unity. It is not a standalone copy of the original game.

  https://github.com/Interkarma/daggerfall-unity/wiki/Installing-Daggerfall-Unity-Cross-Platform

Setup checks the SHA-256 of both downloads. It does not try another site.

EOF
  if ((ACCEPT_TOS)); then
    return 0
  fi
  if [[ ! -t 0 ]]; then
    dfu_die "Re-run with --accept-tos to confirm the Daggerfall Unity download and the freeware game data."
  fi
  local answer
  read -r -p "Type YES to download Daggerfall Unity and the freeware game data: " answer
  [[ $answer == "YES" ]] || dfu_die "Installation cancelled."
}

install_desktop() {
  local root=$1
  local apps=$HOME/.local/share/applications
  mkdir -p -- "$apps"
  cat >"$apps/daggerfall-unity.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Daggerfall Unity
Comment=The Elder Scrolls II: Daggerfall, in Daggerfall Unity
Exec=$root/DaggerfallUnity.x86_64
Path=$root
Terminal=false
Categories=Game;
EOF
  chmod 644 "$apps/daggerfall-unity.desktop"
  if [[ -d $HOME/Desktop ]]; then
    cp -f -- "$apps/daggerfall-unity.desktop" "$HOME/Desktop/Daggerfall Unity.desktop"
    chmod 644 "$HOME/Desktop/Daggerfall Unity.desktop"
  fi
}

warn_missing_libs() {
  local root=$1
  local missing
  command -v ldd >/dev/null 2>&1 || return 0
  missing=$(ldd "$root/DaggerfallUnity.x86_64" | awk '/not found/ {print}' || true)
  if [[ -n $missing ]]; then
    dfu_log "These libraries are missing. Install them before you launch the game:"
    printf '%s\n' "$missing" >&2
    dfu_log "On Debian or Ubuntu the usual set is: libglu1-mesa libgtk-3-0 libnss3 libxcursor1 libxrandr2 libxi6"
  fi
}

main() {
  dfu_need_cmd curl
  dfu_need_cmd sha256sum
  dfu_need_cmd unzip
  dfu_need_cmd zipinfo
  local dest
  if [[ -n $INSTALL_PATH ]]; then
    dest=$(mkdir -p -- "$INSTALL_PATH" && cd -- "$INSTALL_PATH" && pwd)
  else
    dest=$(dfu_default_game_dir)
  fi
  local engine_ready=0 data_ready=0
  dfu_engine_ok "$dest" && engine_ready=1
  dfu_data_ok "$dest" && data_ready=1
  if ((engine_ready == 0 || data_ready == 0)); then
    accept_tos
  fi
  mkdir -p -- "$dest"
  local cache=${DFU_CACHE_DIR:-$(dfu_project_root)/cache}
  mkdir -p -- "$cache"
  if ((engine_ready == 0)); then
    dfu_log "Downloading Daggerfall Unity $DFU_RELEASE_ID for Linux (about 56 MB)."
    dfu_download_verified "$cache/$DFU_LINUX_NAME" "$DFU_LINUX_SIZE" "$DFU_LINUX_SHA256" "$DFU_LINUX_URL" \
      || dfu_die "Could not download a Daggerfall Unity zip that matches the checksum."
    dfu_log "Extracting Daggerfall Unity into $dest"
    dfu_unzip "$cache/$DFU_LINUX_NAME" "$dest"
    chmod +x "$dest/DaggerfallUnity.x86_64" || true
    dfu_engine_ok "$dest" || dfu_die "The Daggerfall Unity zip did not contain DaggerfallUnity.x86_64."
  else
    dfu_log "Using existing Daggerfall Unity at $dest"
  fi
  if ((data_ready == 0)); then
    dfu_log "Downloading the freeware Daggerfall game data (about 145 MB)."
    dfu_download_verified "$cache/$DFU_DATA_NAME" "$DFU_DATA_SIZE" "$DFU_DATA_SHA256" "$DFU_DATA_URL" \
      || dfu_die "Could not download game data that matches the checksum."
    dfu_log "Extracting game data into $dest/daggerfall"
    dfu_unzip "$cache/$DFU_DATA_NAME" "$dest/daggerfall"
    dfu_data_ok "$dest" || dfu_die "The game data zip did not contain the arena2 files DFU needs."
  else
    dfu_log "Game data is already in daggerfall/arena2."
  fi
  dfu_write_settings "$dest"
  printf '%s\n' "$DFU_RELEASE_ID" >"$dest/daggerfall-unity-release.txt"
  LOCAL_CONF[DFU_INSTALL]=$dest
  dfu_write_local_env "$(dfu_config_dir)/local.env"
  install_desktop "$dest"
  warn_missing_libs "$dest"
  cat <<EOF
Launcher: Daggerfall Unity
Game folder: $dest
Game data:   $dest/daggerfall
Settings:    $dest/PortableAppdata/settings.ini
The folder picker does not appear. The launcher opens on the play screen.
EOF
}

main "$@"
