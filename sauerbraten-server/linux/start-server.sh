#!/usr/bin/env bash
# Start the dedicated Sauerbraten server in the foreground.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

if [[ $(id -u) -eq 0 ]]; then
  sauer_die "Refusing to run the game server as root."
fi

SAUER_CLI_MAP=""
if [[ ${1:-} == "--map" ]]; then
  SAUER_CLI_MAP=${2:-}
  [[ -n $SAUER_CLI_MAP ]] || sauer_die "Pass a map name after --map."
elif [[ -n ${1:-} ]]; then
  SAUER_CLI_MAP=$1
fi

sauer_read_server_config
install=$(sauer_local SAUER_INSTALL)
[[ -n $install ]] || sauer_die "SAUER_INSTALL is empty. Run setup."
sauer_is_install "$install" || sauer_die "No Sauerbraten install at $install."

bin=$(sauer_server_bin "$install") || sauer_die "The Linux server binary was not found in $install."
sauer_render_files "$install"

pidfile=$(sauer_pid_file "$install")
if [[ -f $pidfile ]]; then
  old=$(tr -d '[:space:]' <"$pidfile" || true)
  if [[ -n $old ]] && kill -0 "$old" 2>/dev/null; then
    sauer_log "The server is already running (pid $old)."
    exit 0
  fi
fi

missing=""
rotation=$(sauer_cfg rotation "")
IFS=',' read -r -a items <<<"$rotation"
for item in "${items[@]}"; do
  item=${item#"${item%%[![:space:]]*}"}
  item=${item%"${item##*[![:space:]]}"}
  [[ $item == *:* ]] || continue
  map=${item#*:}
  map=${map//[[:space:]]/}
  if [[ ! -f $install/packages/base/${map}.ogz ]]; then
    missing+="$map "
  fi
done
if [[ -n $missing ]]; then
  sauer_die "These maps are not in packages/base: ${missing% }"
fi

sauer_log "Starting $bin"
sauer_log "Game folder: $install"
sauer_log "Bots are not in the match until a player joins. Use the Join shortcut."
printf '%s\n' "$$" >"$pidfile"
cd -- "$install"
exec "$bin" -gserver-log.txt
