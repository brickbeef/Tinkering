#!/usr/bin/env bash
# Start the dedicated Tribes 2 server in the foreground.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

if [[ $(id -u) -eq 0 ]]; then
  t2_die "Refusing to run the game server as root."
fi

T2_CLI_MAP=""
if [[ ${1:-} == "--map" ]]; then
  T2_CLI_MAP=${2:-}
  [[ -n $T2_CLI_MAP ]] || t2_die "Pass a map name after --map."
elif [[ -n ${1:-} ]]; then
  T2_CLI_MAP=$1
fi

t2_read_server_config
install=$(t2_local T2_INSTALL)
[[ -n $install ]] || t2_die "T2_INSTALL is empty. Run setup."
t2_is_install "$install" || t2_die "No Tribes 2 install at $install."

exe=$(t2_find_exe "$install") || t2_die "Tribes2.exe was not found in $install."
if [[ $(t2_bot_pack) == "advbasebots" ]] && ! t2_advbots_present "$install"; then
  t2_die "bot_pack=advbasebots, but the pack is not installed. Run setup again."
fi
map=$(t2_render_files "$install")
nav="$install/terrains/${map}.nav"
if [[ ! -f $nav && ! -f $install/Terrains/${map}.nav && ! -f $install/advbasebots/terrains/${map}.nav ]]; then
  t2_log "warning: terrains/${map}.nav is not a loose file. Bots only play a map that has a navigation graph."
fi

pidfile=$(t2_pid_file "$install")
if [[ -f $pidfile ]]; then
  old=$(tr -d '[:space:]' <"$pidfile" || true)
  if [[ -n $old ]] && kill -0 "$old" 2>/dev/null; then
    t2_log "The server is already running (pid $old)."
    exit 0
  fi
fi

read -r -a args <<<"$(t2_launch_args "$map")"
t2_log "Starting ${args[*]}"
t2_log "Game folder: $install"
printf '%s\n' "$$" >"$pidfile"
cd -- "$install"

export WINEDEBUG="${WINEDEBUG:--all}"
if [[ -z ${WINEPREFIX:-} && -n ${T2_WINEPREFIX:-} ]]; then
  export WINEPREFIX=$T2_WINEPREFIX
fi

if command -v xvfb-run >/dev/null 2>&1; then
  exec xvfb-run -a wine "$exe" "${args[@]}"
fi
t2_log "xvfb-run is not installed. Starting Wine directly."
exec wine "$exe" "${args[@]}"
