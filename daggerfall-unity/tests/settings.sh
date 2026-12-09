#!/usr/bin/env bash
# Check the settings.ini writer without downloading the game.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=../linux/lib/common.sh
. "$ROOT/linux/lib/common.sh"

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

dfu_write_settings "$tmp/game"
ini=$tmp/game/PortableAppdata/settings.ini
[[ -f $tmp/game/Portable.txt ]] || {
  echo "Portable.txt was not created" >&2
  exit 1
}
grep -q '^MyDaggerfallPath=daggerfall$' "$ini" || {
  echo "path was not set" >&2
  exit 1
}
grep -q '^ShowOptionsAtStart=True$' "$ini" || {
  echo "ShowOptionsAtStart was not set" >&2
  exit 1
}

cat >"$ini" <<'EOF'
[Daggerfall]
MyDaggerfallPath=
MyDaggerfallUnitySavePath=saves

[Video]
ResolutionWidth=1280

[GUI]
ShowOptionsAtStart=False
OtherGui=1
EOF
dfu_write_settings "$tmp/game"
grep -q '^MyDaggerfallPath=daggerfall$' "$ini" || {
  echo "existing path was not updated" >&2
  exit 1
}
grep -q '^MyDaggerfallUnitySavePath=saves$' "$ini" || {
  echo "existing save path was lost" >&2
  exit 1
}
grep -q '^ResolutionWidth=1280$' "$ini" || {
  echo "existing video setting was lost" >&2
  exit 1
}
grep -q '^ShowOptionsAtStart=False$' "$ini" || {
  echo "an existing ShowOptionsAtStart value was overwritten" >&2
  exit 1
}
grep -q '^OtherGui=1$' "$ini" || {
  echo "an existing GUI value was lost" >&2
  exit 1
}

bad=$(mktemp -d)
printf 'ok\n' >"$bad/fine.txt"
mkdir -p -- "$bad/sub"
printf 'x\n' >"$bad/sub/a.txt"
dfu_zip_name_ok "arena2/MAPS.BSA" || exit 1
dfu_zip_name_ok "../secret" && exit 1
dfu_zip_name_ok "/etc/passwd" && exit 1
dfu_zip_name_ok "arena2/../../etc/passwd" && exit 1

echo "settings checks passed"
