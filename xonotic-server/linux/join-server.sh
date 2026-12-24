#!/usr/bin/env bash
# Start the game client and connect to the configured server.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

xon_read_server_config
install=$(xon_local XONOTIC_INSTALL)
xon_is_install "$install" || xon_die "No Xonotic install at $install."
client=$(xon_client_bin "$install") || xon_die "The Linux client was not found in $install."
xon_render_files "$install"
host=$(xon_cfg join_host "127.0.0.1")
port=$(xon_cfg port 26000)
userdir=$(xon_user_dir "$install" home-client)
xon_log "Starting Xonotic. It will connect to ${host}:${port}."
xon_log "The match is already filled with bots."
cd -- "$install"
exec "$client" -basedir "$install" -userdir "$userdir" +connect "${host}:${port}"
