#!/usr/bin/env bash
# Check start-server argument parsing without launching the game.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=../linux/lib/common.sh
. "$ROOT/linux/lib/common.sh"

u4_parse_start_args --preset space-hulk-invasion --map DM-Deck17
[[ $U4_CLI_PRESET == 'space-hulk-invasion' ]] || {
  echo "preset flag was not parsed: $U4_CLI_PRESET" >&2
  exit 1
}
[[ $U4_CLI_MAP == 'DM-Deck17' ]] || {
  echo "map flag was not parsed: $U4_CLI_MAP" >&2
  exit 1
}

u4_parse_start_args AS-MotherShip
[[ $U4_CLI_MAP == 'AS-MotherShip' ]] || {
  echo "positional map was not parsed: $U4_CLI_MAP" >&2
  exit 1
}
[[ -z $U4_CLI_PRESET ]] || {
  echo "preset leaked into a map-only launch: $U4_CLI_PRESET" >&2
  exit 1
}

u4_parse_start_args --preset space-hulk-assault
[[ $U4_CLI_PRESET == 'space-hulk-assault' && -z $U4_CLI_MAP ]] || {
  echo "assault preset launch args failed" >&2
  exit 1
}

if ( u4_parse_start_args --preset >/dev/null 2>&1 ); then
  echo "missing preset name was accepted" >&2
  exit 1
fi

echo "launch-args.sh: ok"
