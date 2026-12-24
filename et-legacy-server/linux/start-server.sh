#!/usr/bin/env bash
# Start the dedicated ET: Legacy server in the foreground.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

if [[ $(id -u) -eq 0 ]]; then
  et_die "Refusing to run the game server as root."
fi

ET_CLI_MAP=""
if [[ ${1:-} == "--map" ]]; then
  ET_CLI_MAP=${2:-}
  [[ -n $ET_CLI_MAP ]] || et_die "Pass a map name after --map."
elif [[ -n ${1:-} ]]; then
  ET_CLI_MAP=$1
fi

et_read_server_config
install=$(et_local ET_INSTALL)
[[ -n $install ]] || et_die "ET_INSTALL is empty. Run setup."
et_is_install "$install" || et_die "No ET: Legacy install at $install."

bin=$(et_server_bin "$install") || et_die "The Linux server binary was not found in $install."
et_render_files "$install"

pidfile=$(et_pid_file "$install")
if [[ -f $pidfile ]]; then
  old=$(tr -d '[:space:]' <"$pidfile" || true)
  if [[ -n $old ]] && kill -0 "$old" 2>/dev/null; then
    et_log "The server is already running (pid $old)."
    exit 0
  fi
fi

missing=""
if (($(et_cfg bot_count 18) > 0)); then
  IFS=',' read -r -a items <<<"$(et_cfg maps "")"
  for item in "${items[@]}"; do
    item=${item#"${item%%[![:space:]]*}"}
    item=${item%"${item##*[![:space:]]}"}
    [[ -n $item ]] || continue
    if [[ ! -f $install/legacy/omni-bot/et/nav/${item}.way ]]; then
      missing+="$item "
    fi
  done
  if [[ -n $missing ]]; then
    et_die "These maps have no Omni-bot waypoint file: ${missing% }"
  fi
fi

home=$(et_home_path "$install" home-server)
port=$(et_cfg port 27960)
et_log "Starting $bin"
et_log "Game folder: $install"
et_log "Omni-bot fills the match after the first map loads."
printf '%s\n' "$$" >"$pidfile"
cd -- "$install"
exec "$bin" +set dedicated 1 +set fs_basepath "$install" +set fs_homepath "$home" +set net_port "$port" +exec home-server.cfg
