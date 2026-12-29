#!/usr/bin/env bash
# Render the dedicated-server files and check the private-server defaults.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=../linux/lib/common.sh
. "$ROOT/linux/lib/common.sh"

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

for name in server.conf server.cfg.template maprotation.cfg.template map-default.cfg \
  default.bt chatter.bt home_attack.bt home_defend.bt home_build.bt home_follow.bt \
  bot-orders.cfg community-maps.tsv; do
  cp "$ROOT/config/$name" "$tmp/$name"
done
cat >"$tmp/local.env" <<'EOF'
UNV_INSTALL=/tmp/unv-test
ADMIN_PASSWORD=AdminPass1234567890
GAME_PASSWORD=GamePass1234567890
PASSWORDS_SHOWN=1
EOF

UNV_CONFIG_DIR=$tmp
UNV_PROJECT_ROOT=$ROOT
export UNV_CONFIG_DIR UNV_PROJECT_ROOT
sed -i 's/^start_map=random$/start_map=plat23/' "$tmp/server.conf"
unv_load_conf_file "$tmp/server.conf" server
unv_load_conf_file "$tmp/local.env" local

game=$tmp/game
unv_render_files "$game"
unv_write_client_files "$game"
init=$game/home-server/config/server.cfg
rotation=$game/home-server/game/maprotation.cfg
mapcfg=$game/home-server/config/map/default.cfg
squad=$game/home-server/config/squad.cfg
bt=$game/home-server/game/bots/default.bt
chatter=$game/home-server/game/bots/chatter.bt
orders=$game/home-client/config/bot-orders.cfg
attack=$game/home-server/game/bots/home_attack.bt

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
require 'set sv_maxclients 20' "$init"
require 'set g_doWarmup 0' "$init"
require 'set g_warmup 0' "$init"
require 'set g_maxGameClients 0' "$init"
require 'set g_password "GamePass1234567890"' "$init"
require 'set rcon.server.password "AdminPass1234567890"' "$init"
require 'set sv_hostname "Home Unvanquished"' "$init"
require 'set g_bot_defaultFill 0' "$init"
require 'set g_teamForceBalance 0' "$init"
require 'set g_bot_defaultSkill 6' "$init"
require 'set g_bot_skillset_budgetHumans 54' "$init"
require 'set g_bot_skillset_budgetAliens 68' "$init"
require 'set g_bot_grenade 1' "$init"
require 'set g_bot_firebomb 1' "$init"
require 'set g_bot_flamer 1' "$init"
require 'set g_bot_navgen_onDemand 1' "$init"
require 'preset presets/gameplay/vampire.cfg' "$init"
require 'set g_BPVampire on' "$init"
require 'set g_maxMiners 1' "$init"
require 'set g_BPBudgetPerMiner 0' "$init"
require 'set g_BPInitialBudget 120' "$init"
require 'map plat23' "$init"
require 'bot names clear' "$mapcfg"
require 'bot names humans "Brick" "Beef" "PubCrawl" "LanLord" "Fragbait" "Campfire"' "$mapcfg"
require 'bot names aliens "Skulk" "Fade" "Onos" "HiveMind" "WallWalk" "Gorge" "Lerk" "Shade"' "$mapcfg"
require 'delay squad1 6s exec squad.cfg' "$mapcfg"
require 'bot behavior Brick home_build' "$squad"
require 'bot behavior Beef home_defend' "$squad"
require 'bot behavior PubCrawl home_attack' "$squad"
require 'bot behavior LanLord home_attack' "$squad"
require 'bot behavior Campfire home_attack' "$squad"
require 'bot behavior Fade home_defend' "$squad"
require 'bot behavior Shade home_attack' "$squad"
require 'behavior chatter' "$bt"
require 'action say(' "$chatter"
require 'SAY_TEAM' "$chatter"
require 'subroutine_fight_or_flight_humans' "$bt"
require 'behavior attack' "$attack"
require 'set g_bot_buildHumans 1' "$init"
require 'set g_bot_buildAliens 1' "$init"
require 'set g_bot_buildNumEggs 6' "$init"
require 'set g_bot_buildNumTelenodes 3' "$init"
require 'set g_friendlyFireHumanMultiplier 0' "$init"
require 'set g_friendlyFireAlienMultiplier 0' "$init"
require 'set g_friendlyBuildableFire 0' "$init"
require 'levelTime >= 12000' "$bt"
reject 'levelTime >= 60000' "$bt"
reject 'numUsersInTeam' "$bt"
require 'percentHealth( E_H_REACTOR )' "$bt"
require 'percentHealth( E_A_OVERMIND )' "$bt"
require 'moveTo( E_H_REACTOR' "$bt"
require 'set unv_bot_skill 6' "$orders"
defend=$game/home-server/game/bots/home_defend.bt
build=$game/home-server/game/bots/home_build.bt
follow=$game/home-server/game/bots/home_follow.bt
require 'behavior chatter' "$defend"
require 'behavior chatter' "$build"
require 'behavior chatter' "$follow"
require 'percentHealth( E_H_REACTOR )' "$attack"
require 'percentHealth( E_A_OVERMIND )' "$defend"
require 'action repair' "$build"
require 'numOurBuildings( E_H_SPAWN ) == 0' "$build"
require 'behavior build' "$build"
require 'behavior defend' "$defend"
require 'bind KP_1 "tactic follow 1"' "$orders"
require 'bind KP_4 "tactic build"' "$orders"
require 'bind KP_6 "rcon listbots"' "$orders"
require 'bind KP_8 "rcon navgen missing"' "$orders"
require 'bind F5 "tactic follow 1' "$orders"
require 'bind F6 "tactic attack' "$orders"
require 'bind F7 "tactic defend' "$orders"
require 'bind F8 "tactic build' "$orders"
require 'bind F9 "tactic stay_here' "$orders"
require 'bind F10 "tactic default' "$orders"
require 'bind F12 "rcon nextmap' "$orders"
require 'bind PGUP "unv_skill_up"' "$orders"
require 'bind PGDN "unv_skill_down"' "$orders"
require 'bind INS "unv_skill_normal"' "$orders"
reject 'set server.private 0' "$init"
reject 'set sv_networkScope 2' "$init"
reject '__' "$init"
reject '__' "$rotation"
reject '__' "$mapcfg"

require 'bot fill 6 humans 6' "$rotation"
require 'bot fill 12 aliens 6' "$rotation"
require 'plat23' "$rotation"
require 'vega' "$rotation"
reject 'karith' "$rotation"

mkdir -p -- "$game/pkg"
printf 'dep\n' >"$game/pkg/res-tremulous_1.2.3.dpk"
printf 'map\n' >"$game/pkg/map-karith_1.2.2.dpk"
printf 'map\n' >"$game/pkg/map-atcshd_1.2.2.dpk"
unv_render_files "$game"
require 'karith' "$rotation"
require 'atcshd' "$rotation"
require 'plat23' "$rotation"

# start_map=random picks from the full rotation, including community maps.
sed -i 's/^start_map=plat23$/start_map=random/' "$tmp/server.conf"
unv_load_conf_file "$tmp/server.conf" server
unv_render_files "$game"
start_line=$(grep -E '^map ' "$init" | tail -n 1)
start_map=${start_line#map }
case $start_map in
  plat23 | parpax | yocto | chasm | antares | vega | karith | atcshd) ;;
  *)
    echo "random start map was not in the rotation: $start_map" >&2
    exit 1
    ;;
esac
first_rotation=$(awk '/^  [A-Za-z0-9_-]+/ { print $1; exit }' "$rotation")
[[ $first_rotation == "$start_map" ]] || {
  echo "rotation did not start on $start_map (got $first_rotation)" >&2
  exit 1
}

# A concrete start_map is honored, including a community map.
sed -i 's/^start_map=random$/start_map=karith/' "$tmp/server.conf"
unv_load_conf_file "$tmp/server.conf" server
unv_render_files "$game"
require 'map karith' "$init"
first_rotation=$(awk '/^  [A-Za-z0-9_-]+/ { print $1; exit }' "$rotation")
[[ $first_rotation == "karith" ]] || {
  echo "community start map did not lead the rotation: $first_rotation" >&2
  exit 1
}

# A start-server map argument overrides start_map.
UNV_CLI_MAP=vega
unv_render_files "$game"
require 'map vega' "$init"
unset UNV_CLI_MAP
sed -i 's/^start_map=karith$/start_map=plat23/' "$tmp/server.conf"
unv_load_conf_file "$tmp/server.conf" server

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
sed -i 's/^bot_count=8$/bot_count=0/' "$tmp/server.conf"
unv_load_conf_file "$tmp/server.conf" server
unv_render_files "$game"
require 'set g_bot_defaultFill 0' "$init"
reject 'bot fill 6 humans' "$rotation"
reject 'bot fill 12 aliens' "$rotation"

# mining mode, uniform squads, and stock maps only.
sed -i 's/^bot_count=0$/bot_count=8/' "$tmp/server.conf"
sed -i 's/^gameplay_mode=vampire$/gameplay_mode=mining/' "$tmp/server.conf"
sed -i 's/^bot_squad_mode=mixed$/bot_squad_mode=uniform/' "$tmp/server.conf"
sed -i 's/^community_maps=true$/community_maps=false/' "$tmp/server.conf"
unv_load_conf_file "$tmp/server.conf" server
unv_render_files "$game"
require 'preset presets/gameplay/mining.cfg' "$init"
require 'set g_BPVampire off' "$init"
require 'set g_maxMiners -1' "$init"
require 'set g_BPBudgetPerMiner 50' "$init"
require 'set g_BPInitialBudget 80' "$init"
reject 'karith' "$rotation"
require 'bot names humans "Brick" "Beef" "PubCrawl" "LanLord" "Fragbait"' "$mapcfg"
reject 'delay squad1' "$mapcfg"
require 'bot_squad_mode=uniform' "$squad"
reject 'bot behavior Brick' "$squad"

# A bad map name is rejected.
sed -i 's/^bot_count=8$/bot_count=8/' "$tmp/server.conf"
printf 'maps=plat23,bad map\n' >>"$tmp/server.conf"
unv_load_conf_file "$tmp/server.conf" server
if ( unv_validate >/dev/null 2>&1 ); then
  echo "bad map was accepted" >&2
  exit 1
fi

echo "render checks passed"
