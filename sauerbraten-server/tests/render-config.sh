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
cp "$ROOT/config/server-init.cfg.template" "$tmp/server-init.cfg.template"
cp "$ROOT/config/home-join.cfg.template" "$tmp/home-join.cfg.template"
cat >"$tmp/local.env" <<'EOF'
SAUER_INSTALL=/tmp/sauer-test
ADMIN_PASSWORD=AdminPass1234567890
GAME_PASSWORD=GamePass1234567890
PASSWORDS_SHOWN=1
EOF

SAUER_CONFIG_DIR=$tmp
SAUER_PROJECT_ROOT=$ROOT
export SAUER_CONFIG_DIR SAUER_PROJECT_ROOT
sed -i 's/^start_map=random$/start_map=complex/' "$tmp/server.conf"
sauer_load_conf_file "$tmp/server.conf" server
sauer_load_conf_file "$tmp/local.env" local

game=$tmp/game
sauer_render_files "$game"
init=$game/server-init.cfg
join=$game/home-join.cfg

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

require 'updatemaster 0' "$init"
require 'publicserver 0' "$init"
require 'serverport 28785' "$init"
require 'maxclients 18' "$init"
require 'serverbotlimit 16' "$init"
require 'botbalance 1' "$init"
require 'serverpass "GamePass1234567890"' "$init"
require 'adminpass "AdminPass1234567890"' "$init"
require 'serverdesc "Home Sauerbraten"' "$init"
require 'maprotation "ffa" "complex academy metl2"' "$init"
require 'mode 0' "$init"
require 'map "complex"' "$init"
require 'maprotation "instagib" "turbine"' "$init"
require 'maprotation "capture" "dust2"' "$init"
require 'maprotation "ctf" "dust2"' "$init"
reject 'updatemaster 1' "$init"
reject '__' "$init"
reject '__' "$join"

require 'setmaster "AdminPass1234567890"' "$join"
require 'connect 127.0.0.1 28785 "GamePass1234567890"' "$join"
require 'botbalance 1' "$join"
require 'addbot 75' "$join"
require 'addbot 95' "$join"
bots=$(grep -c 'addbot [0-9]' "$join")
[[ $bots == 16 ]] || {
  echo "expected 16 addbot lines, got $bots" >&2
  exit 1
}

# advertise=true registers with the master server.
sed -i 's/^advertise=false$/advertise=true/' "$tmp/server.conf"
sauer_load_conf_file "$tmp/server.conf" server
sauer_render_files "$game"
require 'updatemaster 1' "$init"

# A bad mode is rejected. The last rotation= line wins.
printf 'rotation=ffa:complex,siege:dust2\n' >>"$tmp/server.conf"
sauer_load_conf_file "$tmp/server.conf" server
if ( sauer_validate >/dev/null 2>&1 ); then
  echo "bad mode was accepted" >&2
  exit 1
fi

# Restore rotation and check random / override start maps.
sed -i 's/^rotation=ffa:complex,siege:dust2$/rotation=ffa:complex,ffa:academy,ffa:metl2,instagib:turbine,capture:dust2,ctf:dust2/' "$tmp/server.conf"
sed -i 's/^start_map=complex$/start_map=random/' "$tmp/server.conf"
sauer_load_conf_file "$tmp/server.conf" server
sauer_render_files "$game"
start_map=$(awk -F'"' '/^map "/ { print $2; exit }' "$init")
case $start_map in
  complex | academy | metl2 | turbine | dust2) ;;
  *)
    echo "random start map was not in the rotation: $start_map" >&2
    exit 1
    ;;
esac

# shellcheck disable=SC2034
SERVER_CONF[start_map]=academy
sauer_render_files "$game"
require 'mode 0' "$init"
require 'map "academy"' "$init"
require 'maprotation "ffa" "academy metl2 complex"' "$init"

SAUER_CLI_MAP=instagib:turbine
sauer_render_files "$game"
require 'mode 3' "$init"
require 'map "turbine"' "$init"

echo "render checks passed"
