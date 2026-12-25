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
require 'Private match. Bots fill in until friends arrive.' "$ini"
require 'ArenaWeaponClassName=XWeapons.Minigun' "$ini"
require 'DefaultServerGame=Onslaught.ONSOnslaughtGame' "$ini"
reject 'mutator=' "$ini"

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

# Invasion is a first-class mode and does not change the default Onslaught match.
# shellcheck disable=SC2034
SERVER_CONF[game_type]=invasion
# shellcheck disable=SC2034
SERVER_CONF[preset]=
# shellcheck disable=SC2034
SERVER_CONF[maps]=
# shellcheck disable=SC2034
SERVER_CONF[start_map]=DM-Deck17
# shellcheck disable=SC2034
SERVER_CONF[mutators]=
# shellcheck disable=SC2034
SERVER_CONF[invasion_profile]=stock
map=$(u4_render_files "$sys" "SDLDrv.SDLClient")
[[ $map == 'DM-Deck17' ]] || {
  echo "unexpected invasion start map: $map" >&2
  exit 1
}
require 'DefaultServerGame=SkaarjPack.Invasion' "$ini"
require 'Maps=DM-Deck17' "$ini"
require '[SkaarjPack.Invasion]' "$ini"
require 'WaveMaxMonsters=16' "$ini"
require 'bWeaponStay=True' "$ini"
url=$(u4_server_url "$map")
[[ $url == *'game=SkaarjPack.Invasion'* ]] || {
  echo "invasion url missing game class: $url" >&2
  exit 1
}

# Space Hulk Invasion preset: horde waves, squad size, Arena minigun, industrial maps.
# shellcheck disable=SC2034
SERVER_CONF[preset]=space-hulk-invasion
# shellcheck disable=SC2034
SERVER_CONF[game_type]=onslaught
# shellcheck disable=SC2034
SERVER_CONF[maps]=
# shellcheck disable=SC2034
SERVER_CONF[min_players]=16
# shellcheck disable=SC2034
SERVER_CONF[max_players]=18
# shellcheck disable=SC2034
SERVER_CONF[bot_skill]=4
# shellcheck disable=SC2034
SERVER_CONF[time_limit]=20
# shellcheck disable=SC2034
SERVER_CONF[server_name]='Home UT2004'
# shellcheck disable=SC2034
SERVER_CONF[mutators]=
# shellcheck disable=SC2034
SERVER_CONF[start_map]=DM-Corrugation
map=$(u4_render_files "$sys" "SDLDrv.SDLClient")
[[ $map == 'DM-Corrugation' ]] || {
  echo "unexpected space hulk invasion map: $map" >&2
  exit 1
}
require 'DefaultServerGame=SkaarjPack.Invasion' "$ini"
require 'Maps=DM-Corrugation' "$ini"
require 'Maps=DM-Deck17' "$ini"
require 'WaveMaxMonsters=32' "$ini"
require 'WaveMaxMonsters=24' "$ini"
require 'MinPlayers=8' "$ini"
require 'MaxPlayers=10' "$ini"
require 'GameDifficulty=5' "$ini"
require 'ServerName=Space Hulk Invasion' "$ini"
require 'Characters="Malcolm"' "$ini"
require 'Characters="Riker"' "$ini"
require 'Space Hulk Invasion. Hold the corridors.' "$ini"
url=$(u4_server_url "$map")
[[ $url == *'mutator=XWeapons.MutArena,UnrealGame.MutBerserk,XWeapons.MutNoSuperWeapon'* ]] || {
  echo "space hulk invasion url missing mutators: $url" >&2
  exit 1
}
[[ $url == *'NumBots=8'* && $url == *'GameDifficulty=5'* ]] || {
  echo "space hulk invasion url missing squad options: $url" >&2
  exit 1
}

# Space Hulk Assault preset keeps Link Gun objectives by leaving Arena off.
# shellcheck disable=SC2034
SERVER_CONF[preset]=space-hulk-assault
# shellcheck disable=SC2034
SERVER_CONF[maps]=
# shellcheck disable=SC2034
SERVER_CONF[min_players]=16
# shellcheck disable=SC2034
SERVER_CONF[max_players]=18
# shellcheck disable=SC2034
SERVER_CONF[bot_skill]=4
# shellcheck disable=SC2034
SERVER_CONF[mutators]=
# shellcheck disable=SC2034
SERVER_CONF[server_name]='Home UT2004'
# shellcheck disable=SC2034
SERVER_CONF[start_map]=AS-MotherShip
map=$(u4_render_files "$sys" "WinDrv.WindowsClient")
[[ $map == 'AS-MotherShip' ]] || {
  echo "unexpected space hulk assault map: $map" >&2
  exit 1
}
require 'DefaultServerGame=UT2k4Assault.ASGameInfo' "$ini"
require 'Maps=AS-MotherShip' "$ini"
require 'Maps=AS-RobotFactory' "$ini"
require 'Maps=AS-Convoy' "$ini"
require 'Maps=AS-FallenCity' "$ini"
require 'RoundTimeLimit=15' "$ini"
require 'ReinforcementsFreq=8' "$ini"
require 'MinPlayers=12' "$ini"
require 'ServerName=Space Hulk Assault' "$ini"
url=$(u4_server_url "$map")
[[ $url == *'mutator=UnrealGame.MutBerserk,XWeapons.MutNoSuperWeapon'* ]] || {
  echo "space hulk assault url missing mutators: $url" >&2
  exit 1
}
[[ $url != *'MutArena'* ]] || {
  echo "space hulk assault should not load Arena: $url" >&2
  exit 1
}

# shellcheck disable=SC2034
SERVER_CONF[preset]=not-a-preset
if ( u4_validate >/dev/null 2>&1 ); then
  echo "bad preset was accepted" >&2
  exit 1
fi

# CLI preset overrides an empty server.conf preset for one launch.
U4_CLI_PRESET=space-hulk-invasion
# shellcheck disable=SC2034
SERVER_CONF[preset]=
# shellcheck disable=SC2034
SERVER_CONF[maps]=
# shellcheck disable=SC2034
SERVER_CONF[min_players]=16
# shellcheck disable=SC2034
SERVER_CONF[max_players]=18
# shellcheck disable=SC2034
SERVER_CONF[bot_skill]=4
# shellcheck disable=SC2034
SERVER_CONF[mutators]=
# shellcheck disable=SC2034
SERVER_CONF[start_map]=DM-Deck17
map=$(u4_render_files "$sys" "SDLDrv.SDLClient")
require 'DefaultServerGame=SkaarjPack.Invasion' "$ini"
require 'WaveMaxMonsters=32' "$ini"
U4_CLI_PRESET=""

# Restore onslaught and check random / override start maps.
# shellcheck disable=SC2034
SERVER_CONF[preset]=
# shellcheck disable=SC2034
SERVER_CONF[game_type]=onslaught
# shellcheck disable=SC2034
SERVER_CONF[maps]=
# shellcheck disable=SC2034
SERVER_CONF[min_players]=16
# shellcheck disable=SC2034
SERVER_CONF[max_players]=18
# shellcheck disable=SC2034
SERVER_CONF[bot_skill]=4
# shellcheck disable=SC2034
SERVER_CONF[mutators]=
# shellcheck disable=SC2034
SERVER_CONF[invasion_profile]=stock
# shellcheck disable=SC2034
SERVER_CONF[server_name]='Home UT2004'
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
