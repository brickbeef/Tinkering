#!/usr/bin/env bash
# Render the shared ini and check the private-server defaults, without a game install.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=../linux/lib/common.sh
. "$ROOT/linux/lib/common.sh"

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

fixture=$ROOT/tests/fixtures/releases.json
tag=$(u4_select_patch_tag <"$fixture")
[[ $tag == "3374-rc3" ]] || {
  printf 'expected 3374-rc3, got %s\n' "$tag" >&2
  exit 1
}
UT2004_RELEASES_JSON=$(<"$fixture")
export UT2004_RELEASES_JSON
resolved=$(u4_resolve_patch linux)
[[ $resolved == 3374-rc3$'\t'*Linux-*.tar.bz2 ]] || {
  printf 'linux patch resolve failed: %s\n' "$resolved" >&2
  exit 1
}
win=$(u4_resolve_patch windows)
[[ $win == 3374-rc3$'\t'*Windows-*.zip ]] || {
  printf 'windows patch resolve failed: %s\n' "$win" >&2
  exit 1
}

cp "$ROOT/config/server.conf" "$tmp/server.conf"
cp "$ROOT/config/HomeServer.ini.template" "$tmp/HomeServer.ini.template"
cp "$ROOT/config/HomeUser.ini.template" "$tmp/HomeUser.ini.template"
cat >"$tmp/local.env" <<'EOF'
UT_INSTALL=/tmp/ut2004-test
ADMIN_PASSWORD=AdminPass1234567890
GAME_PASSWORD=GamePass1234567890
PASSWORDS_SHOWN=1
EOF

UT2004_CONFIG_DIR=$tmp
UT2004_PROJECT_ROOT=$ROOT
HOME=$tmp/home
export UT2004_CONFIG_DIR UT2004_PROJECT_ROOT HOME
mkdir -p -- "$HOME"
sed -i 's/^start_map=random$/start_map=ONS-Torlan/' "$tmp/server.conf"
u4_load_conf_file "$tmp/server.conf" server
u4_load_conf_file "$tmp/local.env" local

sys=$tmp/System
map=$(u4_render_files "$sys" "SDLDrv.SDLClient")
ini=$sys/HomeServer.ini
user=$sys/HomeUser.ini
[[ $map == 'ONS-Torlan' ]] || {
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
require 'UplinkToGamespy=False' "$ini"
require 'bEnabled=False' "$ini"
require 'ListenPort=8080' "$ini"
require 'MinPlayers=16' "$ini"
require 'MaxPlayers=18' "$ini"
require 'MaxSpectators=2' "$ini"
require 'bPlayersMustBeReady=False' "$ini"
require 'GameDifficulty=4' "$ini"
require '[XGame.TeamRedConfigured]' "$ini"
require '[XGame.TeamBlueConfigured]' "$ini"
require '[XGame.DMRosterConfigured]' "$ini"
require 'Characters="Gorge"' "$ini"
require 'Characters="Malcolm"' "$ini"
require 'Characters="Frostbite"' "$ini"
require 'Characters="Outlaw"' "$ini"
reject 'ServerActors=SmarterBots.SmarterBots' "$ini"
require 'DefaultServerGame=Onslaught.ONSOnslaughtGame' "$ini"
require 'Maps=ONS-Torlan?LinkSetup=Default' "$ini"
require 'AdminName=Admin' "$ini"
require 'AdminPassword=AdminPass1234567890' "$ini"
url=$(u4_server_url "$map")
[[ $url == *'QuickStart=True'* && $url == *'NumBots=16'* && $url == *'GameDifficulty=4'* ]] || {
  echo "server url missing bot options: $url" >&2
  exit 1
}
[[ $url == *'RedTeam=XGame.TeamRedConfigured'* && $url == *'BlueTeam=XGame.TeamBlueConfigured'* && $url == *'DMTeam=XGame.DMRosterConfigured'* ]] || {
  echo "server url missing configured roster: $url" >&2
  exit 1
}
require 'GamePassword=GamePass1234567890' "$ini"
require 'ut2004master.333networks.com' "$ini"
require 'ServerActors=IpDrv.MasterServerLauncher' "$ini"
require 'ViewportManager=SDLDrv.SDLClient' "$ini"
require 'bEnableVoiceChat=True' "$ini"
require 'bAllowTaunts=True' "$ini"
reject 'ServerActors=UWeb.WebServer' "$ini"
reject '__' "$ini"
require 'bAutoTaunt=True' "$user"
require 'bNoVoiceTaunts=False' "$user"
require 'bNoVoiceMessages=False' "$user"
require 'GameDifficulty=4' "$user"

cat >"$sys/User.ini" <<'EOF'
[Engine.PlayerController]
bNoVoiceMessages=True
bNoVoiceTaunts=True
bNoAutoTaunts=True
bAutoTaunt=False
bNoMatureLanguage=True
EOF
u4_enable_client_voice "$sys"
require 'bNoVoiceTaunts=False' "$sys/User.ini"
require 'bAutoTaunt=True' "$sys/User.ini"
[[ -f $sys/User.ini.ut2004-server.bak ]] || {
  echo "User.ini backup was not created" >&2
  exit 1
}

printf 'mock\n' >"$sys/SmarterBots.u"
u4_render_files "$sys" "SDLDrv.SDLClient" >/dev/null
require 'ServerActors=SmarterBots.SmarterBots' "$ini"

# Public list, web admin, and CTF are one switch each.
# shellcheck disable=SC2034
SERVER_CONF[advertise]=true
# shellcheck disable=SC2034
SERVER_CONF[web_admin]=true
# shellcheck disable=SC2034
SERVER_CONF[game_type]=ctf
# shellcheck disable=SC2034
SERVER_CONF[start_map]=CTF-FaceClassic
map=$(u4_render_files "$sys" "WinDrv.WindowsClient")
require 'DoUplink=True' "$ini"
require 'bEnabled=True' "$ini"
require 'ServerActors=UWeb.WebServer' "$ini"
require 'DefaultServerGame=XGame.xCTFGame' "$ini"
require 'Maps=CTF-FaceClassic' "$ini"
require 'GoalScore=3' "$ini"
require 'ViewportManager=WinDrv.WindowsClient' "$ini"
[[ $map == 'CTF-FaceClassic' ]] || {
  echo "unexpected ctf start map: $map" >&2
  exit 1
}

# shellcheck disable=SC2034
SERVER_CONF[game_type]=not-a-mode
if ( u4_validate >/dev/null 2>&1 ); then
  echo "bad game_type was accepted" >&2
  exit 1
fi

# Restore onslaught and check random / override start maps.
# shellcheck disable=SC2034
SERVER_CONF[game_type]=onslaught
# shellcheck disable=SC2034
SERVER_CONF[start_map]=random
map=$(u4_render_files "$sys" "SDLDrv.SDLClient")
case $map in
  ONS-Torlan | ONS-ArcticStronghold | ONS-Crossfire | ONS-Dria | ONS-Severance | ONS-RedPlanet | ONS-FrostBite | ONS-Primeval) ;;
  *)
    echo "random start map was not in the onslaught rotation: $map" >&2
    exit 1
    ;;
esac
require "Map=${map}.ut2" "$ini"
require "Maps=${map}?LinkSetup=Default" "$ini"

# shellcheck disable=SC2034
SERVER_CONF[start_map]=ONS-Dria
map=$(u4_render_files "$sys" "SDLDrv.SDLClient")
[[ $map == 'ONS-Dria' ]] || {
  echo "start_map override failed: $map" >&2
  exit 1
}

U4_CLI_MAP=ONS-Crossfire
map=$(u4_render_files "$sys" "SDLDrv.SDLClient")
[[ $map == 'ONS-Crossfire' ]] || {
  echo "cli map override failed: $map" >&2
  exit 1
}

echo "render-config.sh: ok"
