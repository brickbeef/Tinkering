#!/usr/bin/env bash
# Shared helpers for the UT99 team-deathmatch server.
# Safe to source. Does not download or start anything on its own.

# shellcheck disable=SC2034 # read by setup.sh after this file is sourced
# ISO published by OldUnreal's Windows and Linux installers.
# Size, SHA-256 and MD5 are the values in FullGameInstallers
# (Linux/install-ut99.sh and Windows/Installer/install.php).
UT_ISO_SIZE=649633792
UT_ISO_SHA256=e184984ca88f001c5ddd52035d76cd64e266e26c74975161b5ed72366c74704f
UT_ISO_MD5=e5127537f44086f5ed36a9d29f992c00
UT_ISO_URLS=(
  "https://files.oldunreal.net/UT_GOTY_CD1.ISO"
  "https://files2.oldunreal.net/UT_GOTY_CD1.ISO"
  "https://files3.oldunreal.net/UT_GOTY_CD1.ISO"
  "https://archive.org/download/ut-goty/UT_GOTY_CD1.iso"
)

# Bonus pack 4, same source and checksum as install-ut99.sh.
UT_BP4_SIZE=11268844
UT_BP4_SHA256=5b7a1080724a122a596c226c50d4dc7c2d7636ceaf067e9c12112014a170ffba
UT_BP4_URLS=(
  "https://files.oldunreal.net/utbonuspack4-zip.7z"
  "https://files2.oldunreal.net/utbonuspack4-zip.7z"
  "https://files3.oldunreal.net/utbonuspack4-zip.7z"
)

UT_RELEASES_API="https://api.github.com/repos/OldUnreal/UnrealTournamentPatches/releases?per_page=30"

declare -gA SERVER_CONF=()
declare -gA LOCAL_CONF=()

# Project root when this file lives in <root>/linux/lib or <root>/linux.
ut_project_root() {
  if [[ -n ${UT_PROJECT_ROOT:-} ]]; then
    printf '%s\n' "$UT_PROJECT_ROOT"
    return 0
  fi
  local here
  here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
  if [[ -f "$here/../config/server.conf" ]]; then
    cd -- "$here/.." && pwd
  elif [[ -f "$here/../../config/server.conf" ]]; then
    cd -- "$here/../.." && pwd
  else
    printf '%s\n' "$here"
  fi
}

ut_config_dir() {
  if [[ -n ${UT_CONFIG_DIR:-} ]]; then
    printf '%s\n' "$UT_CONFIG_DIR"
    return 0
  fi
  printf '%s/config\n' "$(ut_project_root)"
}

ut_log() {
  printf '%s\n' "$*" >&2
}

ut_die() {
  ut_log "error: $*"
  exit 1
}

ut_need_cmd() {
  local cmd=$1
  command -v "$cmd" >/dev/null 2>&1 || ut_die "Required program '$cmd' is not installed."
}

ut_sevenzip() {
  if command -v 7z >/dev/null 2>&1; then
    printf '%s\n' "7z"
  elif command -v 7zz >/dev/null 2>&1; then
    printf '%s\n' "7zz"
  else
    return 1
  fi
}

ut_sha256() {
  sha256sum "$1" | awk '{print $1}'
}

ut_md5() {
  md5sum "$1" | awk '{print $1}'
}

ut_file_size() {
  stat -c '%s' "$1"
}

# Newest GitHub release that is not a draft and not a release candidate.
# OldUnreal's own installers call /releases/latest, which currently returns
# the v469f release candidate because it is not flagged prerelease.
# v469e's notes are the ones that say to install that build to play online.
ut_select_stable_tag() {
  jq -r '
    map(select((.draft | not)
      and ((.tag_name | test("(?i)rc[0-9]+")) | not)
      and ((.name // "" | test("(?i)release candidate")) | not)))
    | .[0].tag_name // empty
  '
}

ut_fetch_releases_json() {
  local header=()
  header+=(-H "Accept: application/vnd.github+json" -H "User-Agent: ut99-tdm-server")
  if [[ -n ${GITHUB_TOKEN:-} ]]; then
    header+=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
  fi
  curl -fsSL --retry 4 --retry-delay 2 "${header[@]}" "$UT_RELEASES_API"
}

ut_linux_patch_arch() {
  case "$(uname -m)" in
    x86_64 | amd64) printf '%s\n' "amd64" ;;
    aarch64 | arm64) printf '%s\n' "arm64" ;;
    i386 | i686) printf '%s\n' "x86" ;;
    *)
      ut_die "This CPU ($(uname -m)) is not one of the OldUnreal Linux builds (amd64, arm64, x86)."
      ;;
  esac
}

# Print "url size sha256 filename" for the stable Linux (or windows) patch.
# $1 is linux or windows.
ut_resolve_patch() {
  local os=$1
  local json tag arch asset
  if [[ -n ${UT_RELEASES_JSON:-} ]]; then
    json=$UT_RELEASES_JSON
  else
    json=$(ut_fetch_releases_json) || ut_die "Could not read the OldUnreal releases list. If GitHub rate-limited this machine, set GITHUB_TOKEN and run setup again."
  fi
  if [[ -n ${UT_PATCH_TAG:-} ]]; then
    tag=$UT_PATCH_TAG
  else
    tag=$(printf '%s' "$json" | ut_select_stable_tag)
  fi
  [[ -n $tag ]] || ut_die "No stable OldUnreal release was found."
  if [[ $os == "linux" ]]; then
    arch=$(ut_linux_patch_arch)
    asset=$(printf '%s' "$json" | jq -r --arg tag "$tag" --arg arch "$arch" '
      [ .[] | select(.tag_name == $tag) | .assets[]
        | select(.name | test("Linux-" + $arch + "\\.tar\\.bz2$")) ][0]
      | if . == null then empty else
          [.browser_download_url, (.size|tostring), ((.digest // "") | sub("^sha256:"; "")), .name] | @tsv
        end
    ')
  else
    asset=$(printf '%s' "$json" | jq -r --arg tag "$tag" '
      [ .[] | select(.tag_name == $tag) | .assets[]
        | select(.name | test("Windows-x86\\.zip$"))
        | select(.name | test("XP|SDK") | not) ][0]
      | if . == null then empty else
          [.browser_download_url, (.size|tostring), ((.digest // "") | sub("^sha256:"; "")), .name] | @tsv
        end
    ')
  fi
  [[ -n $asset ]] || ut_die "Release $tag has no matching patch archive."
  printf '%s\t%s\n' "$tag" "$asset"
}

ut_download() {
  local url=$1 dest=$2
  local tmp="${dest}.partial"
  mkdir -p -- "$(dirname -- "$dest")"
  ut_log "Downloading $url"
  curl -fL --retry 4 --retry-delay 2 -A "ut99-tdm-server" -o "$tmp" "$url" || {
    rm -f -- "$tmp"
    return 1
  }
  mv -f -- "$tmp" "$dest"
}

ut_verify_file() {
  local path=$1 expect_size=$2 expect_sha=$3 expect_md5=${4:-}
  local actual_size actual_sha actual_md5
  [[ -f $path ]] || return 1
  actual_size=$(ut_file_size "$path")
  if [[ $actual_size != "$expect_size" ]]; then
    ut_log "Size mismatch for $(basename -- "$path"): got $actual_size, expected $expect_size."
    return 1
  fi
  actual_sha=$(ut_sha256 "$path")
  if [[ ${actual_sha,,} != "${expect_sha,,}" ]]; then
    ut_log "SHA-256 mismatch for $(basename -- "$path")."
    return 1
  fi
  if [[ -n $expect_md5 ]]; then
    actual_md5=$(ut_md5 "$path")
    if [[ ${actual_md5,,} != "${expect_md5,,}" ]]; then
      ut_log "MD5 mismatch for $(basename -- "$path")."
      return 1
    fi
  fi
  return 0
}

# $1 cache file, $2 expected size, $3 expected sha256, $4 optional md5, then URLs.
ut_download_verified() {
  local dest=$1 expect_size=$2 expect_sha=$3 expect_md5=$4
  shift 4
  local url
  if ut_verify_file "$dest" "$expect_size" "$expect_sha" "$expect_md5"; then
    ut_log "Using cached $(basename -- "$dest")"
    return 0
  fi
  rm -f -- "$dest"
  for url in "$@"; do
    if ut_download "$url" "$dest" && ut_verify_file "$dest" "$expect_size" "$expect_sha" "$expect_md5"; then
      return 0
    fi
    ut_log "That copy failed the published checksum. Trying the next official URL."
    rm -f -- "$dest"
  done
  return 1
}

ut_load_conf_file() {
  local file=$1
  local which=$2
  local line key val
  [[ -f $file ]] || ut_die "Missing $file"
  while IFS= read -r line || [[ -n $line ]]; do
    line=${line%$'\r'}
    [[ $line =~ ^[[:space:]]*# ]] && continue
    [[ $line =~ ^[[:space:]]*$ ]] && continue
    [[ $line == *=* ]] || continue
    key=${line%%=*}
    val=${line#*=}
    key=${key//[[:space:]]/}
    if [[ $which == "server" ]]; then
      SERVER_CONF[$key]=$val
    else
      LOCAL_CONF[$key]=$val
    fi
  done <"$file"
}

ut_cfg() {
  local key=$1
  local def=${2-}
  if [[ -v SERVER_CONF[$key] ]]; then
    printf '%s' "${SERVER_CONF[$key]}"
  else
    printf '%s' "$def"
  fi
}

ut_local() {
  local key=$1
  local def=${2-}
  if [[ -v LOCAL_CONF[$key] ]]; then
    printf '%s' "${LOCAL_CONF[$key]}"
  else
    printf '%s' "$def"
  fi
}

ut_is_true() {
  local v=${1,,}
  [[ $v == "1" || $v == "true" || $v == "yes" || $v == "on" ]]
}

ut_ini_bool() {
  if ut_is_true "$1"; then
    printf '%s' "True"
  else
    printf '%s' "False"
  fi
}

ut_new_password() {
  local chars='ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789'
  local n=${#chars}
  local pass="" byte
  # shellcheck disable=SC2046
  for byte in $(od -An -N40 -tu1 /dev/urandom); do
    pass+="${chars:$((10#$byte % n)):1}"
    if ((${#pass} >= 20)); then
      printf '%s' "$pass"
      return 0
    fi
  done
  return 1
}

ut_write_local_env() {
  local file=$1
  umask 077
  cat >"$file" <<EOF
# Generated by ut99-tdm-server setup. Do not commit this file.
UT_INSTALL=${LOCAL_CONF[UT_INSTALL]-}
ADMIN_PASSWORD=${LOCAL_CONF[ADMIN_PASSWORD]-}
GAME_PASSWORD=${LOCAL_CONF[GAME_PASSWORD]-}
WEB_ADMIN_USERNAME=${LOCAL_CONF[WEB_ADMIN_USERNAME]-utadmin}
PASSWORDS_SHOWN=${LOCAL_CONF[PASSWORDS_SHOWN]-0}
EOF
  chmod 600 "$file" || true
}

ut_ensure_passwords() {
  local file=$1
  if [[ -f $file ]]; then
    ut_load_conf_file "$file" local
  fi
  local changed=0
  if [[ -z ${LOCAL_CONF[ADMIN_PASSWORD]-} || ${LOCAL_CONF[ADMIN_PASSWORD]} == "generate-me" ]]; then
    LOCAL_CONF[ADMIN_PASSWORD]=$(ut_new_password)
    changed=1
  fi
  if [[ -z ${LOCAL_CONF[GAME_PASSWORD]-} || ${LOCAL_CONF[GAME_PASSWORD]} == "generate-me" ]]; then
    LOCAL_CONF[GAME_PASSWORD]=$(ut_new_password)
    changed=1
  fi
  if [[ -z ${LOCAL_CONF[WEB_ADMIN_USERNAME]-} ]]; then
    LOCAL_CONF[WEB_ADMIN_USERNAME]=utadmin
    changed=1
  fi
  if [[ -z ${LOCAL_CONF[PASSWORDS_SHOWN]-} ]]; then
    LOCAL_CONF[PASSWORDS_SHOWN]=0
    changed=1
  fi
  if ((changed)); then
    ut_write_local_env "$file"
  fi
}

ut_print_passwords() {
  local where=$1
  cat <<EOF

============================================================
Save these passwords. They will not be shown again.
Admin password (in-game admin, and web admin if you enable it): ${LOCAL_CONF[ADMIN_PASSWORD]}
Game password (needed to join): ${LOCAL_CONF[GAME_PASSWORD]}
Web admin username: ${LOCAL_CONF[WEB_ADMIN_USERNAME]}
Saved in: $where
============================================================

EOF
}

ut_map_list() {
  local maps=$1
  local raw name
  local IFS=','
  # shellcheck disable=SC2086
  for raw in $maps; do
    name=${raw#"${raw%%[![:space:]]*}"}
    name=${name%"${name##*[![:space:]]}"}
    name=${name%.unr}
    [[ -n $name ]] || continue
    printf '%s\n' "$name"
  done
}

ut_reset_start_map() {
  UT_CHOSEN_START_MAP=""
}

ut_requested_start_map() {
  local value
  if [[ -n ${UT_CLI_MAP:-} ]]; then
    value=$UT_CLI_MAP
  else
    value=$(ut_cfg start_map random)
  fi
  value=${value#"${value%%[![:space:]]*}"}
  value=${value%"${value##*[![:space:]]}"}
  value=${value%.unr}
  if [[ -z $value || ${value,,} == "random" ]]; then
    printf '%s' random
  else
    printf '%s' "$value"
  fi
}

ut_start_map() {
  local maps=$1
  local requested map
  local -a list=()
  if [[ -n ${UT_CHOSEN_START_MAP:-} ]]; then
    printf '%s' "$UT_CHOSEN_START_MAP"
    return 0
  fi
  requested=$(ut_requested_start_map)
  while IFS= read -r map; do
    [[ -n $map ]] || continue
    list+=("$map")
  done < <(ut_map_list "$maps")
  ((${#list[@]} > 0)) || ut_die "maps is empty."
  if [[ $requested == "random" ]]; then
    UT_CHOSEN_START_MAP=${list[$((RANDOM % ${#list[@]}))]}
  else
    UT_CHOSEN_START_MAP=$requested
  fi
  printf '%s' "$UT_CHOSEN_START_MAP"
}

ut_rotated_maps() {
  local maps=$1 start=$2
  local map found=0
  local -a list=() rotated=()
  while IFS= read -r map; do
    [[ -n $map ]] || continue
    list+=("$map")
  done < <(ut_map_list "$maps")
  for map in "${list[@]}"; do
    if ((found)); then
      rotated+=("$map")
    elif [[ $map == "$start" ]]; then
      found=1
      rotated+=("$map")
    fi
  done
  if ((found)); then
    for map in "${list[@]}"; do
      [[ $map == "$start" ]] && break
      rotated+=("$map")
    done
    printf '%s\n' "${rotated[@]}"
  else
    printf '%s\n' "${list[@]}"
  fi
}

ut_map_entries() {
  local maps=$1
  local start=${2-}
  local name i=0
  if [[ -z $start ]]; then
    start=$(ut_start_map "$maps")
  fi
  while IFS= read -r name; do
    [[ -n $name ]] || continue
    printf 'Maps[%s]=%s.unr\n' "$i" "$name"
    i=$((i + 1))
  done < <(ut_rotated_maps "$maps" "$start")
  printf 'MapNum=0\n'
}

ut_first_map() {
  ut_start_map "$1"
}

ut_validate_server_conf() {
  local port skill minp maxp name
  ut_reset_start_map
  port=$(ut_cfg port 7777)
  skill=$(ut_cfg bot_skill 4)
  minp=$(ut_cfg min_players 16)
  maxp=$(ut_cfg max_players 18)
  name=$(ut_cfg server_name "Home TDM")
  [[ $port =~ ^[0-9]+$ && $port -ge 1 && $port -le 65535 ]] || ut_die "port must be a number from 1 to 65535."
  [[ $skill =~ ^[0-7]$ ]] || ut_die "bot_skill must be a whole number from 0 to 7."
  [[ $minp =~ ^[0-9]+$ ]] || ut_die "min_players must be a whole number."
  [[ $maxp =~ ^[0-9]+$ && $maxp -ge 1 ]] || ut_die "max_players must be at least 1."
  [[ $name != *";"* && $name != *$'\n'* && $name != *"__"* ]] || ut_die "server_name cannot contain a semicolon or a newline."
  [[ -n $(ut_first_map "$(ut_cfg maps "")") ]] || ut_die "maps is empty."
  if ((maxp < minp)); then
    ut_die "max_players ($maxp) is lower than min_players ($minp). A friend could not join."
  fi
  if ((maxp == minp && minp > 0)); then
    ut_log "warning: max_players equals min_players. Leave a spare slot so a person can join before a bot leaves."
  fi
}

ut_render_files() {
  local sysdir=$1
  local viewport=$2
  ut_reset_start_map
  local root template user_template out user_out
  local web_actor="" do_uplink web_enabled
  root=$(ut_project_root)
  local config_dir
  config_dir=$(ut_config_dir)
  if [[ -f $config_dir/UnrealTournament.ini.template ]]; then
    template=$config_dir/UnrealTournament.ini.template
    user_template=$config_dir/TDMUser.ini.template
  else
    template=$root/config/UnrealTournament.ini.template
    user_template=$root/config/TDMUser.ini.template
  fi
  [[ -f $template && -f $user_template ]] || ut_die "Ini templates are missing."
  ut_validate_server_conf
  ut_start_map "$(ut_cfg maps "")" >/dev/null
  if ut_is_true "$(ut_cfg web_admin false)"; then
    web_actor="ServerActors=UWeb.WebServer"
    web_enabled=True
  else
    web_actor=""
    web_enabled=False
  fi
  do_uplink=$(ut_ini_bool "$(ut_cfg advertise false)")
  local maps entries first max_team
  maps=$(ut_cfg maps "")
  first=$(ut_start_map "$maps")
  entries=$(ut_map_entries "$maps" "$first")
  max_team=$(ut_cfg max_players 18)
  local minp
  minp=$(ut_cfg min_players 16)
  if ((minp > max_team)); then
    max_team=$minp
  fi
  local adjust=False auto_taunt=True no_taunts=False smart_actor=""
  if ut_is_true "$(ut_cfg bot_skill_spread true)"; then
    adjust=True
  fi
  if ! ut_is_true "$(ut_cfg bot_taunts true)"; then
    auto_taunt=False
    no_taunts=True
  fi
  if ut_is_true "$(ut_cfg smart_stock_bots true)" && [[ -f $sysdir/SmartStockBots.u ]]; then
    smart_actor="ServerActors=SmartStockBots.SmartStockBots"
    local smart_ini=$config_dir/SmartStockBots.ini.template
    [[ -f $smart_ini ]] || smart_ini=$root/config/SmartStockBots.ini.template
    if [[ -f $smart_ini ]]; then
      cp -f -- "$smart_ini" "$sysdir/SmartStockBots.ini"
    fi
  fi
  mkdir -p -- "$sysdir"
  out=$sysdir/TDMServer.ini
  user_out=$sysdir/TDMUser.ini
  local rendered
  rendered=$(<"$template")
  rendered=${rendered//__SERVER_NAME__/$(ut_cfg server_name "Home TDM")}
  rendered=${rendered//__MOTD__/Private team deathmatch. Packed lobby. Taunts on.}
  rendered=${rendered//__PORT__/$(ut_cfg port 7777)}
  rendered=${rendered//__VIEWPORT_MANAGER__/$viewport}
  rendered=${rendered//__WEB_SERVER_ACTOR__/$web_actor}
  rendered=${rendered//__SMART_BOTS_ACTOR__/$smart_actor}
  rendered=${rendered//__DO_UPLINK__/$do_uplink}
  rendered=${rendered//__WEB_ENABLED__/$web_enabled}
  rendered=${rendered//__WEB_PORT__/$(ut_cfg web_admin_port 8080)}
  rendered=${rendered//__MAX_PLAYERS__/$(ut_cfg max_players 18)}
  rendered=${rendered//__MIN_PLAYERS__/$minp}
  rendered=${rendered//__MAX_TEAM_SIZE__/$max_team}
  rendered=${rendered//__FRAG_LIMIT__/$(ut_cfg frag_limit 0)}
  rendered=${rendered//__TIME_LIMIT__/$(ut_cfg time_limit 20)}
  rendered=${rendered//__GOAL_TEAM_SCORE__/$(ut_cfg goal_team_score 50)}
  rendered=${rendered//__FRIENDLY_FIRE__/$(ut_cfg friendly_fire 0)}
  rendered=${rendered//__BALANCE_TEAMS__/$(ut_ini_bool "$(ut_cfg balance_teams true)")}
  rendered=${rendered//__PLAYERS_BALANCE_TEAMS__/$(ut_ini_bool "$(ut_cfg players_balance_teams true)")}
  rendered=${rendered//__MAX_CLIENT_RATE__/$(ut_cfg max_client_rate 10000)}
  rendered=${rendered//__BOT_SKILL__/$(ut_cfg bot_skill 4)}
  rendered=${rendered//__BOT_ADJUST_SKILL__/$adjust}
  rendered=${rendered//__START_MAP__/$first}
  rendered=${rendered//__ADMIN_PASSWORD__/$(ut_local ADMIN_PASSWORD)}
  rendered=${rendered//__GAME_PASSWORD__/$(ut_local GAME_PASSWORD)}
  rendered=${rendered//__WEB_USER__/$(ut_local WEB_ADMIN_USERNAME utadmin)}
  rendered=${rendered//__WEB_PASSWORD__/$(ut_local ADMIN_PASSWORD)}
  rendered=${rendered//__MAP_ENTRIES__/$entries}
  if [[ $rendered == *"__"* ]]; then
    ut_die "The server ini still has an unfilled placeholder."
  fi
  umask 077
  printf '%s\n' "$rendered" >"$out"
  local user_rendered
  user_rendered=$(<"$user_template")
  user_rendered=${user_rendered//__BOT_SKILL__/$(ut_cfg bot_skill 4)}
  user_rendered=${user_rendered//__BOT_ADJUST_SKILL__/$adjust}
  user_rendered=${user_rendered//__BOT_AUTO_TAUNT__/$auto_taunt}
  user_rendered=${user_rendered//__BOT_NO_TAUNTS__/$no_taunts}
  if [[ $user_rendered == *"__"* ]]; then
    ut_die "The user ini still has an unfilled placeholder."
  fi
  printf '%s\n' "$user_rendered" >"$user_out"
  chmod 600 "$out" "$user_out" || true
  printf '%s\n' "$first"
}

ut_is_install() {
  local root=$1
  [[ -d $root ]] || return 1
  local ucc
  ucc=$(ut_find_ucc "$root" 2>/dev/null || true)
  [[ -n $ucc ]] || return 1
  [[ -d $root/Maps ]] || return 1
  local map
  shopt -s nullglob
  local maps=("$root"/Maps/*.unr)
  shopt -u nullglob
  ((${#maps[@]} > 0))
}

ut_find_ucc() {
  local root=$1
  local arch candidate
  arch=$(uname -m)
  local list=()
  case $arch in
    x86_64 | amd64)
      list=(
        "$root/System/ucc-bin-amd64"
        "$root/System64/ucc-bin-amd64"
        "$root/System64/ucc-bin"
        "$root/System/ucc-bin"
      )
      ;;
    aarch64 | arm64)
      list=(
        "$root/System/ucc-bin-arm64"
        "$root/SystemARM64/ucc-bin"
        "$root/SystemARM64/ucc-bin-arm64"
        "$root/System/ucc-bin"
      )
      ;;
    *)
      list=(
        "$root/System/ucc-bin-x86"
        "$root/System/ucc-bin"
        "$root/System/ucc"
      )
      ;;
  esac
  for candidate in "${list[@]}"; do
    if [[ -f $candidate && -x $candidate ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  # A freshly extracted tarball may not have the executable bit.
  for candidate in "${list[@]}"; do
    if [[ -f $candidate ]]; then
      chmod a+x "$candidate" 2>/dev/null || true
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

ut_find_client() {
  local root=$1
  local candidate
  local list=(
    "$root/System/ut-bin-amd64"
    "$root/System64/ut-bin-amd64"
    "$root/System64/ut-bin"
    "$root/System/ut-bin"
    "$root/System/ut-bin-arm64"
    "$root/SystemARM64/ut-bin"
  )
  for candidate in "${list[@]}"; do
    if [[ -f $candidate ]]; then
      chmod a+x "$candidate" 2>/dev/null || true
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

ut_common_install_paths() {
  local home=${HOME:-/root}
  printf '%s\n' \
    "/opt/ut99" \
    "$home/.local/share/OldUnreal/UnrealTournament" \
    "$home/UnrealTournament" \
    "$home/.steam/steam/steamapps/common/Unreal Tournament" \
    "$home/.steam/root/steamapps/common/Unreal Tournament" \
    "$home/.local/share/Steam/steamapps/common/Unreal Tournament" \
    "$home/.var/app/com.valvesoftware.Steam/data/Steam/steamapps/common/Unreal Tournament"
}

ut_disc_root() {
  local base=$1
  if [[ -d $base/Maps ]]; then
    printf '%s\n' "$base"
    return 0
  fi
  local dir
  for dir in "$base"/*; do
    if [[ -d $dir/Maps ]]; then
      printf '%s\n' "$dir"
      return 0
    fi
  done
  return 1
}

ut_copy_tree() {
  local src=$1 dest=$2 mode=$3
  [[ -d $src ]] || return 0
  mkdir -p -- "$dest"
  if [[ $mode == "fill" ]]; then
    cp -an "$src/." "$dest/"
  else
    cp -a "$src/." "$dest/"
  fi
}

# Original disc images are sometimes ISO9660 uppercase. The game expects Maps, System, and so on.
ut_normalize_dir_case() {
  local root=$1
  local probe="$root/.ut99-case-probe"
  touch "$probe"
  if [[ -e $root/.UT99-CASE-PROBE ]]; then
    rm -f -- "$probe"
    return 0
  fi
  rm -f -- "$probe"
  local upper proper
  local -a pairs=(MAPS:Maps SOUNDS:Sounds TEXTURES:Textures MUSIC:Music SYSTEM:System HELP:Help WEB:Web)
  for pair in "${pairs[@]}"; do
    upper=${pair%%:*}
    proper=${pair#*:}
    if [[ -d $root/$upper && ! -d $root/$proper ]]; then
      mv -- "$root/$upper" "$root/$proper"
    elif [[ -d $root/$upper && -d $root/$proper ]]; then
      cp -an "$root/$upper/." "$root/$proper/"
      rm -rf -- "${root:?}/${upper:?}"
    fi
  done
}

ut_install_disc_contents() {
  local disc=$1 dest=$2
  local name
  ut_copy_tree "$disc/Music" "$dest/Music" overwrite
  ut_copy_tree "$disc/Sounds" "$dest/Sounds" overwrite
  # The patch ships texture files that must not be replaced.
  ut_copy_tree "$disc/Textures" "$dest/Textures" fill
  ut_copy_tree "$disc/Maps" "$dest/Maps" fill
  shopt -s nullglob
  for name in "$disc"/*; do
    [[ -d $name ]] || continue
    local base
    base=$(basename -- "$name")
    case $base in
      System | System400 | System64 | SystemARM64 | DirectX7 | DirectX | GameSpy | Microsoft | NetGamesUSA.com | Installer | Music | Sounds | Textures | Maps)
        continue
        ;;
    esac
    ut_copy_tree "$name" "$dest/$base" fill
  done
  shopt -u nullglob
}

ut_decompress_maps() {
  local root=$1
  local ucc sysdir
  ucc=$(ut_find_ucc "$root") || ut_die "ucc was not found after installing the patch."
  sysdir=$(dirname -- "$ucc")
  shopt -s nullglob
  local uz base out
  for uz in "$root"/Maps/*.uz; do
    base=$(basename -- "$uz")
    out=${base%.uz}
    if [[ -f $root/Maps/$out ]]; then
      rm -f -- "$uz"
      continue
    fi
    (
      cd -- "$sysdir" || exit 1
      "$ucc" decompress "../Maps/$base" -nohomedir
    ) >/dev/null || ut_die "Could not decompress $base"
    if [[ -f $sysdir/$out ]]; then
      mv -f -- "$sysdir/$out" "$root/Maps/$out"
    fi
    if [[ -f $root/Maps/$out ]]; then
      rm -f -- "$uz"
    else
      ut_die "Decompressing $base did not produce Maps/$out"
    fi
  done
  shopt -u nullglob
  if [[ -f "$root/Maps/DM-Cybrosis][.unr" && ! -f "$root/Maps/DOM-Cybrosis][.unr" ]]; then
    cp -f -- "$root/Maps/DM-Cybrosis][.unr" "$root/Maps/DOM-Cybrosis][.unr"
  fi
}

ut_install_bp4() {
  local archive=$1 dest=$2
  local z7 tmp
  z7=$(ut_sevenzip) || ut_die "7-Zip is required to unpack bonus pack 4."
  tmp=$(mktemp -d)
  "$z7" x -y -o"$tmp" "$archive" >/dev/null
  local root
  root=$(ut_disc_root "$tmp" || true)
  if [[ -z ${root:-} ]]; then
    root=$tmp
  fi
  ut_copy_tree "$root/Maps" "$dest/Maps" fill
  ut_copy_tree "$root/Textures" "$dest/Textures" fill
  ut_copy_tree "$root/Sounds" "$dest/Sounds" fill
  ut_copy_tree "$root/Music" "$dest/Music" fill
  if [[ -d $root/System ]]; then
    mkdir -p -- "$dest/System"
    local f base
    shopt -s nullglob
    for f in "$root"/System/*; do
      base=$(basename -- "$f")
      case $base in
        *.dll | *.exe | *.so | *.so.* | ucc-bin* | ut-bin*) continue ;;
      esac
      if [[ ! -e $dest/System/$base ]]; then
        cp -a -- "$f" "$dest/System/$base"
      fi
    done
    shopt -u nullglob
  fi
  rm -rf -- "$tmp"
}

ut_apply_patch_archive() {
  local archive=$1 dest=$2
  mkdir -p -- "$dest"
  case $archive in
    *.tar.bz2 | *.tbz2)
      tar -xjf "$archive" -C "$dest"
      ;;
    *.zip)
      ut_need_cmd unzip
      unzip -o -q "$archive" -d "$dest"
      ;;
    *)
      ut_die "Do not know how to unpack $archive"
      ;;
  esac
  # Make the dedicated-server binaries runnable.
  shopt -s nullglob
  chmod a+x "$dest"/System/ucc-bin* "$dest"/System/ut-bin* \
    "$dest"/System64/ucc-bin* "$dest"/System64/ut-bin* \
    "$dest"/SystemARM64/ucc-bin* "$dest"/SystemARM64/ut-bin* 2>/dev/null || true
  shopt -u nullglob
}

ut_patch_marker() {
  printf '%s/ut99-tdm-patch.txt' "$1"
}

ut_installed_patch_tag() {
  local marker
  marker=$(ut_patch_marker "$1")
  if [[ -f $marker ]]; then
    awk 'NR==1 {print; exit}' "$marker"
  fi
}

ut_mark_patch() {
  printf '%s\n' "$2" >"$(ut_patch_marker "$1")"
}

ut_release_notes_look_like_rc() {
  local root=$1
  local notes
  for notes in "$root/ReleaseNotes.md" "$root/Help/ReleaseNotes.htm"; do
    if [[ -f $notes ]] && head -n 40 "$notes" | grep -qi "release candidate"; then
      return 0
    fi
  done
  return 1
}

ut_prepare_runtime() {
  local sysdir viewport=$2
  sysdir=$1
  ut_load_conf_file "$(ut_config_dir)/server.conf" server
  ut_ensure_passwords "$(ut_config_dir)/local.env"
  ut_render_files "$sysdir" "$viewport" >/dev/null
}

ut_server_url() {
  local map=$1
  printf '%s?game=Botpack.TeamGamePlus?MaxPlayers=%s' "$map" "$(ut_cfg max_players 18)"
}

ut_pid_file() {
  local ucc=$1
  printf '%s/TDMServer.pid' "$(dirname -- "$ucc")"
}

ut_read_server_config() {
  ut_load_conf_file "$(ut_config_dir)/server.conf" server
  local envf
  envf="$(ut_config_dir)/local.env"
  [[ -f $envf ]] || ut_die "No local.env yet. Run setup first."
  ut_load_conf_file "$envf" local
}
