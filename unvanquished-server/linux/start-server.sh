#!/usr/bin/env bash
# Start the dedicated Unvanquished server in the foreground.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

if [[ $(id -u) -eq 0 ]]; then
  unv_die "Refusing to run the game server as root."
fi

UNV_CLI_MAP=""
if [[ ${1:-} == "--map" ]]; then
  UNV_CLI_MAP=${2:-}
  [[ -n $UNV_CLI_MAP ]] || unv_die "Pass a map name after --map."
elif [[ -n ${1:-} ]]; then
  UNV_CLI_MAP=$1
fi

unv_read_server_config
install=$(unv_local UNV_INSTALL)
[[ -n $install ]] || unv_die "UNV_INSTALL is empty. Run setup."
unv_is_install "$install" || unv_die "No Unvanquished install at $install."

bin=$(unv_server_bin "$install") || unv_die "The Linux server binary was not found in $install."
unv_render_files "$install"

pidfile=$(unv_pid_file "$install")
if [[ -f $pidfile ]]; then
  old=$(tr -d '[:space:]' <"$pidfile" || true)
  if [[ -n $old ]] && kill -0 "$old" 2>/dev/null; then
    unv_log "The server is already running (pid $old)."
    exit 0
  fi
fi

missing=""
maps_text=$(unv_map_list "$(unv_cfg maps "")")
while IFS= read -r map; do
  [[ -n $map ]] || continue
  if ! unv_map_present "$install" "$map"; then
    missing+="$map "
  fi
done <<<"$maps_text"
if [[ -n $missing ]]; then
  unv_die "These maps are not in pkg: ${missing% }"
fi
while IFS= read -r map; do
  [[ -n $map ]] || continue
  if ! unv_map_present "$install" "$map"; then
    unv_log "Community map $map is listed but its package is missing. Leaving it out of this start."
  fi
done < <(unv_present_community_maps "$install")

home=$(unv_home_path "$install" home-server)
port=$(unv_cfg port 27960)
unv_log "Starting $bin"
unv_log "Game folder: $install"
unv_log "Bots fill Humans and Aliens after the first map loads."
printf '%s\n' "$$" >"$pidfile"
cd -- "$install"
exec "$bin" -homepath "$home" -pakpath "$install/pkg" -set fs_extrapaks alienswarm -set net_port "$port" -set net_port6 "$port" +exec server.cfg
