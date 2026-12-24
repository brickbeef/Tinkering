#!/usr/bin/env bash
# Render the dedicated-server files and check the private-server defaults.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=../linux/lib/common.sh
. "$ROOT/linux/lib/common.sh"

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cp "$ROOT/config/server.conf" "$tmp/server.conf"
cp "$ROOT/config/server.cfg.template" "$tmp/server.cfg.template"
cp "$ROOT/config/maprotation.cfg.template" "$tmp/maprotation.cfg.template"
cp "$ROOT/config/map-default.cfg" "$tmp/map-default.cfg"
cp "$ROOT/config/default.bt" "$tmp/default.bt"
cat >"$tmp/local.env" <<'EOF'
UNV_INSTALL=/tmp/unv-test
ADMIN_PASSWORD=AdminPass1234567890
GAME_PASSWORD=GamePass1234567890
PASSWORDS_SHOWN=1
EOF

UNV_CONFIG_DIR=$tmp
UNV_PROJECT_ROOT=$ROOT
export UNV_CONFIG_DIR UNV_PROJECT_ROOT
unv_load_conf_file "$tmp/server.conf" server
unv_load_conf_file "$tmp/local.env" local

game=$tmp/game
unv_render_files "$game"
init=$game/home-server/config/server.cfg
rotation=$game/home-server/game/maprotation.cfg
mapcfg=$game/home-server/config/map/default.cfg
bt=$game/home-server/game/bots/default.bt

require() {
  grep -q -F -- "$1" "$2" || {
    printf 'missing [%s] in %s\n' "$1" "$2" >&2
    exit 1
  }
}
reject() {
  if grep -q -F -- "$1" "$2"; then
    printf 'unexpected [%s] in %s\n' "$1" "$2" >&2
    exit 1
  fi
}

require 'set server.private 1' "$init"
require 'set sv_networkScope 1' "$init"
require 'set sv_maxclients 16' "$init"
require 'set g_password "GamePass1234567890"' "$init"
require 'set rcon.server.password "AdminPass1234567890"' "$init"
require 'set sv_hostname "Home Unvanquished"' "$init"
require 'set g_bot_defaultFill 4' "$init"
require 'set g_bot_defaultSkill 6' "$init"
require 'set g_bot_skillset_budgetHumans 54' "$init"
require 'set g_bot_skillset_budgetAliens 68' "$init"
require 'set g_bot_grenade 1' "$init"
require 'set g_bot_firebomb 1' "$init"
require 'set g_bot_flamer 1' "$init"
require 'map plat23' "$init"
require 'bot names clear' "$mapcfg"
require 'bot names humans' "$mapcfg"
require 'bot names aliens' "$mapcfg"
require 'action say(' "$bt"
require 'SAY_TEAM' "$bt"
require 'subroutine_fight_or_flight_humans' "$bt"
reject 'set server.private 0' "$init"
reject 'set sv_networkScope 2' "$init"
reject '__' "$init"
reject '__' "$rotation"

require 'bot fill 4 humans 6' "$rotation"
require 'bot fill 4 aliens 6' "$rotation"
require 'plat23' "$rotation"
require 'vega' "$rotation"

# advertise=true registers with the master server and accepts internet packets.
sed -i 's/^advertise=false$/advertise=true/' "$tmp/server.conf"
unv_load_conf_file "$tmp/server.conf" server
unv_render_files "$game"
require 'set server.private 0' "$init"
require 'set sv_networkScope 2' "$init"

# lan_only=false keeps the server private but reachable over a VPN.
sed -i 's/^advertise=true$/advertise=false/' "$tmp/server.conf"
sed -i 's/^lan_only=true$/lan_only=false/' "$tmp/server.conf"
unv_load_conf_file "$tmp/server.conf" server
unv_render_files "$game"
require 'set server.private 1' "$init"
require 'set sv_networkScope 2' "$init"

# bot_count=0 turns bots off.
sed -i 's/^lan_only=false$/lan_only=true/' "$tmp/server.conf"
sed -i 's/^bot_count=4$/bot_count=0/' "$tmp/server.conf"
unv_load_conf_file "$tmp/server.conf" server
unv_render_files "$game"
require 'set g_bot_defaultFill 0' "$init"
reject 'bot fill 4 humans' "$rotation"
reject 'bot fill 4 aliens' "$rotation"

# A bad map name is rejected.
sed -i 's/^bot_count=0$/bot_count=4/' "$tmp/server.conf"
printf 'maps=plat23,bad map\n' >>"$tmp/server.conf"
unv_load_conf_file "$tmp/server.conf" server
if ( unv_validate >/dev/null 2>&1 ); then
  echo "bad map was accepted" >&2
  exit 1
fi

echo "render checks passed"
