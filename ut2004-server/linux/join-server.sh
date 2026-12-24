#!/usr/bin/env bash
# Open the local game client on this machine's server.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

u4_read_server_config
install=$(u4_local UT_INSTALL)
client=$(u4_find_client "$install") || u4_die "Could not find the UT2004 client binary in $install."
sysdir=$(dirname -- "$client")
u4_render_files "$sysdir" "SDLDrv.SDLClient" >/dev/null
u4_enable_client_voice "$sysdir"
host=$(u4_cfg join_host "127.0.0.1")
port=$(u4_cfg port 7777)
pass=$(u4_local GAME_PASSWORD)
cd -- "$sysdir"
export LD_LIBRARY_PATH="${sysdir}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
# HomeUser.ini is not a full User.ini. Join unmutes the voice keys in User.ini.
exec "$client" "${host}:${port}?password=${pass}" -nohomedir
