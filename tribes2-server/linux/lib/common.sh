#!/usr/bin/env bash
# Shared helpers for the Tribes 2 home server.
# Safe to source. Does not download or start anything on its own.

# shellcheck disable=SC2034 # read by setup.sh after this file is sourced

# Freeware installer linked from https://www.tribesnext.com/ ("Download TRIBES 2").
# Size and MD5 match the file the TribesNEXT Linux-server thread has quoted
# since 2010. SHA-256 was computed from that URL on 5 December 2026.
T2_GAME_URL="https://depot.tribes2.net/legacy/tribes2gsi.exe"
T2_GAME_SIZE=564721416
T2_GAME_SHA256=fe054cc0263a5a97e54d793a898ce9a471a8a5c76ad9920a64810e614b9ad58d
T2_GAME_MD5=93460541ddd3bdff9b30829ba04f2186
T2_GAME_NAME="tribes2gsi.exe"
# Tribes2.exe after a correct GameData layout, before the TribesNEXT patch.
# The preview patch does not change this file. Checked 5 December 2026.
T2_EXE_SIZE=4354048
T2_EXE_SHA256=7ad1d40a6aa74a25d089af6bd6f34fcc20a172fd5932ded82c69fca673e7f8f9

# Latest TribesNEXT patch on 5 December 2026. The tribesnext.com home page
# still calls RC2a the stable patch and points here for modern systems.
# File version in the installer is 2025.9.22.1. SHA-256 computed that day.
T2_PREVIEW_URL="https://www.tribesnext.com/files/TribesNEXT_20250922_preview.exe"
T2_PREVIEW_SIZE=6428104
T2_PREVIEW_SHA256=8ddeffa98416ee82e607b044e39209524f380a9aaf5065d37d9566b49759d86d
T2_PREVIEW_MD5=28c9a242c26e08124553941b6a758d3e
T2_PREVIEW_NAME="TribesNEXT_20250922_preview.exe"
T2_PREVIEW_ID="20250922"

# The patch tribesnext.com labels "RC2a [stable]". The file served on
# 5 December 2026 is not the 2009 binary: its MD5 changed, and the site
# last-modified the URL on 25 September 2024. SHA-256 was computed from
# that download on 5 December 2026.
T2_RC2A_URL="https://www.tribesnext.com/files/TribesNext_rc2a.exe"
T2_RC2A_SIZE=771296
T2_RC2A_SHA256=1425a61a31b521322766c14ad0f8a17b846405f75a5bcdd631e8d9adfe4bb7d5
T2_RC2A_MD5=6ab4600aa0ea70861f7fe86fae63cf71
T2_RC2A_NAME="TribesNext_rc2a.exe"
T2_RC2A_ID="rc2a"

# Roboto's Advanced Bot Maps for Base, v1.2, attached to the TribesNEXT
# thread. Size and SHA-256 computed from that attachment on 24 December 2026.
T2_ADVBOTS_URL="https://www.tribesnext.com/forum/uploads/6C135S6IUBWW/advancedbotmapsforbasemod-v1-2.zip"
T2_ADVBOTS_SIZE=40682210
T2_ADVBOTS_SHA256=c5d6f2fea23a205c79ab62972196f17f46ece5902c3de321f255c51d473d3f49
T2_ADVBOTS_NAME="advancedbotmapsforbasemod-v1-2.zip"
T2_ADVBOTS_MARKER="advbasebots-v1.2"

declare -gA SERVER_CONF=()
declare -gA LOCAL_CONF=()

t2_project_root() {
  if [[ -n ${T2_PROJECT_ROOT:-} ]]; then
    printf '%s\n' "$T2_PROJECT_ROOT"
    return 0
  fi
  local here
  here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
  if [[ -f $here/../config/server.conf ]]; then
    cd -- "$here/.." && pwd
  elif [[ -f $here/../../config/server.conf ]]; then
    cd -- "$here/../.." && pwd
  else
    printf '%s\n' "$here"
  fi
}

t2_config_dir() {
  if [[ -n ${T2_CONFIG_DIR:-} ]]; then
    printf '%s\n' "$T2_CONFIG_DIR"
    return 0
  fi
  printf '%s/config\n' "$(t2_project_root)"
}

t2_log() {
  printf '%s\n' "$*" >&2
}

t2_die() {
  t2_log "error: $*"
  exit 1
}

t2_need_cmd() {
  local cmd=$1
  command -v "$cmd" >/dev/null 2>&1 || t2_die "Required program '$cmd' is not installed."
}

t2_sha256() {
  sha256sum "$1" | awk '{print $1}'
}

t2_md5() {
  md5sum "$1" | awk '{print $1}'
}

t2_file_size() {
  stat -c '%s' "$1"
}

# preview (default) or rc2a. "stable" is the label on the website for RC2a.
t2_patch_choice() {
  local raw=${T2_PATCH:-preview}
  raw=${raw,,}
  case $raw in
    preview | 20250922 | qol) printf '%s\n' "preview" ;;
    rc2a | stable) printf '%s\n' "rc2a" ;;
    *) t2_die "T2_PATCH must be preview or rc2a (stable)." ;;
  esac
}

# Print url, size, sha256, md5, filename, id separated by tabs.
t2_patch_spec() {
  local choice
  choice=$(t2_patch_choice)
  if [[ $choice == "preview" ]]; then
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
      "$T2_PREVIEW_URL" "$T2_PREVIEW_SIZE" "$T2_PREVIEW_SHA256" \
      "$T2_PREVIEW_MD5" "$T2_PREVIEW_NAME" "$T2_PREVIEW_ID"
  else
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
      "$T2_RC2A_URL" "$T2_RC2A_SIZE" "$T2_RC2A_SHA256" \
      "$T2_RC2A_MD5" "$T2_RC2A_NAME" "$T2_RC2A_ID"
  fi
}

t2_download() {
  local url=$1 dest=$2
  local tmp="${dest}.partial"
  mkdir -p -- "$(dirname -- "$dest")"
  t2_log "Downloading $url"
  curl -fL --retry 4 --retry-delay 2 -A "tribes2-server" -o "$tmp" "$url" || {
    rm -f -- "$tmp"
    return 1
  }
  mv -f -- "$tmp" "$dest"
}

t2_verify_file() {
  local path=$1 expect_size=$2 expect_sha=$3 expect_md5=${4:-}
  local actual_size actual_sha actual_md5
  [[ -f $path ]] || return 1
  actual_size=$(t2_file_size "$path")
  if [[ $actual_size != "$expect_size" ]]; then
    t2_log "Size mismatch for $(basename -- "$path"): got $actual_size, expected $expect_size."
    return 1
  fi
  actual_sha=$(t2_sha256 "$path")
  if [[ ${actual_sha,,} != "${expect_sha,,}" ]]; then
    t2_log "SHA-256 mismatch for $(basename -- "$path")."
    return 1
  fi
  if [[ -n $expect_md5 ]]; then
    actual_md5=$(t2_md5 "$path")
    if [[ ${actual_md5,,} != "${expect_md5,,}" ]]; then
      t2_log "MD5 mismatch for $(basename -- "$path")."
      return 1
    fi
  fi
  return 0
}

# $1 cache file, $2 size, $3 sha256, $4 md5, $5 url.
t2_download_verified() {
  local dest=$1 expect_size=$2 expect_sha=$3 expect_md5=$4 url=$5
  if t2_verify_file "$dest" "$expect_size" "$expect_sha" "$expect_md5"; then
    t2_log "Using cached $(basename -- "$dest")"
    return 0
  fi
  rm -f -- "$dest"
  if t2_download "$url" "$dest" && t2_verify_file "$dest" "$expect_size" "$expect_sha" "$expect_md5"; then
    return 0
  fi
  t2_log "That copy failed the checksum. Not using it."
  rm -f -- "$dest"
  return 1
}

t2_load_conf_file() {
  local file=$1
  local which=$2
  local line key val
  [[ -f $file ]] || t2_die "Missing $file"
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

t2_cfg() {
  local key=$1
  local def=${2-}
  if [[ -v SERVER_CONF[$key] ]]; then
    printf '%s' "${SERVER_CONF[$key]}"
  else
    printf '%s' "$def"
  fi
}

t2_local() {
  local key=$1
  local def=${2-}
  if [[ -v LOCAL_CONF[$key] ]]; then
    printf '%s' "${LOCAL_CONF[$key]}"
  else
    printf '%s' "$def"
  fi
}

t2_is_true() {
  local v=${1,,}
  [[ $v == "1" || $v == "true" || $v == "yes" || $v == "on" ]]
}

t2_new_password() {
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

t2_write_local_env() {
  local file=$1
  umask 077
  cat >"$file" <<EOF
# Generated by tribes2-server setup. Do not commit this file.
T2_INSTALL=${LOCAL_CONF[T2_INSTALL]-}
T2_PATCH=${LOCAL_CONF[T2_PATCH]-preview}
ADMIN_PASSWORD=${LOCAL_CONF[ADMIN_PASSWORD]-}
GAME_PASSWORD=${LOCAL_CONF[GAME_PASSWORD]-}
PASSWORDS_SHOWN=${LOCAL_CONF[PASSWORDS_SHOWN]-0}
EOF
  chmod 600 "$file" || true
}

t2_ensure_passwords() {
  local file=$1
  if [[ -f $file ]]; then
    t2_load_conf_file "$file" local
  fi
  local changed=0
  if [[ -z ${LOCAL_CONF[ADMIN_PASSWORD]-} || ${LOCAL_CONF[ADMIN_PASSWORD]} == "generate-me" ]]; then
    LOCAL_CONF[ADMIN_PASSWORD]=$(t2_new_password)
    changed=1
  fi
  if [[ -z ${LOCAL_CONF[GAME_PASSWORD]-} || ${LOCAL_CONF[GAME_PASSWORD]} == "generate-me" ]]; then
    LOCAL_CONF[GAME_PASSWORD]=$(t2_new_password)
    changed=1
  fi
  if [[ -z ${LOCAL_CONF[T2_PATCH]-} ]]; then
    LOCAL_CONF[T2_PATCH]=$(t2_patch_choice)
    changed=1
  fi
  if [[ -z ${LOCAL_CONF[PASSWORDS_SHOWN]-} ]]; then
    LOCAL_CONF[PASSWORDS_SHOWN]=0
    changed=1
  fi
  if ((changed)); then
    t2_write_local_env "$file"
  fi
}

t2_print_passwords() {
  local where=$1
  cat <<EOF

============================================================
Save these passwords. They will not be shown again.
Admin password (in the game console, SAD): ${LOCAL_CONF[ADMIN_PASSWORD]}
Game password (needed to join): ${LOCAL_CONF[GAME_PASSWORD]}
Saved in: $where
============================================================

EOF
}

t2_reset_start_map() {
  T2_CHOSEN_START_MAP=""
}

t2_requested_start_map() {
  local value
  if [[ -n ${T2_CLI_MAP:-} ]]; then
    value=$T2_CLI_MAP
  else
    value=$(t2_cfg start_map random)
  fi
  value=${value#"${value%%[![:space:]]*}"}
  value=${value%"${value##*[![:space:]]}"}
  value=${value%.mis}
  if [[ -z $value || ${value,,} == "random" ]]; then
    printf '%s' random
  else
    printf '%s' "$value"
  fi
}

t2_collect_maps() {
  local maps=$1
  local -n t2_map_dest=$2
  local raw name
  local IFS=','
  t2_map_dest=()
  # shellcheck disable=SC2086
  for raw in $maps; do
    name=${raw#"${raw%%[![:space:]]*}"}
    name=${name%"${name##*[![:space:]]}"}
    name=${name%.mis}
    [[ -n $name ]] || continue
    t2_map_dest+=("$name")
  done
}

t2_first_map() {
  t2_start_map "$1"
}

t2_start_map() {
  local maps=$1
  local requested
  local -a list=()
  if [[ -n ${T2_CHOSEN_START_MAP:-} ]]; then
    printf '%s' "$T2_CHOSEN_START_MAP"
    return 0
  fi
  requested=$(t2_requested_start_map)
  t2_collect_maps "$maps" list
  ((${#list[@]} > 0)) || t2_die "maps is empty."
  if [[ $requested == "random" ]]; then
    T2_CHOSEN_START_MAP=${list[$((RANDOM % ${#list[@]}))]}
  else
    [[ $requested =~ ^[A-Za-z0-9_]+$ ]] || t2_die "start_map '$requested' must be random or a mission name."
    T2_CHOSEN_START_MAP=$requested
  fi
  printf '%s' "$T2_CHOSEN_START_MAP"
}

t2_rotated_maps_csv() {
  local maps=$1 start=$2
  local -a list=() rotated=()
  local map found=0 first=1
  t2_collect_maps "$maps" list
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
  else
    rotated=("$start" "${list[@]}")
  fi
  for map in "${rotated[@]}"; do
    if ((first)); then
      printf '%s' "$map"
      first=0
    else
      printf ',%s' "$map"
    fi
  done
}

t2_map_lines() {
  local maps=$1
  local raw name i=0
  local IFS=','
  # shellcheck disable=SC2086
  for raw in $maps; do
    name=${raw#"${raw%%[![:space:]]*}"}
    name=${name%"${name##*[![:space:]]}"}
    name=${name%.mis}
    [[ -n $name ]] || continue
    # The dollar sign is TorqueScript, not a shell expansion.
    # shellcheck disable=SC2016
    printf '$HomeServer::Map[%s] = "%s";\n' "$i" "$name"
    i=$((i + 1))
  done
}

t2_map_count() {
  local maps=$1
  local raw name i=0
  local IFS=','
  # shellcheck disable=SC2086
  for raw in $maps; do
    name=${raw#"${raw%%[![:space:]]*}"}
    name=${name%"${name##*[![:space:]]}"}
    name=${name%.mis}
    [[ -n $name ]] || continue
    i=$((i + 1))
  done
  printf '%s' "$i"
}

# Hundredths of the 0.00-0.99 range. Skill 7 is 0.99. Skill 4 rounds to 0.57.
t2_bot_difficulty() {
  local skill=$1
  local num=$(((skill * 99 + 3) / 7))
  printf '%d.%02d' $((num / 100)) $((num % 100))
}

t2_bot_pack() {
  local raw
  raw=$(t2_cfg bot_pack advbasebots)
  raw=${raw,,}
  case $raw in
    stock | base) printf '%s\n' "stock" ;;
    advbasebots | advanced) printf '%s\n' "advbasebots" ;;
    *) t2_die "bot_pack must be advbasebots or stock." ;;
  esac
}

t2_mod_name() {
  if [[ $(t2_bot_pack) == "advbasebots" ]]; then
    printf '%s\n' "advbasebots"
  else
    printf '%s\n' "base"
  fi
}

t2_bot_difficulty_min() {
  local skill low
  skill=$(t2_cfg bot_skill 5)
  low=$((skill - 2))
  ((low < 0)) && low=0
  t2_bot_difficulty "$low"
}

t2_bot_difficulty_max() {
  local skill high
  skill=$(t2_cfg bot_skill 5)
  high=$((skill + 1))
  ((high > 7)) && high=7
  t2_bot_difficulty "$high"
}

t2_bot_profiles() {
  local names=(Storm Havoc Razor Viper Ghost Frost Blitz Hawk Wolf Ridge SkiSun FlagRun GenCamp Mortar Shrike Tailgun Repair Sensor Capper Chase Turtle Llama Heavy Scout)
  local voices=(Male1 Male2 Female1 Female2 Bioderm)
  local i skill offense voice pitch
  for i in "${!names[@]}"; do
    skill=$(awk -v i="$i" 'BEGIN { printf "%.2f", 0.48 + ((i % 8) * 0.06) }')
    offense=$(awk -v i="$i" 'BEGIN { printf "%.2f", 0.25 + ((i % 6) * 0.12) }')
    voice=${voices[$((i % 5))]}
    pitch=$(awk -v i="$i" 'BEGIN { printf "%.2f", 0.90 + ((i % 5) * 0.05) }')
    # The dollar sign is TorqueScript, not a shell expansion.
    # shellcheck disable=SC2016
    printf '$BotProfile[%s, name] = "%s";\n' "$i" "${names[$i]}"
    # shellcheck disable=SC2016
    printf '$BotProfile[%s, skill] = %s;\n' "$i" "$skill"
    # shellcheck disable=SC2016
    printf '$BotProfile[%s, offense] = %s;\n' "$i" "$offense"
    # shellcheck disable=SC2016
    printf '$BotProfile[%s, voice] = "%s";\n' "$i" "$voice"
    # shellcheck disable=SC2016
    printf '$BotProfile[%s, voicePitch] = %s;\n' "$i" "$pitch"
  done
}

t2_reject_torque() {
  local label=$1 value=$2
  [[ -n $value ]] || t2_die "$label is empty."
  case $value in
    *\"* | *\\* | *'$'* | *%* | *@* | *';'* | *'__'* | *$'\n'* | *$'\r'*)
      t2_die "$label cannot contain quotes, a backslash, a dollar sign, or a semicolon."
      ;;
  esac
}

t2_validate_server_conf() {
  local port skill bots maxp name mtype map maps
  port=$(t2_cfg port 28000)
  skill=$(t2_cfg bot_skill 5)
  bots=$(t2_cfg bot_count 20)
  maxp=$(t2_cfg max_players 24)
  name=$(t2_cfg server_name "Home CTF")
  mtype=$(t2_cfg mission_type CTF)
  maps=$(t2_cfg maps "")
  [[ $port =~ ^[0-9]+$ && $port -ge 1 && $port -le 65535 ]] || t2_die "port must be a number from 1 to 65535."
  [[ $skill =~ ^[0-7]$ ]] || t2_die "bot_skill must be a whole number from 0 to 7."
  [[ $bots =~ ^[0-9]+$ && $bots -le 64 ]] || t2_die "bot_count must be a whole number from 0 to 64."
  [[ $maxp =~ ^[0-9]+$ && $maxp -ge 1 && $maxp -le 64 ]] || t2_die "max_players must be from 1 to 64."
  local time_limit damage pack chatter
  time_limit=$(t2_cfg time_limit 30)
  damage=$(t2_cfg team_damage 0)
  pack=$(t2_cfg bot_pack advbasebots)
  chatter=$(t2_cfg bot_chatter true)
  [[ $time_limit =~ ^[0-9]+$ && $time_limit -le 999 ]] || t2_die "time_limit must be a whole number of minutes."
  [[ $damage == "0" || $damage == "1" ]] || t2_die "team_damage must be 0 or 1."
  case ${pack,,} in
    advbasebots | advanced | stock | base) ;;
    *) t2_die "bot_pack must be advbasebots or stock." ;;
  esac
  case ${chatter,,} in
    1 | 0 | true | false | yes | no | on | off) ;;
    *) t2_die "bot_chatter must be true or false." ;;
  esac
  t2_reject_torque "server_name" "$name"
  [[ $mtype =~ ^[A-Za-z0-9_]+$ ]] || t2_die "mission_type must be letters, numbers, or underscores."
  map=$(t2_first_map "$maps")
  [[ -n $map ]] || t2_die "maps is empty."
  local raw one
  local IFS=','
  # shellcheck disable=SC2086
  for raw in $maps; do
    one=${raw#"${raw%%[![:space:]]*}"}
    one=${one%"${one##*[![:space:]]}"}
    one=${one%.mis}
    [[ -n $one ]] || continue
    [[ $one =~ ^[A-Za-z0-9_]+$ ]] || t2_die "Map '$one' is not a mission name. Use letters, numbers, and underscores."
  done
  if ((bots > 0 && maxp <= bots)); then
    t2_die "max_players ($maxp) is not above bot_count ($bots). Leave a spare slot so a person can join."
  fi
}

t2_fill_template() {
  local template=$1
  local text
  t2_start_map "$(t2_cfg maps "")" >/dev/null
  text=$(<"$template")
  local maps first count lines bots skill advertise master beat online enabled
  local diffmin diffmax chatter disablechat profiles
  maps=$(t2_cfg maps "")
  first=$(t2_start_map "$maps")
  maps=$(t2_rotated_maps_csv "$maps" "$first")
  count=$(t2_map_count "$maps")
  lines=$(t2_map_lines "$maps")
  bots=$(t2_cfg bot_count 20)
  skill=$(t2_cfg bot_skill 5)
  diffmin=$(t2_bot_difficulty_min)
  diffmax=$(t2_bot_difficulty_max)
  profiles=$(t2_bot_profiles)
  if ((bots > 0)); then
    enabled=1
  else
    enabled=0
  fi
  if t2_is_true "$(t2_cfg advertise false)"; then
    advertise=true
    master="master.tribesnext.com"
    beat=5
    online=true
  else
    advertise=false
    master="master.invalid"
    beat=1440
    online=false
  fi
  if t2_is_true "$(t2_cfg bot_chatter true)"; then
    chatter=true
    disablechat=0
  else
    chatter=false
    disablechat=1
  fi
  text=${text//__SERVER_NAME__/$(t2_cfg server_name "Home CTF")}
  text=${text//__PORT__/$(t2_cfg port 28000)}
  text=${text//__MAX_PLAYERS__/$(t2_cfg max_players 24)}
  text=${text//__BOT_COUNT__/$bots}
  text=${text//__BOTS_ENABLED__/$enabled}
  text=${text//__BOT_DIFFICULTY_MIN__/$diffmin}
  text=${text//__BOT_DIFFICULTY_MAX__/$diffmax}
  text=${text//__AI_DISABLE_CHAT__/$disablechat}
  text=${text//__BOT_CHATTER__/$chatter}
  text=${text//__BOT_PROFILES__/$profiles}
  text=${text//__START_MAP__/$first}
  text=${text//__MISSION_TYPE__/$(t2_cfg mission_type CTF)}
  text=${text//__TIME_LIMIT__/$(t2_cfg time_limit 30)}
  text=${text//__TEAM_DAMAGE__/$(t2_cfg team_damage 0)}
  text=${text//__ADMIN_PASSWORD__/$(t2_local ADMIN_PASSWORD)}
  text=${text//__GAME_PASSWORD__/$(t2_local GAME_PASSWORD)}
  text=${text//__TN_MASTER__/$master}
  text=${text//__TN_BEAT__/$beat}
  text=${text//__PLAYING_ONLINE__/$online}
  text=${text//__ADVERTISE__/$advertise}
  text=${text//__MAP_COUNT__/$count}
  text=${text//__MAP_LINES__/$lines}
  if [[ $text == *"__"* ]]; then
    t2_die "A generated script still has an unfilled placeholder."
  fi
  printf '%s\n' "$text"
}

t2_base_dir() {
  local root=$1
  if [[ -d $root/base ]]; then
    printf '%s\n' "$root/base"
  elif [[ -d $root/Base ]]; then
    printf '%s\n' "$root/Base"
  else
    printf '%s\n' "$root/base"
  fi
}

t2_mod_dir() {
  local root=$1
  if [[ $(t2_bot_pack) == "advbasebots" ]]; then
    printf '%s\n' "$root/advbasebots"
  else
    t2_base_dir "$root"
  fi
}

t2_render_files() {
  local gamedir=$1
  local root config_dir base prefs auto
  root=$(t2_project_root)
  config_dir=$(t2_config_dir)
  t2_reset_start_map
  t2_validate_server_conf
  [[ -n $(t2_local ADMIN_PASSWORD) && -n $(t2_local GAME_PASSWORD) ]] || t2_die "Passwords are missing. Run setup first."
  base=$(t2_mod_dir "$gamedir")
  prefs=$base/prefs
  auto=$base/scripts/autoexec
  mkdir -p -- "$prefs" "$auto"
  local prefs_template=$config_dir/ServerPrefs.cs.template
  local auto_template=$config_dir/autoexec.cs.template
  if [[ ! -f $prefs_template ]]; then
    prefs_template=$root/config/ServerPrefs.cs.template
    auto_template=$root/config/autoexec.cs.template
  fi
  [[ -f $prefs_template && -f $auto_template ]] || t2_die "Script templates are missing."
  umask 077
  t2_fill_template "$prefs_template" >"$prefs/ServerPrefs.cs"
  t2_fill_template "$auto_template" >"$auto/zz-home-server.cs"
  chmod 600 "$prefs/ServerPrefs.cs" "$auto/zz-home-server.cs" || true
  # A join shortcut must not be waiting in the folder the server is about to load.
  rm -f -- "$auto/zz-join-local.cs"
  t2_first_map "$(t2_cfg maps "")"
}

t2_launch_args() {
  local map=${1-}
  local type bots
  if [[ -z $map ]]; then
    map=$(t2_first_map "$(t2_cfg maps "")")
  fi
  type=$(t2_cfg mission_type CTF)
  bots=$(t2_cfg bot_count 20)
  local mod
  mod=$(t2_mod_name)
  if t2_is_true "$(t2_cfg advertise false)"; then
    printf '%s\n' "-online -dedicated -mod $mod -mission $map $type -bot $bots"
  else
    printf '%s\n' "-dedicated -mod $mod -mission $map $type -bot $bots"
  fi
}

t2_write_join_script() {
  local gamedir=$1
  local base address pass file
  base=$(t2_mod_dir "$gamedir")
  address="127.0.0.1:$(t2_cfg port 28000)"
  pass=$(t2_local GAME_PASSWORD)
  t2_reject_torque "game password" "$pass"
  file=$base/scripts/autoexec/zz-join-local.cs
  mkdir -p -- "$(dirname -- "$file")"
  umask 077
  cat >"$file" <<EOF
// One-shot local join. A dedicated server ignores this file.
// JoinGame is defined later in GameGui.cs, so this waits until the LAN shell is up.
// JoinGame reads \$JoinGamePassword.
if (\$LaunchMode \$= "DedicatedServer")
   return;
deleteFile("scripts/autoexec/zz-join-local.cs");
\$HomeJoinAddress = "$address";
\$JoinGamePassword = "$pass";
\$PlayingOnline = false;
function HomeJoinAttempt()
{
   JoinGame(\$HomeJoinAddress);
}
schedule(8000, 0, "HomeJoinAttempt");
EOF
  chmod 600 "$file" || true
}

t2_is_install() {
  local root=$1
  [[ -n $root && -d $root ]] || return 1
  [[ -f $root/Tribes2.exe || -f $root/tribes2.exe ]] || return 1
  [[ -d $root/base || -d $root/Base ]] || return 1
}

t2_find_exe() {
  local root=$1
  if [[ -f $root/Tribes2.exe ]]; then
    printf '%s\n' "$root/Tribes2.exe"
  elif [[ -f $root/tribes2.exe ]]; then
    printf '%s\n' "$root/tribes2.exe"
  else
    return 1
  fi
}

t2_patch_marker() {
  printf '%s/tribes2-server-patch.txt' "$1"
}

t2_installed_patch_id() {
  local marker
  marker=$(t2_patch_marker "$1")
  if [[ -f $marker ]]; then
    awk 'NR==1 {print; exit}' "$marker"
  fi
}

t2_mark_patch() {
  printf '%s\n' "$2" >"$(t2_patch_marker "$1")"
}

t2_patch_present() {
  local root=$1 choice=$2
  if [[ $choice == "preview" ]]; then
    [[ -f $root/IFC22.dll || -f $root/ifc22.dll ]]
  else
    [[ -f $root/t2dll.dll || -f $root/T2dll.dll ]]
  fi
}

t2_pid_file() {
  printf '%s/HomeServer.pid' "$1"
}

t2_layout_file() {
  local config_dir root
  config_dir=$(t2_config_dir)
  if [[ -f $config_dir/wise-layout.txt ]]; then
    printf '%s\n' "$config_dir/wise-layout.txt"
    return 0
  fi
  root=$(t2_project_root)
  printf '%s\n' "$root/config/wise-layout.txt"
}

# $1 is the flat Wise /X directory. $2 is the GameData folder to create.
# wise-layout.txt maps each base name to its path. Names in this installer are unique.
t2_apply_wise_layout() {
  local flat=$1 dest=$2
  local layout line base rel key src found=0 expected=0
  layout=$(t2_layout_file)
  [[ -f $layout ]] || t2_die "Missing $layout"
  [[ -d $flat ]] || t2_die "Missing extract folder $flat"
  mkdir -p -- "$dest"
  local -A wanted=()
  while IFS= read -r line || [[ -n $line ]]; do
    line=${line%$'\r'}
    [[ $line =~ ^[[:space:]]*# ]] && continue
    [[ -z $line ]] && continue
    [[ $line == *$'\t'* ]] || t2_die "Bad layout line: $line"
    base=${line%%$'\t'*}
    rel=${line#*$'\t'}
    [[ -n $base && -n $rel ]] || t2_die "Bad layout line: $line"
    [[ $rel != /* && $rel != *$'\n'* && $rel != *..* ]] || t2_die "Layout path escapes the game folder: $rel"
    wanted[${base,,}]=$rel
    expected=$((expected + 1))
  done <"$layout"
  (( expected > 0 )) || t2_die "The layout file is empty."
  shopt -s nullglob
  for src in "$flat"/*; do
    [[ -f $src ]] || continue
    key=$(basename -- "$src")
    key=${key,,}
    if [[ -v wanted[$key] ]]; then
      rel=${wanted[$key]}
      mkdir -p -- "$dest/$(dirname -- "$rel")"
      cp -f -- "$src" "$dest/$rel"
      found=$((found + 1))
    fi
  done
  shopt -u nullglob
  (( found == expected )) || t2_die "The extract is missing files. Copied $found of $expected."
  [[ -f $dest/Tribes2.exe ]] || t2_die "Tribes2.exe was not laid out."
  local sha size
  size=$(t2_file_size "$dest/Tribes2.exe")
  [[ $size == "$T2_EXE_SIZE" ]] || t2_die "Tribes2.exe size was $size, expected $T2_EXE_SIZE."
  sha=$(t2_sha256 "$dest/Tribes2.exe")
  [[ ${sha,,} == "${T2_EXE_SHA256,,}" ]] || t2_die "Tribes2.exe did not match the expected hash."
}

t2_advbots_marker() {
  printf '%s/advbasebots/tribes2-server-botpack.txt' "$1"
}

t2_advbots_present() {
  local root=$1 marker
  marker=$(t2_advbots_marker "$root")
  [[ -f $marker ]] || return 1
  [[ $(awk 'NR==1 {print; exit}' "$marker") == "$T2_ADVBOTS_MARKER" ]] || return 1
  [[ -f $root/advbasebots/morebots.vl2 ]]
}

t2_install_advbots() {
  local dest=$1 cache archive stage src
  if [[ $(t2_bot_pack) != "advbasebots" ]]; then
    t2_log "bot_pack=stock. Leaving the original Base bots in place."
    return 0
  fi
  if t2_advbots_present "$dest"; then
    t2_log "Advanced Bot Maps v1.2 is already installed."
    return 0
  fi
  t2_need_cmd unzip
  cache=${T2_CACHE_DIR:-/var/cache/tribes2-server}
  mkdir -p -- "$cache"
  archive=$cache/$T2_ADVBOTS_NAME
  t2_log "Downloading Advanced Bot Maps for Base v1.2 from the TribesNEXT attachment."
  t2_download_verified "$archive" "$T2_ADVBOTS_SIZE" "$T2_ADVBOTS_SHA256" "" "$T2_ADVBOTS_URL" \
    || t2_die "The bot pack download did not match the checksum."
  stage=$(mktemp -d)
  unzip -o -q "$archive" -d "$stage"
  src=$stage/Tribes2InstallFolder/GameData/advbasebots
  [[ -d $src ]] || t2_die "The bot pack zip did not contain GameData/advbasebots."
  rm -rf -- "$dest/advbasebots"
  mkdir -p -- "$dest/advbasebots"
  cp -a -- "$src/." "$dest/advbasebots/"
  rm -f -- "$dest/advbasebots/prefs/ClientPrefs.cs"
  printf '%s\n' "$T2_ADVBOTS_MARKER" >"$(t2_advbots_marker "$dest")"
  rm -rf -- "$stage"
  t2_log "Installed Advanced Bot Maps into $dest/advbasebots"
}

t2_read_server_config() {
  t2_load_conf_file "$(t2_config_dir)/server.conf" server
  local envf
  envf="$(t2_config_dir)/local.env"
  [[ -f $envf ]] || t2_die "No local.env yet. Run setup first."
  t2_load_conf_file "$envf" local
}
