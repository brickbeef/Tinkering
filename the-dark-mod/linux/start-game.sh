#!/usr/bin/env bash
# Launch The Dark Mod from the folder setup installed.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

envf="$(tdm_config_dir)/local.env"
install=$(tdm_default_game_dir)
if [[ -f $envf ]]; then
  tdm_load_conf_file "$envf"
  saved=$(tdm_local TDM_INSTALL)
  if [[ -n $saved ]]; then
    install=$saved
  fi
fi
tdm_engine_ok "$install" || tdm_die "The Dark Mod is not installed at $install. Run linux/setup.sh."
cd -- "$install"
exec "$install/$TDM_GAME_EXE_NAME"
