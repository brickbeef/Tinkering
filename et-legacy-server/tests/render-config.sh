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
cp "$ROOT/config/omni-bot.cfg.template" "$tmp/omni-bot.cfg.template"
cp "$ROOT/config/et_botnames_ext.gm.template" "$tmp/et_botnames_ext.gm.template"
cp "$ROOT/config/et_autoexec_user.gm.template" "$tmp/et_autoexec_user.gm.template"
cat >"$tmp/local.env" <<'EOF'
ET_INSTALL=/tmp/et-test
ADMIN_PASSWORD=AdminPass1234567890
GAME_PASSWORD=GamePass1234567890
PASSWORDS_SHOWN=1
EOF

ET_CONFIG_DIR=$tmp
ET_PROJECT_ROOT=$ROOT
export ET_CONFIG_DIR ET_PROJECT_ROOT
sed -i 's/^start_map=random$/start_map=oasis/' "$tmp/server.conf"
et_load_conf_file "$tmp/server.conf" server
et_load_conf_file "$tmp/local.env" local

game=$tmp/game
et_render_files "$game"
init=$game/etmain/home-server.cfg
omni=$game/legacy/omni-bot/et/user/omni-bot.cfg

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

require 'set sv_advert "0"' "$init"
require 'set dedicated "1"' "$init"
require 'set sv_master1 ""' "$init"
require 'set net_port "27960"' "$init"
require 'set sv_maxclients "20"' "$init"
require 'set g_doWarmup "0"' "$init"
require 'set g_warmup "0"' "$init"
require 'set match_minplayers "0"' "$init"
require 'set g_minGameClients "0"' "$init"
require 'set omnibot_flags "0"' "$init"
require 'set g_password "GamePass1234567890"' "$init"
require 'set rconpassword "AdminPass1234567890"' "$init"
require 'set sv_hostname "Home ET"' "$init"
require 'set omnibot_enable "1"' "$init"
require 'bot maxbots 18' "$init"
require 'bot difficulty 4' "$init"
require 'map oasis' "$init"
require 'map fueldump' "$init"
reject 'set sv_advert "1"' "$init"
reject '__' "$init"
reject '__' "$omni"

require 'MaxBots                        = 18' "$omni"
require 'MinBots                        = -1' "$omni"
require 'CountSpectators                = 0' "$omni"
require 'SleepBots                      = 0' "$omni"
require 'CurrentDifficulty              = 4' "$omni"
require 'moveskill                      = 3' "$omni"
require 'AxisBots["Panzerfaust"]' "$game/legacy/omni-bot/et/scripts/et_botnames_ext.gm"
require 'global MAP_TALK = true;' "$game/legacy/omni-bot/et/scripts/et_autoexec_user.gm"

# advertise=true registers with the master server.
sed -i 's/^advertise=false$/advertise=true/' "$tmp/server.conf"
et_load_conf_file "$tmp/server.conf" server
et_render_files "$game"
require 'set sv_advert "1"' "$init"
require 'set dedicated "2"' "$init"
require 'set sv_master1 "etmaster.idsoftware.com"' "$init"

# bot_count=0 turns Omni-bot off.
sed -i 's/^advertise=true$/advertise=false/' "$tmp/server.conf"
sed -i 's/^bot_count=18$/bot_count=0/' "$tmp/server.conf"
et_load_conf_file "$tmp/server.conf" server
et_render_files "$game"
require 'set omnibot_enable "0"' "$init"
require 'bot maxbots -1' "$init"
require 'MaxBots                        = -1' "$omni"

# A bad map name is rejected.
sed -i 's/^bot_count=0$/bot_count=18/' "$tmp/server.conf"
printf 'maps=oasis,bad map\n' >>"$tmp/server.conf"
et_load_conf_file "$tmp/server.conf" server
if ( et_validate >/dev/null 2>&1 ); then
  echo "bad map was accepted" >&2
  exit 1
fi

# Restore maps and check random / override start maps.
sed -i 's/^maps=oasis,bad map$/maps=oasis,battery,goldrush,radar,railgun,fueldump/' "$tmp/server.conf"
sed -i 's/^start_map=oasis$/start_map=random/' "$tmp/server.conf"
et_load_conf_file "$tmp/server.conf" server
et_render_files "$game"
d1=$(grep -E '^set d1 ' "$init")
start_map=""
for candidate in oasis battery goldrush radar railgun fueldump; do
  if [[ $d1 == *"map $candidate ;"* ]]; then
    start_map=$candidate
    break
  fi
done
[[ -n $start_map ]] || {
  echo "random start map was not in maps: $d1" >&2
  exit 1
}

# shellcheck disable=SC2034
SERVER_CONF[start_map]=radar
et_render_files "$game"
require 'map radar' "$init"
d1=$(grep -E '^set d1 ' "$init")
[[ $d1 == *"map radar ;"* ]] || {
  echo "start_map override did not lead the cycle: $d1" >&2
  exit 1
}

ET_CLI_MAP=fueldump
et_render_files "$game"
d1=$(grep -E '^set d1 ' "$init")
[[ $d1 == *"map fueldump ;"* ]] || {
  echo "cli map override failed: $d1" >&2
  exit 1
}

echo "render checks passed"
