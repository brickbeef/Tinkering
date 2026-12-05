#!/usr/bin/env bash
# Open the local game client on this machine's server.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

ut_read_server_config
install=$(ut_local UT_INSTALL)
client=$(ut_find_client "$install") || ut_die "Could not find the ut client binary in $install."
port=$(ut_cfg port 7777)
pass=$(ut_local GAME_PASSWORD)
sysdir=$(dirname -- "$client")
cd -- "$sysdir"
export LD_LIBRARY_PATH="${sysdir}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$client" "unreal://127.0.0.1:${port}?password=${pass}" -nohomedir
