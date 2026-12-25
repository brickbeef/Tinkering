#!/usr/bin/env bash
# Start the dedicated UT2004 server in the foreground.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

if [[ $(id -u) -eq 0 ]]; then
  u4_die "Refusing to run the game server as root."
fi

U4_CLI_HELP=0
u4_parse_start_args "$@"
if ((U4_CLI_HELP)); then
  cat <<'EOF'
Usage: start-server.sh [--preset NAME] [--map MAP]
       start-server.sh MAP

  --preset NAME   space-hulk-invasion or space-hulk-assault for this launch
  --map MAP       start on this map
EOF
  exit 0
fi

u4_read_server_config
install=$(u4_local UT_INSTALL)
[[ -n $install ]] || u4_die "UT_INSTALL is empty. Run setup."
u4_is_install "$install" || u4_die "No UT2004 install at $install."

ucc=$(u4_find_ucc "$install") || u4_die "Could not find the UCC dedicated-server program in $install."
sysdir=$(dirname -- "$ucc")
chmod a+x "$ucc" 2>/dev/null || true
u4_install_smarter_bots "$sysdir"

map=$(u4_render_files "$sysdir" "SDLDrv.SDLClient")
maps=$(u4_maps_dir "$install")
if [[ ! -f $maps/${map}.ut2 ]]; then
  found=$(find "$maps" -maxdepth 1 -iname "${map}.ut2" | head -n 1 || true)
  if [[ -z $found ]]; then
    u4_log "warning: ${map}.ut2 is not in this install. The server will not start that map until the file is there."
  fi
fi

pidfile=$(u4_pid_file "$sysdir")
if [[ -f $pidfile ]]; then
  old=$(tr -d '[:space:]' <"$pidfile" || true)
  if [[ -n $old ]] && kill -0 "$old" 2>/dev/null; then
    u4_log "The server is already running (pid $old)."
    exit 0
  fi
fi

url=$(u4_server_url "$map")
u4_log "Starting $url"
u4_log "Log: $sysdir/HomeServer.log"
printf '%s\n' "$$" >"$pidfile"
cd -- "$sysdir"
export LD_LIBRARY_PATH="${sysdir}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$ucc" server "$url" ini=HomeServer.ini userini=HomeUser.ini log=HomeServer.log -nohomedir
