#!/usr/bin/env bash
# Start the game client and connect to the configured server.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

et_read_server_config
install=$(et_local ET_INSTALL)
et_is_install "$install" || et_die "No ET: Legacy install at $install."
client=$(et_client_bin "$install") || et_die "The Linux client was not found in $install."
et_render_files "$install"
host=$(et_cfg join_host "127.0.0.1")
port=$(et_cfg port 27960)
pass=$(et_local GAME_PASSWORD)
home=$(et_home_path "$install" home-client)
et_log "Starting ET: Legacy. It will connect to ${host}:${port}."
et_log "The match is already filled with Omni-bot players."
cd -- "$install"
exec "$client" +set fs_basepath "$install" +set fs_homepath "$home" +set password "$pass" +connect "${host}:${port}"
