#!/usr/bin/env bash
# Render the shared ini and check the v469 settings, without a game install.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=../linux/lib/common.sh
. "$ROOT/linux/lib/common.sh"

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

fixture=$ROOT/tests/fixtures/releases.json
tag=$(ut_select_stable_tag <"$fixture")
[[ $tag == "v469e" ]] || {
  printf 'expected v469e, got %s\n' "$tag" >&2
  exit 1
}
UT_RELEASES_JSON=$(<"$fixture")
export UT_RELEASES_JSON
resolved=$(ut_resolve_patch linux)
[[ $resolved == v469e$'\t'*Linux-amd64.tar.bz2 ]] || {
  printf 'linux patch resolve failed: %s\n' "$resolved" >&2
  exit 1
}
win=$(ut_resolve_patch windows)
[[ $win == v469e$'\t'*Windows-x86.zip ]] || {
  printf 'windows patch resolve failed: %s\n' "$win" >&2
  exit 1
}
[[ $win != *WindowsXP* ]] || {
  echo "windows resolve picked the XP archive" >&2
  exit 1
}

cp "$ROOT/config/server.conf" "$tmp/server.conf"
cat >"$tmp/local.env" <<'EOF'
UT_INSTALL=/tmp/ut-test
ADMIN_PASSWORD=AdminPass1234567890
GAME_PASSWORD=GamePass1234567890
WEB_ADMIN_USERNAME=utadmin
PASSWORDS_SHOWN=1
EOF

UT_CONFIG_DIR=$tmp
UT_PROJECT_ROOT=$ROOT
export UT_CONFIG_DIR UT_PROJECT_ROOT
sed -i 's/^start_map=random$/start_map=DM-Deck16][/' "$tmp/server.conf"
ut_load_conf_file "$tmp/server.conf" server
ut_load_conf_file "$tmp/local.env" local

sys=$tmp/System64
map=$(ut_render_files "$sys" "SDLDrv.SDLClient")
ini=$sys/TDMServer.ini
user=$sys/TDMUser.ini
[[ $map == 'DM-Deck16][' ]] || {
  echo "unexpected start map: $map" >&2
  exit 1
}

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

require 'DoUplink=False' "$ini"
require 'bEnabled=False' "$ini"
require 'ListenPort=8080' "$ini"
require 'MinPlayers=16' "$ini"
require 'MaxPlayers=18' "$ini"
require 'MaxSpectators=2' "$ini"
require 'bTournament=False' "$ini"
require 'bRequireReady=False' "$ini"
require 'bPlayersMustBeReady=False' "$ini"
require 'bBalanceTeams=True' "$ini"
require 'bPlayersBalanceTeams=True' "$ini"
require 'MapListType=Botpack.TDMmaplist' "$ini"
require 'Maps[0]=DM-Deck16][.unr' "$ini"
require 'AdminPassword=AdminPass1234567890' "$ini"
require 'GamePassword=GamePass1234567890' "$ini"
require 'AdminUsername=utadmin' "$ini"
require 'UseNetMovingBrushTracker=True' "$ini"
require 'bLocalLog=False' "$ini"
require 'bWorldLog=False' "$ini"
require 'master.333networks.com' "$ini"
require 'master.oldunreal.com' "$ini"
require 'master.errorist.eu' "$ini"
require 'ViewportManager=SDLDrv.SDLClient' "$ini"
require 'DefaultServerGame=Botpack.TeamGamePlus' "$ini"
require 'MaxClientRate=10000' "$ini"
reject 'ServerActors=UWeb.WebServer' "$ini"
reject '__' "$ini"
require 'Difficulty=4' "$user"
require 'bAdjustSkill=True' "$user"
require 'BotNames[0]=Loque' "$user"
require 'FavoriteWeapon[0]=BotPack.ShockRifle' "$user"
require 'bAutoTaunt=True' "$user"

# Public list and web admin are one switch each.
# shellcheck disable=SC2034,SC2154
SERVER_CONF[advertise]=true
# shellcheck disable=SC2034,SC2154
SERVER_CONF[web_admin]=true
map=$(ut_render_files "$sys" "WinDrv.WindowsClient")
require 'DoUplink=True' "$ini"
require 'bEnabled=True' "$ini"
require 'ServerActors=UWeb.WebServer' "$ini"
require 'ViewportManager=WinDrv.WindowsClient' "$ini"
reject '__' "$ini"

# start_map=random picks from maps and rotates that map to Maps[0].
# shellcheck disable=SC2034
SERVER_CONF[start_map]=random
map=$(ut_render_files "$sys" "SDLDrv.SDLClient")
case $map in
  'DM-Deck16][' | DM-Fractal | DM-Turbine | DM-Liandri | DM-Codex | DM-Morpheus | DM-Peak | DM-Phobos | DM-HyperBlast | 'DM-Curse][' | DM-Gothic | DM-Conveyor | DM-Tempest | DM-Pressure | DM-Stalwart | DM-Zeto) ;;
  *)
    echo "random start map was not in maps: $map" >&2
    exit 1
    ;;
esac
require "Maps[0]=${map}.unr" "$ini"
require "Map=${map}.unr" "$ini"

# A concrete start_map is honored.
# shellcheck disable=SC2034
SERVER_CONF[start_map]='DM-Fractal'
map=$(ut_render_files "$sys" "SDLDrv.SDLClient")
[[ $map == 'DM-Fractal' ]] || {
  echo "start_map override failed: $map" >&2
  exit 1
}
require 'Maps[0]=DM-Fractal.unr' "$ini"

# A start-server map argument overrides start_map.
UT_CLI_MAP='DM-Turbine'
map=$(ut_render_files "$sys" "SDLDrv.SDLClient")
[[ $map == 'DM-Turbine' ]] || {
  echo "cli map override failed: $map" >&2
  exit 1
}

echo "render-config.sh: ok"
