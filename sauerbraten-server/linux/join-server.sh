#!/usr/bin/env bash
# Start the game client and connect to the configured server.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

sauer_read_server_config
install=$(sauer_local SAUER_INSTALL)
sauer_is_install "$install" || sauer_die "No Sauerbraten install at $install."
client=$(sauer_client_bin "$install") || sauer_die "The Linux client was not found in $install."
sauer_render_files "$install"
host=$(sauer_cfg join_host "127.0.0.1")
port=$(sauer_cfg port 28785)
sauer_log "Starting Sauerbraten. It will connect to ${host}:${port}."
sauer_log "Bots are added a couple of seconds after the map loads."
cd -- "$install"
exec "$client" -x"exec home-join.cfg"
