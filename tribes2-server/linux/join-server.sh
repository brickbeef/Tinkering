#!/usr/bin/env bash
# Start the local game client and point it at this machine's server.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

if [[ $(id -u) -eq 0 ]]; then
  t2_die "Refusing to run the game client as root."
fi

t2_read_server_config
install=$(t2_local T2_INSTALL)
t2_is_install "$install" || t2_die "No Tribes 2 install at $install."
exe=$(t2_find_exe "$install") || t2_die "Tribes2.exe was not found in $install."
t2_write_join_script "$install"

if [[ -z ${DISPLAY:-} ]]; then
  t2_die "Joining needs a desktop session (DISPLAY is not set). On the Windows PC, use the Join Tribes 2 shortcut instead."
fi

export WINEDEBUG="${WINEDEBUG:--all}"
if [[ -z ${WINEPREFIX:-} && -n ${T2_WINEPREFIX:-} ]]; then
  export WINEPREFIX=$T2_WINEPREFIX
fi
cd -- "$install"
exec wine "$exe" -nologin -mod "$(t2_mod_name)"
