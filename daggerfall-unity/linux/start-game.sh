#!/usr/bin/env bash
# Launch Daggerfall Unity from the folder setup installed.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

envf="$(dfu_config_dir)/local.env"
install=$(dfu_default_game_dir)
if [[ -f $envf ]]; then
  dfu_load_conf_file "$envf"
  saved=$(dfu_local DFU_INSTALL)
  if [[ -n $saved ]]; then
    install=$saved
  fi
fi
dfu_engine_ok "$install" || dfu_die "Daggerfall Unity is not installed at $install. Run linux/setup.sh."
cd -- "$install"
exec "$install/DaggerfallUnity.x86_64"
