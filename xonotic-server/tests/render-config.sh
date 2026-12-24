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
cp "$ROOT/config/home-server.cfg.template" "$tmp/home-server.cfg.template"
cp "$ROOT/config/bots-live-lobby.txt" "$tmp/bots-live-lobby.txt"
cat >"$tmp/local.env" <<'EOF'
XONOTIC_INSTALL=/tmp/xon-test
ADMIN_PASSWORD=AdminPass1234567890
PASSWORDS_SHOWN=1
EOF

XON_CONFIG_DIR=$tmp
XON_PROJECT_ROOT=$ROOT
export XON_CONFIG_DIR XON_PROJECT_ROOT
xon_load_conf_file "$tmp/server.conf" server
xon_load_conf_file "$tmp/local.env" local

game=$tmp/game
xon_render_files "$game"
init=$game/home-server/data/server.cfg
bots=$game/home-server/data/bots-live-lobby.txt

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

require 'sv_public 0' "$init"
require 'port 26000' "$init"
require 'maxplayers 16' "$init"
require 'rcon_password "AdminPass1234567890"' "$init"
require 'hostname "Home Xonotic"' "$init"
require 'skill 10' "$init"
require 'skill_auto 0' "$init"
require 'bot_config_file bots-live-lobby.txt' "$init"
require 'bot_prefix ""' "$init"
require 'sv_taunt 1' "$init"
require 'sv_autotaunt 1' "$init"
require 'Brick' "$bots"
require 'RailRat' "$bots"
require 'bot_join_empty 1' "$init"
require 'minplayers 10' "$init"
require 'minplayers_per_team 5' "$init"
require 'g_maplist stormkeep' "$init"
require 'gametype ctf' "$init"
require 'g_maplist dance' "$init"
require 'g_instagib 1' "$init"
require 'g_maplist solarium' "$init"
require 'g_playerstats_gamereport_uri ""' "$init"
require 'sv_weaponstats_file ""' "$init"
reject 'sv_public 1' "$init"
reject '__' "$init"

# advertise=true lists the server.
sed -i 's/^advertise=false$/advertise=true/' "$tmp/server.conf"
xon_load_conf_file "$tmp/server.conf" server
xon_render_files "$game"
require 'sv_public 1' "$init"

# bot_count=0 turns bots off.
sed -i 's/^advertise=true$/advertise=false/' "$tmp/server.conf"
sed -i 's/^bot_count=10$/bot_count=0/' "$tmp/server.conf"
xon_load_conf_file "$tmp/server.conf" server
xon_render_files "$game"
require 'bot_join_empty 0' "$init"
require 'minplayers 0' "$init"
require 'minplayers_per_team 0' "$init"
require 'skill_auto 0' "$init"

# A bad map name is rejected.
sed -i 's/^bot_count=0$/bot_count=10/' "$tmp/server.conf"
printf 'rotation=tdm:stormkeep,tdm:bad map\n' >>"$tmp/server.conf"
xon_load_conf_file "$tmp/server.conf" server
if ( xon_validate >/dev/null 2>&1 ); then
  echo "bad map was accepted" >&2
  exit 1
fi

echo "render checks passed"
