#!/usr/bin/env bash
# Start the dedicated Team Deathmatch server in the foreground.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

if [[ $(id -u) -eq 0 ]]; then
  ut_die "Refusing to run the game server as root."
fi

UT_CLI_MAP=""
if [[ ${1:-} == "--map" ]]; then
  UT_CLI_MAP=${2:-}
  [[ -n $UT_CLI_MAP ]] || ut_die "Pass a map name after --map."
elif [[ -n ${1:-} ]]; then
  UT_CLI_MAP=$1
fi

ut_read_server_config
install=$(ut_local UT_INSTALL)
[[ -n $install ]] || ut_die "UT_INSTALL is empty. Run setup."
ut_is_install "$install" || ut_die "No UT99 install at $install."

ucc=$(ut_find_ucc "$install") || ut_die "Could not find the ucc dedicated-server program in $install."
sysdir=$(dirname -- "$ucc")
chmod a+x "$ucc" 2>/dev/null || true

map=$(ut_render_files "$sysdir" "SDLDrv.SDLClient")
if [[ ! -f $install/Maps/${map}.unr ]]; then
  ut_log "warning: Maps/${map}.unr is not in this install. The server will not start that map until the file is there."
fi

pidfile=$(ut_pid_file "$ucc")
if [[ -f $pidfile ]]; then
  old=$(tr -d '[:space:]' <"$pidfile" || true)
  if [[ -n $old ]] && kill -0 "$old" 2>/dev/null; then
    ut_log "The server is already running (pid $old)."
    exit 0
  fi
fi

url=$(ut_server_url "$map")
ut_log "Starting $url"
ut_log "Log: $sysdir/TDMServer.log"
printf '%s\n' "$$" >"$pidfile"
cd -- "$sysdir"
export LD_LIBRARY_PATH="${sysdir}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$ucc" server "$url" ini=TDMServer.ini userini=TDMUser.ini log=TDMServer.log -nohomedir
