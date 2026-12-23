#!/usr/bin/env bash
# Start the game client and connect to the configured server.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

unv_read_server_config
install=$(unv_local UNV_INSTALL)
unv_is_install "$install" || unv_die "No Unvanquished install at $install."
client=$(unv_client_bin "$install") || unv_die "The Linux client was not found in $install."
unv_render_files "$install"
host=$(unv_cfg join_host "127.0.0.1")
port=$(unv_cfg port 27960)
pass=$(unv_local GAME_PASSWORD)
home=$(unv_home_path "$install" home-client)
unv_log "Starting Unvanquished. It will connect to ${host}:${port}."
unv_log "The match is already filled with bots on Humans and Aliens."
cd -- "$install"
exec "$client" -homepath "$home" -pakpath "$install/pkg" -set password "$pass" +connect "${host}:${port}"
