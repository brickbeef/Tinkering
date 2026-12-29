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
unv_write_client_files "$install"
host=$(unv_cfg join_host "127.0.0.1")
port=$(unv_cfg port 27960)
pass=$(unv_local GAME_PASSWORD)
admin=$(unv_local ADMIN_PASSWORD)
home=$(unv_home_path "$install" home-client)
unv_log "Starting Unvanquished. It will connect to ${host}:${port}."
unv_log "The match is already filled with bots on Humans and Aliens."
unv_log "Bot orders: F5 follow, F6 attack, F7 defend, F8 build, F9 stay here, F10 default. F12 skips the map."
unv_log "Bot skill: Page Up raises it, Page Down lowers it, Insert returns it to 6. The numpad binds still work."
cd -- "$install"
exec "$client" -homepath "$home" -pakpath "$install/pkg" -set fs_extrapaks alienswarm -set password "$pass" -set rcon.client.password "$admin" +exec bot-orders.cfg +connect "${host}:${port}"
