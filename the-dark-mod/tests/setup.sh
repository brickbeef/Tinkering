#!/usr/bin/env bash
# Check installer URLs, zip safety, and the official installer packages.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=../linux/lib/common.sh
. "$ROOT/linux/lib/common.sh"

tdm_zip_name_ok "tdm_installer.linux64" || {
  echo "a normal zip path was rejected" >&2
  exit 1
}
tdm_zip_name_ok "../secret" && {
  echo "a parent path was accepted" >&2
  exit 1
}
tdm_zip_name_ok "/etc/passwd" && {
  echo "an absolute path was accepted" >&2
  exit 1
}
tdm_zip_name_ok "game/../../etc/passwd" && {
  echo "a nested parent path was accepted" >&2
  exit 1
}

if tdm_install_path_ok "/tmp/the-dark-mod/game" 2>/dev/null; then
  :
else
  echo "a normal install path was rejected" >&2
  exit 1
fi
if tdm_install_path_ok "/tmp/the.dark.mod/game" 2>/dev/null; then
  echo "a path with a period was accepted" >&2
  exit 1
fi

grep -q "$TDM_LINUX_URL" "$ROOT/linux/lib/common.sh"
grep -q "$TDM_LINUX_SHA256" "$ROOT/linux/lib/common.sh"
grep -q "$TDM_LINUX_URL" "$ROOT/README.md"
grep -q 'https://update.thedarkmod.com/zipsync/tdm_installer.exe.zip' "$ROOT/README.md"
grep -q 'c50113b343a6138cadda21d43c8f7c3eec7183dcc728556643a97a1c4153d47f' "$ROOT/README.md"
grep -q "$TDM_LINUX_SHA256" "$ROOT/README.md"
grep -q -- '--unattended' "$ROOT/linux/setup.sh"
grep -q -- '--unattended' "$ROOT/windows/setup.ps1"
grep -q 'New Mission' "$ROOT/README.md"

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

echo "Checking live installer URLs."
linux_zip=$tmp/$TDM_LINUX_NAME
windows_zip=$tmp/tdm_installer.exe.zip
curl -fL --retry 4 --retry-delay 2 -A "the-dark-mod" -o "$linux_zip" "$TDM_LINUX_URL"
curl -fL --retry 4 --retry-delay 2 -A "the-dark-mod" -o "$windows_zip" "https://update.thedarkmod.com/zipsync/tdm_installer.exe.zip"
tdm_verify_file "$linux_zip" "$TDM_LINUX_SIZE" "$TDM_LINUX_SHA256" || {
  echo "Linux installer zip did not match the pinned checksum." >&2
  exit 1
}
windows_size=$(stat -c '%s' "$windows_zip")
windows_sha=$(sha256sum "$windows_zip" | awk '{print $1}')
[[ $windows_size == 1279781 ]] || {
  echo "Windows installer zip size changed: $windows_size" >&2
  exit 1
}
[[ $windows_sha == c50113b343a6138cadda21d43c8f7c3eec7183dcc728556643a97a1c4153d47f ]] || {
  echo "Windows installer zip SHA-256 changed: $windows_sha" >&2
  exit 1
}

tdm_assert_zip_safe "$linux_zip"
tdm_assert_zip_safe "$windows_zip"
unzip -l "$linux_zip" | grep "$TDM_LINUX_EXE_NAME" >/dev/null
unzip -l "$windows_zip" | grep "tdm_installer.exe" >/dev/null
unzip -q -o "$linux_zip" -d "$tmp/linux"
unzip -q -o "$windows_zip" -d "$tmp/windows"
linux_exe_sha=$(sha256sum "$tmp/linux/$TDM_LINUX_EXE_NAME" | awk '{print $1}')
windows_exe_sha=$(sha256sum "$tmp/windows/tdm_installer.exe" | awk '{print $1}')
[[ $linux_exe_sha == "$TDM_LINUX_EXE_SHA256" ]] || {
  echo "Linux installer binary SHA-256 changed: $linux_exe_sha" >&2
  exit 1
}
[[ $windows_exe_sha == 61f1597015ef57c091fe7e3285eef031438dff216f9b909abb9832e334ac44f1 ]] || {
  echo "Windows installer binary SHA-256 changed: $windows_exe_sha" >&2
  exit 1
}
strings "$tmp/linux/$TDM_LINUX_EXE_NAME" | grep -- '--unattended' >/dev/null
strings "$tmp/windows/tdm_installer.exe" | grep -- '--unattended' >/dev/null

ini=$tmp/tdm_installer.ini
curl -fL --retry 4 --retry-delay 2 -A "the-dark-mod" -o "$ini" "$TDM_CONFIG_URL"
grep '^\[Version release214\]' "$ini" >/dev/null
grep '^default=1' "$ini" >/dev/null
python3 - "$ini" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8", errors="replace").read().splitlines()
current = None
default = None
for line in text:
    line = line.strip()
    if line.startswith("[Version ") and line.endswith("]"):
        current = line[len("[Version "):-1]
    elif line == "default=1" and current:
        default = current
if default != "release214":
    raise SystemExit(f"default TDM version is {default!r}, expected release214")
print("default version is release214")
PY

echo "setup checks passed"
