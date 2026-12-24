#!/usr/bin/env bash
# Render the dedicated-server scripts and check the private-server defaults.
# shellcheck disable=SC2016 # expected text is TorqueScript, so dollar signs are literal
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=../linux/lib/common.sh
. "$ROOT/linux/lib/common.sh"

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

[[ $(t2_patch_choice) == "preview" ]] || {
  echo "default patch should be preview" >&2
  exit 1
}
T2_PATCH=stable
[[ $(t2_patch_choice) == "rc2a" ]] || {
  echo "stable should select rc2a" >&2
  exit 1
}
T2_PATCH=rc2a
spec=$(t2_patch_spec)
[[ $spec == "$T2_RC2A_URL"* && $spec == *"rc2a" ]] || {
  echo "rc2a spec failed: $spec" >&2
  exit 1
}
T2_PATCH=preview
spec=$(t2_patch_spec)
[[ $spec == *"20250922" ]] || {
  echo "preview spec failed: $spec" >&2
  exit 1
}
unset T2_PATCH
if ( T2_PATCH=nope t2_patch_choice >/dev/null 2>&1 ); then
  echo "bad patch id was accepted" >&2
  exit 1
fi

[[ $(t2_bot_difficulty 0) == "0.00" ]] || exit 1
[[ $(t2_bot_difficulty 4) == "0.57" ]] || {
  echo "skill 4 difficulty was $(t2_bot_difficulty 4)" >&2
  exit 1
}
[[ $(t2_bot_difficulty 7) == "0.99" ]] || exit 1

cp "$ROOT/config/server.conf" "$tmp/server.conf"
cat >"$tmp/local.env" <<'EOF'
T2_INSTALL=/tmp/t2-test
T2_PATCH=preview
ADMIN_PASSWORD=AdminPass1234567890
GAME_PASSWORD=GamePass1234567890
PASSWORDS_SHOWN=1
EOF

T2_CONFIG_DIR=$tmp
T2_PROJECT_ROOT=$ROOT
export T2_CONFIG_DIR T2_PROJECT_ROOT
sed -i 's/^start_map=random$/start_map=Katabatic_AIV/' "$tmp/server.conf"
t2_load_conf_file "$tmp/server.conf" server
t2_load_conf_file "$tmp/local.env" local

game=$tmp/GameData
map=$(t2_render_files "$game")
prefs=$game/advbasebots/prefs/ServerPrefs.cs
auto=$game/advbasebots/scripts/autoexec/zz-home-server.cs
[[ $map == "Katabatic_AIV" ]] || {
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

require '$Host::GameName = "Home CTF";' "$prefs"
require '$Host::Port = 28000;' "$prefs"
require '$Host::MaxPlayers = 24;' "$prefs"
require '$Host::BotCount = 20;' "$prefs"
require '$Host::BotsEnabled = 1;' "$prefs"
require '$Host::TournamentMode = 0;' "$prefs"
require '$Host::MinBotDifficulty = 0.42;' "$prefs"
require '$Host::MaxBotDifficulty = 0.85;' "$prefs"
require '$Host::Map = "Katabatic_AIV";' "$prefs"
require '$AIDisableChat = 0;' "$prefs"
require '$Host::MissionType = "CTF";' "$prefs"
require '$Host::Password = "GamePass1234567890";' "$prefs"
require '$Host::AdminPassword = "AdminPass1234567890";' "$prefs"
require '$Host::allowAdminPlayerVotes = 0;' "$prefs"
require '$Host::HiVisibility = 0;' "$prefs"
require '$Host::TN::master = "master.invalid";' "$prefs"
require '$Host::TN::beat = 1440;' "$prefs"
require '$playingOnline = false;' "$prefs"
require '$HomeServer::Advertise = false;' "$auto"
require '$HomeServer::Map[0] = "Katabatic_AIV";' "$auto"
require '$HomeServer::Map[3] = "Minotaur_AI";' "$auto"
require '$BotProfile[0, name] = "Storm";' "$auto"
require 'function HomeServerChatter()' "$auto"
require 'function StartHeartbeat()' "$auto"
require 'function CycleMissions()' "$auto"
require 'loadMission(%map, %type, false);' "$auto"
require 'addTaggedString(%msg)' "$auto"
require 'serverCmdCannedChat(%bot, %tag, true)' "$auto"
require 'stopHeartbeat();' "$auto"
require 'not registering with the TribesNEXT master' "$auto"
reject 'telnetsetparameters' "$prefs"
reject 'telnetsetparameters' "$auto"
reject 'TelnetPort' "$prefs"
reject 'TelnetPassword' "$prefs"
reject '$Host::Telnet' "$prefs"
reject 'isFunction(' "$prefs"
reject 'isFunction(' "$auto"
reject '__' "$prefs"
reject '__' "$auto"

args=$(t2_launch_args "$map")
[[ $args == "-dedicated -mod advbasebots -mission Katabatic_AIV CTF -bot 20" ]] || {
  echo "unexpected launch: $args" >&2
  exit 1
}
[[ $args != *"-online"* && $args != *"telnet"* && $args != *"-nologin"* ]] || {
  echo "private launch has a public or admin flag: $args" >&2
  exit 1
}

# shellcheck disable=SC2034
SERVER_CONF[advertise]=true
map=$(t2_render_files "$game")
require '$Host::TN::master = "master.tribesnext.com";' "$prefs"
require '$Host::TN::beat = 5;' "$prefs"
require '$playingOnline = true;' "$prefs"
require '$HomeServer::Advertise = true;' "$auto"
args=$(t2_launch_args "$map")
[[ $args == "-online -dedicated -mod advbasebots -mission Katabatic_AIV CTF -bot 20" ]] || {
  echo "unexpected public launch: $args" >&2
  exit 1
}
reject '__' "$prefs"
reject '__' "$auto"

# shellcheck disable=SC2034
SERVER_CONF[advertise]=false
# shellcheck disable=SC2034
SERVER_CONF[max_players]=20
if ( t2_validate_server_conf >/dev/null 2>"$tmp/err" ); then
  echo "max_players equal to bot_count was accepted" >&2
  exit 1
fi
grep -q "spare slot" "$tmp/err"

# shellcheck disable=SC2034
SERVER_CONF[max_players]=24
# shellcheck disable=SC2034
SERVER_CONF[bot_skill]=9
if ( t2_validate_server_conf >/dev/null 2>"$tmp/err" ); then
  echo "bot_skill 9 was accepted" >&2
  exit 1
fi

t2_write_join_script "$game"
join=$game/advbasebots/scripts/autoexec/zz-join-local.cs
require '127.0.0.1:28000' "$join"
require 'GamePass1234567890' "$join"
require '$JoinGamePassword = "GamePass1234567890";' "$join"
require 'JoinGame($HomeJoinAddress);' "$join"
require 'DedicatedServer' "$join"
reject 'telnetsetparameters' "$join"
reject 'TelnetPort' "$join"
reject 'isFunction(' "$join"
reject '$Client::Password' "$join"

layout=$(t2_layout_file)
[[ -f $layout ]] || { echo "missing layout"; exit 1; }
flat=$tmp/flat
mkdir -p -- "$flat"
# One real file name from the layout, plus a file the layout ignores.
printf 'x' >"$flat/Tribes2.exe"
printf 'y' >"$flat/base.vl2"
printf 'z' >"$flat/not-a-game-file.bin"
# The hash check needs the real size, so this fake tree must fail closed.
if ( t2_apply_wise_layout "$flat" "$tmp/game" >/dev/null 2>"$tmp/layout-err" ); then
  echo "a short Tribes2.exe was accepted" >&2
  exit 1
fi
grep -q "missing files" "$tmp/layout-err"
# The manifest itself stays inside the game folder and names both files.
grep -q $'^Tribes2.exe\tTribes2.exe$' "$layout"
grep -q $'^base.vl2\tbase/base.vl2$' "$layout"

# start_map=random picks from the configured mission rotation.
# shellcheck disable=SC2034
SERVER_CONF[bot_skill]=5
# shellcheck disable=SC2034
SERVER_CONF[start_map]=random
map=$(t2_render_files "$game")
case $map in
  Katabatic_AIV | Sanctuary_RV | RiverDance_AI | Minotaur_AI | Raindance_AIV | Beggars_Run_RI | Tombstone_RI) ;;
  *)
    echo "random start map was not in maps: $map" >&2
    exit 1
    ;;
esac
require "\$Host::Map = \"$map\";" "$prefs"
require "\$HomeServer::Map[0] = \"$map\";" "$auto"
args=$(t2_launch_args "$map")
[[ $args == *"-mission $map "* ]] || {
  echo "launch args did not use start map $map: $args" >&2
  exit 1
}

# A concrete start_map is honored.
# shellcheck disable=SC2034
SERVER_CONF[start_map]=Sanctuary_RV
map=$(t2_render_files "$game")
[[ $map == "Sanctuary_RV" ]] || {
  echo "start_map override failed: $map" >&2
  exit 1
}

T2_CLI_MAP=Minotaur_AI
map=$(t2_render_files "$game")
[[ $map == "Minotaur_AI" ]] || {
  echo "cli map override failed: $map" >&2
  exit 1
}

echo "render-config.sh: ok"
