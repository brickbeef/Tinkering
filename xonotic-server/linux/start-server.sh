#!/usr/bin/env bash
# Start the dedicated Xonotic server in the foreground.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

if [[ $(id -u) -eq 0 ]]; then
  xon_die "Refusing to run the game server as root."
fi

XON_CLI_MAP=""
if [[ ${1:-} == "--map" ]]; then
  XON_CLI_MAP=${2:-}
  [[ -n $XON_CLI_MAP ]] || xon_die "Pass a map name after --map."
elif [[ -n ${1:-} ]]; then
  XON_CLI_MAP=$1
fi

xon_read_server_config
install=$(xon_local XONOTIC_INSTALL)
[[ -n $install ]] || xon_die "XONOTIC_INSTALL is empty. Run setup."
xon_is_install "$install" || xon_die "No Xonotic install at $install."

bin=$(xon_server_bin "$install") || xon_die "The Linux dedicated server was not found in $install."
xon_render_files "$install"

pidfile=$(xon_pid_file "$install")
if [[ -f $pidfile ]]; then
  old=$(tr -d '[:space:]' <"$pidfile" || true)
  if [[ -n $old ]] && kill -0 "$old" 2>/dev/null; then
    xon_log "The server is already running (pid $old)."
    exit 0
  fi
fi

pk3=$(xon_maps_pk3 "$install") || xon_die "The map pack was not found in $install."
missing=""
IFS=',' read -r -a items <<<"$(xon_cfg rotation "")"
for item in "${items[@]}"; do
  item=${item#"${item%%[![:space:]]*}"}
  item=${item%"${item##*[![:space:]]}"}
  [[ $item == *:* ]] || continue
  map=${item#*:}
  map=${map#"${map%%[![:space:]]*}"}
  map=${map%"${map##*[![:space:]]}"}
  if ! xon_map_in_pk3 "$pk3" "$map"; then
    missing+="$map "
  fi
done
if [[ -n $missing ]]; then
  xon_die "These maps are missing from the map pack, or have no waypoints: ${missing% }"
fi

userdir=$(xon_user_dir "$install" home-server)
maxplayers=$(xon_cfg max_clients 18)
xon_log "Starting $bin"
xon_log "Game folder: $install"
xon_log "Bots fill the match after the first map loads."
printf '%s\n' "$$" >"$pidfile"
cd -- "$install"
exec "$bin" -basedir "$install" -userdir "$userdir" +set maxplayers "$maxplayers" +serverconfig server.cfg
