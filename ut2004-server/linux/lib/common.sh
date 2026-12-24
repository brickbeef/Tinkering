#!/usr/bin/env bash
# Shared helpers for the UT2004 home server.
# Safe to source. Does not download or start anything on its own.
# shellcheck disable=SC2034 # read by setup.sh after this file is sourced

# Official UT2004 ECE disc image from OldUnreal's full-game installer.
# Size and SHA-256 are from Linux/src/entrypoints/install-ut2004.sh.
# MD5 is from Windows/Installer/install.php. Checked on 23 December 2026.
U4_ISO_SIZE=2995322880
U4_ISO_SHA256=43e9182ae20bcbc0f6f4588fee6c1b336c261f1465403118a1973b09b1a22541
U4_ISO_MD5=4ad34b16d757e0752809eb9bf5fb1fba
U4_ISO_URLS=(
  "https://files.oldunreal.net/UT2004.ISO"
  "https://files2.oldunreal.net/UT2004.ISO"
  "https://files3.oldunreal.net/UT2004.ISO"
)
U4_ARCHIVE_ZIP_SIZE=2978714427
U4_ARCHIVE_ZIP_SHA256=ab7958985a7640420991bd9cd329696a221bc90f6c56b457d0b1db8864c1de29
U4_ARCHIVE_ZIP_URL="https://archive.org/download/unreal-pc-redump/UNREAL-PC-REDUMP/Unreal%20Tournament%202004%20%28USA%29%20%28Editor%27s%20Choice%20and%20Mega%20Bonus%20Pack%29.zip"

U4_RELEASES_API="https://api.github.com/repos/OldUnreal/UT2004Patches/releases?per_page=30"

declare -gA SERVER_CONF=()
declare -gA LOCAL_CONF=()

u4_project_root() {
  if [[ -n ${UT2004_PROJECT_ROOT:-} ]]; then
    printf '%s\n' "$UT2004_PROJECT_ROOT"
    return 0
  fi
  local here
  here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
  if [[ -f $here/../setup.sh ]]; then
    cd -- "$here/../.." && pwd
  elif [[ -f $here/../../config/server.conf ]]; then
    cd -- "$here/../.." && pwd
  else
    printf '%s\n' "$here"
  fi
}

u4_config_dir() {
  if [[ -n ${UT2004_CONFIG_DIR:-} ]]; then
    printf '%s\n' "$UT2004_CONFIG_DIR"
    return 0
  fi
  printf '%s/config\n' "$(u4_project_root)"
}

u4_default_game_dir() {
  if [[ -n ${UT2004_GAME_DIR:-} ]]; then
    printf '%s\n' "$UT2004_GAME_DIR"
    return 0
  fi
  printf '%s\n' "${UT2004_LINUX_GAME_DIR:-/opt/ut2004/game}"
}

u4_log() {
  printf '%s\n' "$*" >&2
}

u4_die() {
  u4_log "error: $*"
  exit 1
}

u4_need_cmd() {
  local cmd=$1
  command -v "$cmd" >/dev/null 2>&1 || u4_die "Required program '$cmd' is not installed."
}

u4_sevenzip() {
  if command -v 7z >/dev/null 2>&1; then
    printf '%s\n' "7z"
  elif command -v 7zz >/dev/null 2>&1; then
    printf '%s\n' "7zz"
  else
    return 1
  fi
}

u4_sha256() {
  sha256sum "$1" | awk '{print $1}'
}

u4_md5() {
  md5sum "$1" | awk '{print $1}'
}

u4_file_size() {
  stat -c '%s' "$1"
}

u4_download() {
  local url=$1 dest=$2
  local tmp="${dest}.partial"
  mkdir -p -- "$(dirname -- "$dest")"
  u4_log "Downloading $url"
  curl -fL --retry 4 --retry-delay 2 -A "ut2004-server" -o "$tmp" "$url" || {
    rm -f -- "$tmp"
    return 1
  }
  mv -f -- "$tmp" "$dest"
}

u4_verify_file() {
  local path=$1 expect_size=$2 expect_sha=$3 expect_md5=${4:-}
  local actual_size actual_sha actual_md5
  [[ -f $path ]] || return 1
  actual_size=$(u4_file_size "$path")
  if [[ $actual_size != "$expect_size" ]]; then
    u4_log "Size mismatch for $(basename -- "$path"): got $actual_size, expected $expect_size."
    return 1
  fi
  actual_sha=$(u4_sha256 "$path")
  if [[ ${actual_sha,,} != "${expect_sha,,}" ]]; then
    u4_log "SHA-256 mismatch for $(basename -- "$path")."
    return 1
  fi
  if [[ -n $expect_md5 ]]; then
    actual_md5=$(u4_md5 "$path")
    if [[ ${actual_md5,,} != "${expect_md5,,}" ]]; then
      u4_log "MD5 mismatch for $(basename -- "$path")."
      return 1
    fi
  fi
  return 0
}

u4_download_verified() {
  local dest=$1 expect_size=$2 expect_sha=$3 expect_md5=$4
  shift 4
  local url
  if u4_verify_file "$dest" "$expect_size" "$expect_sha" "$expect_md5"; then
    u4_log "Using cached $(basename -- "$dest")"
    return 0
  fi
  rm -f -- "$dest"
  for url in "$@"; do
    if u4_download "$url" "$dest" && u4_verify_file "$dest" "$expect_size" "$expect_sha" "$expect_md5"; then
      return 0
    fi
    u4_log "That copy failed the published checksum. Trying the next official URL."
    rm -f -- "$dest"
  done
  return 1
}

# Newest GitHub release that is not a draft and not a preview.
# Prefer a stable tag when one exists. As of 23 December 2026 the newest
# usable tag is 3374-rc3, because OldUnreal has not published a final 3374.
u4_select_patch_tag() {
  jq -r '
    map(select((.draft | not)
      and ((.tag_name | test("(?i)preview")) | not)
      and ((.name // "" | test("(?i)preview")) | not)))
    | (map(select(((.tag_name | test("(?i)rc[0-9]+")) | not)
        and ((.name // "" | test("(?i)release candidate")) | not))) | .[0].tag_name)
      // .[0].tag_name
      // empty
  '
}

u4_fetch_releases_json() {
  local header=()
  header+=(-H "Accept: application/vnd.github+json" -H "User-Agent: ut2004-server")
  if [[ -n ${GITHUB_TOKEN:-} ]]; then
    header+=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
  fi
  curl -fsSL --retry 4 --retry-delay 2 "${header[@]}" "$U4_RELEASES_API"
}

# Print "tag url size sha256 filename" for the selected Linux or Windows patch.
u4_resolve_patch() {
  local os=$1
  local json tag asset
  if [[ -n ${UT2004_RELEASES_JSON:-} ]]; then
    json=$UT2004_RELEASES_JSON
  else
    json=$(u4_fetch_releases_json) || u4_die "Could not read the OldUnreal releases list. If GitHub rate-limited this machine, set GITHUB_TOKEN and run setup again."
  fi
  if [[ -n ${UT2004_PATCH_TAG:-} ]]; then
    tag=$UT2004_PATCH_TAG
  else
    tag=$(printf '%s' "$json" | u4_select_patch_tag)
  fi
  [[ -n $tag ]] || u4_die "No OldUnreal UT2004 patch release was found."
  if [[ $os == "linux" ]]; then
    asset=$(printf '%s' "$json" | jq -r --arg tag "$tag" '
      [ .[] | select(.tag_name == $tag) | .assets[]
        | select(.name | test("Linux-.*\\.tar\\.bz2$")) ][0]
      | if . == null then empty else
          [.browser_download_url, (.size|tostring), ((.digest // "") | sub("^sha256:"; "")), .name] | @tsv
        end
    ')
  else
    asset=$(printf '%s' "$json" | jq -r --arg tag "$tag" '
      [ .[] | select(.tag_name == $tag) | .assets[]
        | select(.name | test("Windows-.*\\.zip$"))
        | select(.name | test("XP") | not) ][0]
      | if . == null then empty else
          [.browser_download_url, (.size|tostring), ((.digest // "") | sub("^sha256:"; "")), .name] | @tsv
        end
    ')
  fi
  [[ -n $asset ]] || u4_die "Release $tag has no matching patch archive."
  printf '%s\t%s\n' "$tag" "$asset"
}

u4_load_conf_file() {
  local file=$1
  local which=$2
  local line key val
  [[ -f $file ]] || u4_die "Missing $file"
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

u4_cfg() {
  local key=$1
  local def=${2-}
  if [[ -v SERVER_CONF[$key] ]]; then
    printf '%s' "${SERVER_CONF[$key]}"
  else
    printf '%s' "$def"
  fi
}

u4_local() {
  local key=$1
  local def=${2-}
  if [[ -v LOCAL_CONF[$key] ]]; then
    printf '%s' "${LOCAL_CONF[$key]}"
  else
    printf '%s' "$def"
  fi
}

u4_is_true() {
  local v=${1,,}
  [[ $v == "1" || $v == "true" || $v == "yes" || $v == "on" ]]
}

u4_ini_bool() {
  if u4_is_true "$1"; then
    printf '%s' "True"
  else
    printf '%s' "False"
  fi
}

u4_new_password() {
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

u4_write_local_env() {
  local file=$1
  mkdir -p -- "$(dirname -- "$file")"
  umask 077
  cat >"$file" <<EOF
# Generated by ut2004-server setup. Do not commit this file.
UT_INSTALL=${LOCAL_CONF[UT_INSTALL]-}
ADMIN_PASSWORD=${LOCAL_CONF[ADMIN_PASSWORD]-}
GAME_PASSWORD=${LOCAL_CONF[GAME_PASSWORD]-}
PASSWORDS_SHOWN=${LOCAL_CONF[PASSWORDS_SHOWN]-0}
EOF
  chmod 600 "$file" || true
}

u4_ensure_passwords() {
  local file=$1
  if [[ -f $file ]]; then
    u4_load_conf_file "$file" local
  fi
  local changed=0
  if [[ -z ${LOCAL_CONF[ADMIN_PASSWORD]-} || ${LOCAL_CONF[ADMIN_PASSWORD]} == "generate-me" ]]; then
    LOCAL_CONF[ADMIN_PASSWORD]=$(u4_new_password)
    changed=1
  fi
  if [[ -z ${LOCAL_CONF[GAME_PASSWORD]-} || ${LOCAL_CONF[GAME_PASSWORD]} == "generate-me" ]]; then
    LOCAL_CONF[GAME_PASSWORD]=$(u4_new_password)
    changed=1
  fi
  if [[ -z ${LOCAL_CONF[PASSWORDS_SHOWN]-} ]]; then
    LOCAL_CONF[PASSWORDS_SHOWN]=0
    changed=1
  fi
  if ((changed)); then
    u4_write_local_env "$file"
  fi
}

u4_print_passwords() {
  local where=$1
  cat <<EOF

============================================================
Save these passwords. They will not be shown again.
Admin password (in-game admin, and web admin if you enable it): ${LOCAL_CONF[ADMIN_PASSWORD]}
Game password (needed to join): ${LOCAL_CONF[GAME_PASSWORD]}
Saved in: $where
============================================================

EOF
}

u4_reject_text() {
  local label=$1 value=$2
  [[ -n $value ]] || u4_die "$label is empty."
  case $value in
    *\"* | *\\* | *'$'* | *';'* | *'?'* | *'__'* | *$'\n'* | *$'\r'*)
      u4_die "$label cannot contain quotes, a backslash, a dollar sign, a semicolon, or a question mark."
      ;;
  esac
}

u4_game_type() {
  local raw
  raw=$(u4_cfg game_type onslaught)
  raw=${raw,,}
  case $raw in
    onslaught | ons) printf '%s' "onslaught" ;;
    ctf) printf '%s' "ctf" ;;
    assault | as) printf '%s' "assault" ;;
    tdm | team) printf '%s' "tdm" ;;
    *) u4_die "game_type must be onslaught, ctf, assault, or tdm." ;;
  esac
}

u4_game_class() {
  case $(u4_game_type) in
    onslaught) printf '%s' "Onslaught.ONSOnslaughtGame" ;;
    ctf) printf '%s' "XGame.xCTFGame" ;;
    assault) printf '%s' "UT2k4Assault.ASGameInfo" ;;
    tdm) printf '%s' "XGame.xTeamGame" ;;
  esac
}

u4_default_maps() {
  case $1 in
    onslaught) printf '%s' "ONS-Torlan,ONS-ArcticStronghold,ONS-Crossfire,ONS-Dria,ONS-Severance,ONS-RedPlanet,ONS-FrostBite,ONS-Primeval" ;;
    ctf) printf '%s' "CTF-FaceClassic,CTF-Citadel,CTF-BridgeOfFate,CTF-Magma,CTF-Grassyknoll,CTF-Smote,CTF-AbsoluteZero,CTF-Chrome" ;;
    assault) printf '%s' "AS-Convoy,AS-FallenCity,AS-MotherShip,AS-Glacier,AS-RobotFactory,AS-Junkyard" ;;
    tdm) printf '%s' "DM-Rankin,DM-Deck17,DM-Antalus,DM-Corrugation,DM-Gestalt,DM-Curse4,DM-Asbestos,DM-Metallurgy" ;;
    *) u4_die "No default maps for $1." ;;
  esac
}

u4_default_goal() {
  case $1 in
    ctf) printf '%s' "3" ;;
    tdm) printf '%s' "60" ;;
    *) printf '%s' "0" ;;
  esac
}

u4_active_maps() {
  local configured
  configured=$(u4_cfg maps "")
  if [[ -n ${configured//[[:space:]]/} ]]; then
    printf '%s' "$configured"
  else
    u4_default_maps "$(u4_game_type)"
  fi
}

u4_goal_score() {
  local configured
  configured=$(u4_cfg goal_score 0)
  if [[ -n $configured && $configured != "0" ]]; then
    printf '%s' "$configured"
  else
    u4_default_goal "$(u4_game_type)"
  fi
}

u4_trim() {
  local value=$1
  value=${value#"${value%%[![:space:]]*}"}
  value=${value%"${value##*[![:space:]]}"}
  printf '%s' "$value"
}

u4_map_base() {
  local name=$1
  name=$(u4_trim "$name")
  name=${name%%\?*}
  name=${name%.ut2}
  printf '%s' "$name"
}

u4_first_map() {
  local maps=$1
  local first
  first=${maps%%,*}
  u4_map_base "$first"
}

u4_map_entries() {
  local maps=$1
  local onslaught=${2:-0}
  local raw name
  local IFS=','
  # shellcheck disable=SC2086
  for raw in $maps; do
    name=$(u4_map_base "$raw")
    [[ -n $name ]] || continue
    [[ $name =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || u4_die "Map '$raw' must start with a letter or number and use only letters, numbers, dots, underscores, or hyphens."
    if [[ $onslaught == "1" ]]; then
      printf 'Maps=%s?LinkSetup=Default\n' "$name"
    else
      printf 'Maps=%s\n' "$name"
    fi
  done
}

u4_validate() {
  local port skill minp maxp time goal friendly name host advertise maps
  port=$(u4_cfg port 7777)
  skill=$(u4_cfg bot_skill 3)
  minp=$(u4_cfg min_players 14)
  maxp=$(u4_cfg max_players 16)
  time=$(u4_cfg time_limit 20)
  goal=$(u4_goal_score)
  friendly=$(u4_cfg friendly_fire 0)
  name=$(u4_cfg server_name "Home UT2004")
  host=$(u4_cfg join_host "127.0.0.1")
  advertise=$(u4_cfg advertise false)
  [[ $port =~ ^[0-9]+$ && $port -ge 1 && $port -le 65535 ]] || u4_die "port must be a number from 1 to 65535."
  [[ $skill =~ ^[0-7]$ ]] || u4_die "bot_skill must be a whole number from 0 to 7."
  [[ $minp =~ ^[0-9]+$ ]] || u4_die "min_players must be a whole number."
  [[ $maxp =~ ^[0-9]+$ && $maxp -ge 1 && $maxp -le 32 ]] || u4_die "max_players must be from 1 to 32."
  [[ $time =~ ^[0-9]+$ ]] || u4_die "time_limit must be a whole number."
  [[ $goal =~ ^[0-9]+$ ]] || u4_die "goal_score must be a whole number."
  [[ $friendly == "0" || $friendly == "1" ]] || u4_die "friendly_fire must be 0 or 1."
  case ${advertise,,} in
    1 | 0 | true | false | yes | no | on | off) ;;
    *) u4_die "advertise must be true or false." ;;
  esac
  u4_reject_text "server_name" "$name"
  [[ $host =~ ^[A-Za-z0-9.-]+$ ]] || u4_die "join_host must be a hostname or an IPv4 address."
  if ((maxp < minp)); then
    u4_die "max_players ($maxp) is lower than min_players ($minp). A friend could not join."
  fi
  if ((maxp == minp && minp > 0)); then
    u4_log "warning: max_players equals min_players. Leave a spare slot so a person can join before a bot leaves."
  fi
  maps=$(u4_active_maps)
  [[ -n $(u4_first_map "$maps") ]] || u4_die "maps is empty."
  u4_map_entries "$maps" 0 >/dev/null
}

u4_template() {
  local name=$1 config_dir root
  config_dir=$(u4_config_dir)
  if [[ -f $config_dir/$name ]]; then
    printf '%s\n' "$config_dir/$name"
    return 0
  fi
  root=$(u4_project_root)
  printf '%s\n' "$root/config/$name"
}

u4_fill_template() {
  local template=$1
  local viewport=$2
  local text game_type maps first web_actor web_enabled
  local ons_maps ctf_maps as_maps tdm_maps
  text=$(<"$template")
  game_type=$(u4_game_type)
  maps=$(u4_active_maps)
  first=$(u4_first_map "$maps")
  if u4_is_true "$(u4_cfg web_admin false)"; then
    web_actor="ServerActors=UWeb.WebServer"
    web_enabled=True
  else
    web_actor=""
    web_enabled=False
  fi
  ons_maps=$(u4_default_maps onslaught)
  ctf_maps=$(u4_default_maps ctf)
  as_maps=$(u4_default_maps assault)
  tdm_maps=$(u4_default_maps tdm)
  case $game_type in
    onslaught) ons_maps=$maps ;;
    ctf) ctf_maps=$maps ;;
    assault) as_maps=$maps ;;
    tdm) tdm_maps=$maps ;;
  esac
  text=${text//__SERVER_NAME__/$(u4_cfg server_name "Home UT2004")}
  text=${text//__PORT__/$(u4_cfg port 7777)}
  text=${text//__QUERY_PORT__/$(( $(u4_cfg port 7777) + 1 ))}
  text=${text//__VIEWPORT_MANAGER__/$viewport}
  text=${text//__GAME_CLASS__/$(u4_game_class)}
  text=${text//__WEB_SERVER_ACTOR__/$web_actor}
  text=${text//__DO_UPLINK__/$(u4_ini_bool "$(u4_cfg advertise false)")}
  text=${text//__WEB_ENABLED__/$web_enabled}
  text=${text//__WEB_PORT__/$(u4_cfg web_admin_port 8080)}
  text=${text//__MAX_PLAYERS__/$(u4_cfg max_players 16)}
  text=${text//__MIN_PLAYERS__/$(u4_cfg min_players 14)}
  text=${text//__TIME_LIMIT__/$(u4_cfg time_limit 20)}
  text=${text//__GOAL_SCORE__/$(u4_goal_score)}
  text=${text//__FRIENDLY_FIRE__/$(u4_cfg friendly_fire 0)}
  text=${text//__MAX_CLIENT_RATE__/$(u4_cfg max_client_rate 20000)}
  text=${text//__BOT_SKILL__/$(u4_cfg bot_skill 3)}
  text=${text//__START_MAP__/$first}
  text=${text//__ADMIN_PASSWORD__/$(u4_local ADMIN_PASSWORD)}
  text=${text//__GAME_PASSWORD__/$(u4_local GAME_PASSWORD)}
  text=${text//__ONS_MAPS__/$(u4_map_entries "$ons_maps" 1)}
  text=${text//__CTF_MAPS__/$(u4_map_entries "$ctf_maps" 0)}
  text=${text//__AS_MAPS__/$(u4_map_entries "$as_maps" 0)}
  text=${text//__TDM_MAPS__/$(u4_map_entries "$tdm_maps" 0)}
  if [[ $text == *"__"* ]]; then
    u4_die "A generated file still has an unfilled placeholder."
  fi
  printf '%s\n' "$text"
}

u4_render_files() {
  local sysdir=$1
  local viewport=$2
  local template user_template
  u4_validate
  u4_reject_text "admin password" "$(u4_local ADMIN_PASSWORD)"
  u4_reject_text "game password" "$(u4_local GAME_PASSWORD)"
  template=$(u4_template HomeServer.ini.template)
  user_template=$(u4_template HomeUser.ini.template)
  [[ -f $template && -f $user_template ]] || u4_die "Ini templates are missing."
  mkdir -p -- "$sysdir"
  umask 077
  u4_fill_template "$template" "$viewport" >"$sysdir/HomeServer.ini"
  u4_fill_template "$user_template" "$viewport" >"$sysdir/HomeUser.ini"
  chmod 600 "$sysdir/HomeServer.ini" "$sysdir/HomeUser.ini" || true
  u4_first_map "$(u4_active_maps)"
  printf '\n'
}

u4_maps_dir() {
  local root=$1
  if [[ -d $root/Maps ]]; then
    printf '%s\n' "$root/Maps"
  elif [[ -d $root/maps ]]; then
    printf '%s\n' "$root/maps"
  else
    return 1
  fi
}

u4_find_ucc() {
  local root=$1
  local candidate
  local list=(
    "$root/System/UCC"
    "$root/System/ucc-bin-amd64"
    "$root/System/ucc-bin"
    "$root/SystemARM64/UCC"
    "$root/SystemARM64/ucc-bin-arm64"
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

u4_find_client() {
  local root=$1
  local candidate
  local list=(
    "$root/System/UT2004"
    "$root/System/ut2004-bin-amd64"
    "$root/System/ut2004-bin"
    "$root/SystemARM64/UT2004"
    "$root/SystemARM64/ut2004-bin-arm64"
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

u4_is_install() {
  local root=$1
  local maps
  [[ -d $root ]] || return 1
  u4_find_ucc "$root" >/dev/null || return 1
  maps=$(u4_maps_dir "$root") || return 1
  shopt -s nullglob
  local files=("$maps"/*.ut2 "$maps"/*.UT2)
  shopt -u nullglob
  ((${#files[@]} > 0))
}

u4_disc_root() {
  local base=$1
  if [[ -d $base/Disk1 || -d $base/disk1 ]]; then
    printf '%s\n' "$base"
    return 0
  fi
  local dir
  for dir in "$base"/*; do
    if [[ -d $dir/Disk1 || -d $dir/disk1 ]]; then
      printf '%s\n' "$dir"
      return 0
    fi
  done
  return 1
}

u4_copy_group() {
  local src=$1 dest=$2
  [[ -d $src ]] || return 0
  mkdir -p -- "$dest"
  cp -a "$src/." "$dest/"
}

u4_install_unshielded() {
  local data=$1 dest=$2
  mkdir -p -- "$dest"
  u4_copy_group "$data/All_Animations" "$dest/Animations"
  u4_copy_group "$data/All_Benchmark" "$dest/Benchmark"
  u4_copy_group "$data/All_ForceFeedback" "$dest/ForceFeedback"
  u4_copy_group "$data/All_Help" "$dest/Help"
  u4_copy_group "$data/All_KarmaData" "$dest/KarmaData"
  u4_copy_group "$data/All_Maps" "$dest/Maps"
  u4_copy_group "$data/All_Music" "$dest/Music"
  u4_copy_group "$data/All_StaticMeshes" "$dest/StaticMeshes"
  u4_copy_group "$data/All_Textures" "$dest/Textures"
  u4_copy_group "$data/All_Web" "$dest/Web"
  u4_copy_group "$data/English_Manual" "$dest/Manual"
  if [[ -d $data/English_Sounds_Speech_System_Help ]]; then
    cp -a "$data/English_Sounds_Speech_System_Help/." "$dest/"
  fi
  # The Linux patch supplies the engine. Drop leftover Windows binaries from the disc.
  rm -f -- "$dest"/System/*.exe "$dest"/System/*.dll "$dest"/System/*.bat 2>/dev/null || true
}

u4_apply_patch_archive() {
  local archive=$1 dest=$2
  mkdir -p -- "$dest"
  tar -xjf "$archive" -C "$dest"
  shopt -s nullglob
  chmod a+x "$dest"/System/UCC "$dest"/System/UT2004 \
    "$dest"/System/ucc-bin* "$dest"/System/ut2004-bin* \
    "$dest"/SystemARM64/UCC "$dest"/SystemARM64/UT2004 \
    "$dest"/SystemARM64/ucc-bin* "$dest"/SystemARM64/ut2004-bin* 2>/dev/null || true
  shopt -u nullglob
}

u4_patch_marker() {
  printf '%s/ut2004-server-patch.txt' "$1"
}

u4_installed_patch_tag() {
  local marker
  marker=$(u4_patch_marker "$1")
  if [[ -f $marker ]]; then
    awk 'NR==1 {print; exit}' "$marker"
  fi
}

u4_mark_patch() {
  printf '%s\n' "$2" >"$(u4_patch_marker "$1")"
}

u4_server_url() {
  local map=$1
  # QuickStart lets bots start the match when nobody is connected yet.
  # NumBots is the initial fill, up to MinPlayers. Both are UnrealAdmin command-line options.
  printf '%s?game=%s?MinPlayers=%s?NumBots=%s?GameDifficulty=%s?MaxPlayers=%s?QuickStart=True' \
    "$map" "$(u4_game_class)" "$(u4_cfg min_players 14)" "$(u4_cfg min_players 14)" "$(u4_cfg bot_skill 3)" "$(u4_cfg max_players 16)"
}

u4_pid_file() {
  printf '%s/HomeServer.pid' "$1"
}

u4_read_server_config() {
  u4_load_conf_file "$(u4_config_dir)/server.conf" server
  local envf
  envf="$(u4_config_dir)/local.env"
  [[ -f $envf ]] || u4_die "No local.env yet. Run setup first."
  u4_load_conf_file "$envf" local
}
