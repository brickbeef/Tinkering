#!/usr/bin/env bash
# Download the official The Dark Mod installer and install the game
# unattended into the local game folder.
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

  --install-path PATH   Install into this folder instead of the-dark-mod/game
  --accept-tos          Accept the download terms without a prompt
  -h, --help            Show this help

Downloads the official Linux tdm_installer from thedarkmod.com and runs it
with --unattended. Checksums are verified before the installer is started.
This does not need root.
EOF
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --install-path)
      INSTALL_PATH=${2:-}
      [[ -n $INSTALL_PATH ]] || tdm_die "--install-path needs a folder."
      shift 2
      ;;
    --accept-tos) ACCEPT_TOS=1; shift ;;
    -h | --help) usage; exit 0 ;;
    *) tdm_die "Unknown option: $1" ;;
  esac
done

accept_tos() {
  cat <<'EOF'

The Dark Mod is a free standalone game from https://www.thedarkmod.com
(release 2.14, 20 March 2026). Setup downloads the official installer
from thedarkmod.com and runs it with --unattended.

  https://www.thedarkmod.com/downloads/
  https://update.thedarkmod.com/zipsync/tdm_installer.linux64.zip

The installer zip is about 2.2 MB. The game download is about 5.1 GB.
Setup checks the SHA-256 of the installer zip. The installer then
downloads the official game packages. It does not try another site.

EOF
  if ((ACCEPT_TOS)); then
    return 0
  fi
  if [[ ! -t 0 ]]; then
    tdm_die "Re-run with --accept-tos to confirm The Dark Mod download."
  fi
  local answer
  read -r -p "Type YES to download The Dark Mod: " answer
  [[ $answer == "YES" ]] || tdm_die "Installation cancelled."
}

install_desktop() {
  local root=$1
  local apps=$HOME/.local/share/applications
  mkdir -p -- "$apps"
  cat >"$apps/the-dark-mod.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=The Dark Mod
Comment=Single-player stealth action-adventure
Exec=$root/$TDM_GAME_EXE_NAME
Path=$root
Terminal=false
Categories=Game;
EOF
  chmod 644 "$apps/the-dark-mod.desktop"
  if [[ -d $HOME/Desktop ]]; then
    cp -f -- "$apps/the-dark-mod.desktop" "$HOME/Desktop/The Dark Mod.desktop"
    chmod 644 "$HOME/Desktop/The Dark Mod.desktop"
  fi
}

warn_missing_libs() {
  local root=$1
  local missing
  command -v ldd >/dev/null 2>&1 || return 0
  missing=$(ldd "$root/$TDM_GAME_EXE_NAME" | awk '/not found/ {print}' || true)
  if [[ -n $missing ]]; then
    tdm_log "These libraries are missing. Install them before you launch the game:"
    printf '%s\n' "$missing" >&2
    tdm_log "On Debian or Ubuntu the usual set is: libgl1 libopenal1 libx11-6 libxcursor1 libxrandr2 libxi6"
  fi
}

main() {
  tdm_need_cmd curl
  tdm_need_cmd sha256sum
  tdm_need_cmd unzip
  tdm_need_cmd zipinfo
  local dest
  if [[ -n $INSTALL_PATH ]]; then
    dest=$(mkdir -p -- "$INSTALL_PATH" && cd -- "$INSTALL_PATH" && pwd)
  else
    dest=$(tdm_default_game_dir)
  fi
  tdm_install_path_ok "$dest" || tdm_die "The Dark Mod installer needs an absolute path with no period: $dest"
  local game_ready=0
  tdm_is_install "$dest" && game_ready=1
  if ((game_ready == 0)); then
    if [[ -d $dest ]]; then
      local existing
      existing=$(find "$dest" -mindepth 1 -maxdepth 1 | head -n 1 || true)
      if [[ -n $existing && ! -e $dest/$TDM_LINUX_EXE_NAME && ! -e $dest/$TDM_GAME_EXE_NAME ]]; then
        tdm_die "$dest is not empty and is not a Dark Mod install."
      fi
    fi
    accept_tos
  fi
  mkdir -p -- "$dest"
  dest=$(cd -- "$dest" && pwd)
  tdm_install_path_ok "$dest" || tdm_die "The Dark Mod installer needs an absolute path with no period: $dest"
  local cache=${TDM_CACHE_DIR:-$(tdm_project_root)/cache}
  mkdir -p -- "$cache"
  if ((game_ready == 0)); then
    tdm_log "Downloading the official The Dark Mod installer (about 2.2 MB)."
    tdm_download_verified "$cache/$TDM_LINUX_NAME" "$TDM_LINUX_SIZE" "$TDM_LINUX_SHA256" "$TDM_LINUX_URL" \
      || tdm_die "Could not download a Dark Mod installer zip that matches the checksum."
    tdm_log "Extracting the installer into $dest"
    tdm_unzip "$cache/$TDM_LINUX_NAME" "$dest"
    [[ -f $dest/$TDM_LINUX_EXE_NAME ]] || tdm_die "The installer zip did not contain $TDM_LINUX_EXE_NAME."
    local exe_sha
    exe_sha=$(tdm_sha256 "$dest/$TDM_LINUX_EXE_NAME")
    [[ ${exe_sha,,} == "$TDM_LINUX_EXE_SHA256" ]] || tdm_die "$TDM_LINUX_EXE_NAME did not match the official checksum."
    tdm_log "Installing The Dark Mod $TDM_RELEASE_LABEL into $dest"
    tdm_run_installer "$dest"
    chmod +x "$dest/$TDM_GAME_EXE_NAME" || true
    tdm_is_install "$dest" || tdm_die "The installer finished, but $TDM_GAME_EXE_NAME is missing from $dest."
  else
    tdm_log "Using existing The Dark Mod at $dest"
  fi
  printf '%s\n' "$TDM_RELEASE_ID" >"$dest/the-dark-mod-release.txt"
  LOCAL_CONF[TDM_INSTALL]=$dest
  tdm_write_local_env "$(tdm_config_dir)/local.env"
  install_desktop "$dest"
  warn_missing_libs "$dest"
  cat <<EOF
Launcher: The Dark Mod
Game folder: $dest
Installer:   $dest/$TDM_LINUX_EXE_NAME
Community missions: in the game, open New Mission, then download a mission.
Each mission is usually 10 MB to 400 MB.
EOF
}

main "$@"
