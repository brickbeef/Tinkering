#!/usr/bin/env bash
# Shared helpers for the Unvanquished home server.
# Safe to source. Does not download or start anything on its own.
# shellcheck disable=SC2034 # read by setup.sh after this file is sourced

# Official Unvanquished 0.56.2 universal zip from
# https://unvanquished.net/download/ and https://wiki.unvanquished.net/wiki/Universal_zip
# Size and SHA-256 match the GitHub release asset digest. SHA-512 is the
# checksum published in unvanquished_0.56.2.sha512sum. Checked on 23 December 2026.
UNV_ZIP_URL="https://dl.unvanquished.net/release/unvanquished_0.56.2.zip"
UNV_ZIP_SIZE=626828717
UNV_ZIP_SHA256=81a82712e774a9c11bbe4ad9e34fc6eca0ec92e69a72cb2a9f320fadf5db66ff
UNV_ZIP_SHA512=4d453e2991f433fe49aa0f767c842298dc71691640beb4d905ef9984fb9cdc08078dd037bdb35662800c9546dcf1234453a850f1164ca42e2521474c1fa70830
UNV_ZIP_NAME="unvanquished_0.56.2.zip"
UNV_RELEASE_DIR="unvanquished_0.56.2"
UNV_LINUX_ENGINE="linux-amd64.zip"
UNV_GAME_DPK="unvanquished_0.56.2.dpk"
UNV_GAME_DPK_SHA256=ffe4c28547c703dd2b457886269e5d98dadc7067befb4b582fd035d4f133b06c

declare -gA SERVER_CONF=()
declare -gA LOCAL_CONF=()

unv_project_root() {
  if [[ -n ${UNV_PROJECT_ROOT:-} ]]; then
    printf '%s\n' "$UNV_PROJECT_ROOT"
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

unv_config_dir() {
  if [[ -n ${UNV_CONFIG_DIR:-} ]]; then
    printf '%s\n' "$UNV_CONFIG_DIR"
    return 0
  fi
  printf '%s/config\n' "$(unv_project_root)"
}

unv_default_game_dir() {
  if [[ -n ${UNV_GAME_DIR:-} ]]; then
    printf '%s\n' "$UNV_GAME_DIR"
    return 0
  fi
  printf '%s\n' "${UNV_LINUX_GAME_DIR:-/opt/unvanquished/game}"
}

unv_log() {
  printf '%s\n' "$*" >&2
}

unv_die() {
  unv_log "error: $*"
  exit 1
}

unv_need_cmd() {
  local cmd=$1
  command -v "$cmd" >/dev/null 2>&1 || unv_die "Required program '$cmd' is not installed."
}

unv_sha256() {
  sha256sum "$1" | awk '{print $1}'
}

unv_sha512() {
  sha512sum "$1" | awk '{print $1}'
}

unv_file_size() {
  stat -c '%s' "$1"
}

unv_download() {
  local url=$1 dest=$2
  local tmp="${dest}.partial"
  mkdir -p -- "$(dirname -- "$dest")"
  unv_log "Downloading $url"
  curl -fL --retry 4 --retry-delay 2 -A "unvanquished-server" -o "$tmp" "$url" || {
    rm -f -- "$tmp"
    return 1
  }
  mv -f -- "$tmp" "$dest"
}

unv_verify_file() {
  local path=$1 expect_size=$2 expect_sha256=$3 expect_sha512=$4
  local actual_size actual_sha256 actual_sha512
  [[ -f $path ]] || return 1
  actual_size=$(unv_file_size "$path")
  if [[ $actual_size != "$expect_size" ]]; then
    unv_log "Size mismatch for $(basename -- "$path"): got $actual_size, expected $expect_size."
    return 1
  fi
  actual_sha256=$(unv_sha256 "$path")
  if [[ ${actual_sha256,,} != "${expect_sha256,,}" ]]; then
    unv_log "SHA-256 mismatch for $(basename -- "$path")."
    return 1
  fi
  actual_sha512=$(unv_sha512 "$path")
  if [[ ${actual_sha512,,} != "${expect_sha512,,}" ]]; then
    unv_log "SHA-512 mismatch for $(basename -- "$path")."
    return 1
  fi
  return 0
}

unv_download_verified() {
  local dest=$1 expect_size=$2 expect_sha256=$3 expect_sha512=$4 url=$5
  if unv_verify_file "$dest" "$expect_size" "$expect_sha256" "$expect_sha512"; then
    unv_log "Using cached $(basename -- "$dest")"
    return 0
  fi
  rm -f -- "$dest"
  if unv_download "$url" "$dest" && unv_verify_file "$dest" "$expect_size" "$expect_sha256" "$expect_sha512"; then
    return 0
  fi
  unv_log "That copy failed the checksum. Not using it."
  rm -f -- "$dest"
  return 1
}

unv_load_conf_file() {
  local file=$1
  local which=$2
  local line key val
  [[ -f $file ]] || unv_die "Missing $file"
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

unv_cfg() {
  local key=$1
  local def=${2-}
  if [[ -v SERVER_CONF[$key] ]]; then
    printf '%s' "${SERVER_CONF[$key]}"
  else
    printf '%s' "$def"
  fi
}

unv_local() {
  local key=$1
  local def=${2-}
  if [[ -v LOCAL_CONF[$key] ]]; then
    printf '%s' "${LOCAL_CONF[$key]}"
  else
    printf '%s' "$def"
  fi
}

unv_is_true() {
  local v=${1,,}
  [[ $v == "1" || $v == "true" || $v == "yes" || $v == "on" ]]
}

unv_new_password() {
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

unv_write_local_env() {
  local file=$1
  mkdir -p -- "$(dirname -- "$file")"
  umask 077
  cat >"$file" <<EOF
# Generated by unvanquished-server setup. Do not commit this file.
UNV_INSTALL=${LOCAL_CONF[UNV_INSTALL]-}
ADMIN_PASSWORD=${LOCAL_CONF[ADMIN_PASSWORD]-}
GAME_PASSWORD=${LOCAL_CONF[GAME_PASSWORD]-}
PASSWORDS_SHOWN=${LOCAL_CONF[PASSWORDS_SHOWN]-0}
EOF
  chmod 600 "$file" || true
}

unv_ensure_passwords() {
  local file=$1
  if [[ -f $file ]]; then
    unv_load_conf_file "$file" local
  fi
  local changed=0
  if [[ -z ${LOCAL_CONF[ADMIN_PASSWORD]-} || ${LOCAL_CONF[ADMIN_PASSWORD]} == "generate-me" ]]; then
    LOCAL_CONF[ADMIN_PASSWORD]=$(unv_new_password)
    changed=1
  fi
  if [[ -z ${LOCAL_CONF[GAME_PASSWORD]-} || ${LOCAL_CONF[GAME_PASSWORD]} == "generate-me" ]]; then
    LOCAL_CONF[GAME_PASSWORD]=$(unv_new_password)
    changed=1
  fi
  if [[ -z ${LOCAL_CONF[PASSWORDS_SHOWN]-} ]]; then
    LOCAL_CONF[PASSWORDS_SHOWN]=0
    changed=1
  fi
  if ((changed)); then
    unv_write_local_env "$file"
  fi
}

unv_print_passwords() {
  local where=$1
  cat <<EOF

============================================================
Save these passwords. They will not be shown again.
Admin password (rcon in the game console): ${LOCAL_CONF[ADMIN_PASSWORD]}
Game password (needed to join): ${LOCAL_CONF[GAME_PASSWORD]}
Saved in: $where
============================================================

EOF
}

unv_reject_text() {
  local label=$1 value=$2
  [[ -n $value ]] || unv_die "$label is empty."
  case $value in
    *\"* | *\\* | *'$'* | *';'* | *'__'* | *$'\n'* | *$'\r'*)
      unv_die "$label cannot contain quotes, a backslash, a dollar sign, or a semicolon."
      ;;
  esac
}

unv_map_list() {
  local maps=$1
  local IFS=','
  local item
  local -a list=()
  for item in $maps; do
    item=${item#"${item%%[![:space:]]*}"}
    item=${item%"${item##*[![:space:]]}"}
    [[ -n $item ]] || continue
    [[ $item =~ ^[A-Za-z0-9_-]+$ ]] || unv_die "Map '$item' must be letters, numbers, underscores, or hyphens."
    list+=("$item")
  done
  ((${#list[@]} > 0)) || unv_die "maps is empty."
  printf '%s\n' "${list[@]}"
}

unv_community_catalog() {
  local path
  path="$(unv_config_dir)/community-maps.tsv"
  if [[ ! -f $path ]]; then
    path="$(unv_project_root)/config/community-maps.tsv"
  fi
  [[ -f $path ]] || unv_die "Missing community-maps.tsv"
  printf '%s\n' "$path"
}

unv_community_maps_enabled() {
  unv_is_true "$(unv_cfg community_maps true)"
}

unv_squad_mode() {
  local mode
  mode=$(unv_cfg bot_squad_mode mixed)
  mode=${mode,,}
  [[ $mode == "mixed" || $mode == "uniform" ]] || unv_die "bot_squad_mode must be mixed or uniform."
  printf '%s\n' "$mode"
}

unv_gameplay_mode() {
  local mode
  mode=$(unv_cfg gameplay_mode vampire)
  mode=${mode,,}
  [[ $mode == "vampire" || $mode == "mining" ]] || unv_die "gameplay_mode must be vampire or mining."
  printf '%s\n' "$mode"
}

unv_gameplay_cvars() {
  local mode=$1
  if [[ $mode == "mining" ]]; then
    printf '%s\n' 'set g_BPVampire off' 'set g_maxMiners -1' 'set g_BPBudgetPerMiner 50' 'set g_BPInitialBudget 80'
  else
    printf '%s\n' 'set g_BPVampire on' 'set g_maxMiners 1' 'set g_BPBudgetPerMiner 0' 'set g_BPInitialBudget 120'
  fi
}

unv_human_bot_names() {
  printf '%s\n' Brick Beef PubCrawl LanLord Fragbait Campfire OldSchool NightShift BarFly QuarterUp MousePad PingLord StackHouse AfterHours
}

unv_alien_bot_names() {
  printf '%s\n' Skulk Fade Onos HiveMind WallWalk Gorge Lerk Shade Rupture AcidBath EggTimer Carapace Pounce Umbra
}

unv_bot_counts() {
  # Prints "humans aliens". bot_count=0 still turns every bot off.
  # Otherwise human_bot_count and alien_bot_count set each team, and bot_count is the fallback.
  local legacy humans aliens
  legacy=$(unv_cfg bot_count 8)
  [[ $legacy =~ ^[0-9]+$ ]] || legacy=8
  if ((legacy <= 0)); then
    printf '0 0\n'
    return 0
  fi
  humans=$(unv_cfg human_bot_count "$legacy")
  aliens=$(unv_cfg alien_bot_count "$legacy")
  [[ $humans =~ ^[0-9]+$ ]] || humans=$legacy
  [[ $aliens =~ ^[0-9]+$ ]] || aliens=$legacy
  printf '%s %s\n' "$humans" "$aliens"
}

unv_squad_roles() {
  local count=$1 defenders=${2:-1} n=0 d=0
  if ((count <= 0)); then
    return 0
  fi
  if ((count == 1)); then
    printf '%s\n' default
    return 0
  fi
  printf '%s\n' home_build
  n=1
  if ((count >= 3)); then
    ((defenders >= 1)) || defenders=1
    while ((d < defenders && n < count - 1)); do
      printf '%s\n' home_defend
      n=$((n + 1))
      d=$((d + 1))
    done
  fi
  while ((n < count)); do
    printf '%s\n' home_attack
    n=$((n + 1))
  done
}

unv_pkg_has_prefix() {
  local pkg=$1 prefix=$2
  local hit
  [[ -d $pkg ]] || return 1
  hit=$(find "$pkg" -maxdepth 1 -type f -name "${prefix}_*.dpk" -print -quit 2>/dev/null || true)
  [[ -n $hit ]] && return 0
  [[ -f $pkg/${prefix}.dpk ]]
}

unv_community_deps_present() {
  local pkg=$1 deps=$2
  local dep
  [[ -n $deps ]] || return 0
  for dep in $deps; do
    unv_pkg_has_prefix "$pkg" "$dep" || return 1
  done
  return 0
}

unv_present_community_maps() {
  local gamedir=$1
  local kind name file url size sha deps
  unv_community_maps_enabled || return 0
  while IFS=$'\t' read -r kind name file url size sha deps; do
    [[ $kind == "map" ]] || continue
    [[ -f $gamedir/pkg/$file ]] || continue
    unv_community_deps_present "$gamedir/pkg" "$deps" || continue
    printf '%s\n' "$name"
  done < <(grep -v -E '^[[:space:]]*(#|$)' "$(unv_community_catalog)")
}

unv_rotation_maps() {
  local maps=$1 gamedir=$2
  local map
  local -A seen=()
  while IFS= read -r map; do
    [[ -n $map ]] || continue
    [[ -n ${seen[$map]:-} ]] && continue
    seen[$map]=1
    printf '%s\n' "$map"
  done < <(unv_map_list "$maps")
  if [[ -n $gamedir ]]; then
    while IFS= read -r map; do
      [[ -n $map ]] || continue
      [[ -n ${seen[$map]:-} ]] && continue
      seen[$map]=1
      printf '%s\n' "$map"
    done < <(unv_present_community_maps "$gamedir")
  fi
}

unv_map_rotation() {
  local maps=$1 bots=$2 skill=$3 gamedir=${4-} humans_n=${5-$2} aliens_n=${6-$2}
  local map maps_text start
  start=$(unv_start_map "$maps" "$gamedir")
  maps_text=$(unv_rotated_rotation_maps "$maps" "$gamedir" "$start")
  while IFS= read -r map; do
    [[ -n $map ]] || continue
    if ((humans_n > 0 || aliens_n > 0)); then
      printf '  %s {\n' "$map"
      ((humans_n > 0)) && printf '    bot fill %s humans %s\n' "$humans_n" "$skill"
      ((aliens_n > 0)) && printf '    bot fill %s aliens %s\n' "$aliens_n" "$skill"
      printf '  }\n'
    else
      printf '  %s\n' "$map"
    fi
  done <<<"$maps_text"
}

unv_squad_config() {
  local humans_n=$1 aliens_n=$2
  local -a hroles aroles humans aliens
  local i
  printf '%s\n' '// Generated by unvanquished-server. Assigns mixed filler-bot roles after bot fill.'
  printf '%s\n' '// bot fill still owns team size, so a joining person still replaces a filler bot.'
  if ((humans_n <= 0 && aliens_n <= 0)) || [[ $(unv_squad_mode) != "mixed" ]]; then
    printf '%s\n' '// bot_squad_mode=uniform leaves every bot on default.bt.'
    return 0
  fi
  mapfile -t hroles < <(unv_squad_roles "$humans_n" 1)
  mapfile -t aroles < <(unv_squad_roles "$aliens_n" 2)
  mapfile -t humans < <(unv_human_bot_names)
  mapfile -t aliens < <(unv_alien_bot_names)
  for ((i = 0; i < humans_n; i++)); do
    printf 'bot behavior %s %s\n' "${humans[$i]}" "${hroles[$i]}"
  done
  for ((i = 0; i < aliens_n; i++)); do
    printf 'bot behavior %s %s\n' "${aliens[$i]}" "${aroles[$i]}"
  done
}

unv_map_default_config() {
  local humans_n=$1 aliens_n=$2
  local skill fill
  local template text squad human_line alien_line
  local -a humans aliens
  template=$(unv_template map-default.cfg)
  text=$(<"$template")
  mapfile -t humans < <(unv_human_bot_names)
  mapfile -t aliens < <(unv_alien_bot_names)
  if [[ $(unv_squad_mode) == "mixed" ]] && ((humans_n > 0)); then
    humans=("${humans[@]:0:humans_n}")
  fi
  if [[ $(unv_squad_mode) == "mixed" ]] && ((aliens_n > 0)); then
    aliens=("${aliens[@]:0:aliens_n}")
  fi
  human_line='bot names humans'
  alien_line='bot names aliens'
  local name
  for name in "${humans[@]}"; do
    human_line+=" \"$name\""
  done
  for name in "${aliens[@]}"; do
    alien_line+=" \"$name\""
  done
  if [[ $(unv_squad_mode) == "mixed" ]] && ((humans_n > 0 || aliens_n > 0)); then
    squad=$'// Mixed roles after filler bots spawn. delay is the 0.56.2 timer command.\ndelay squad1 6s exec squad.cfg\ndelay squad2 20s exec squad.cfg'
  else
    squad='// uniform squads keep default.bt'
  fi
  skill=$(unv_cfg bot_skill 6)
  fill=''
  # g_bot_defaultFill is 0 so the teams can be asymmetric. Fill them here on every map.
  if ((humans_n > 0)); then
    fill+="delay fillhumans 2s bot fill ${humans_n} humans ${skill}"$'\n'
  fi
  if ((aliens_n > 0)); then
    fill+="delay fillaliens 3s bot fill ${aliens_n} aliens ${skill}"$'\n'
  fi
  text=${text//__SQUAD_COMMANDS__/$fill$squad}
  text=$(printf '%s\n' "$text" | awk -v h="$human_line" -v a="$alien_line" '
    $0 ~ /^bot names humans / { print h; next }
    $0 ~ /^bot names aliens / { print a; next }
    { print }
  ')
  if [[ $text == *"__"* ]]; then
    unv_die "A generated file still has an unfilled placeholder."
  fi
  printf '%s\n' "$text"
}

unv_reset_start_map() {
  UNV_CHOSEN_START_MAP=""
}

unv_requested_start_map() {
  local value
  if [[ -n ${UNV_CLI_MAP:-} ]]; then
    value=$UNV_CLI_MAP
  else
    value=$(unv_cfg start_map random)
  fi
  value=${value#"${value%%[![:space:]]*}"}
  value=${value%"${value##*[![:space:]]}"}
  if [[ -z $value || ${value,,} == "random" ]]; then
    printf '%s' random
  else
    printf '%s' "$value"
  fi
}

unv_rotation_pool() {
  local maps=$1 gamedir=${2-}
  unv_rotation_maps "$maps" "$gamedir"
}

unv_start_map() {
  local maps=$1 gamedir=${2-}
  local requested map
  local -a list=()
  if [[ -n ${UNV_CHOSEN_START_MAP:-} ]]; then
    printf '%s\n' "$UNV_CHOSEN_START_MAP"
    return 0
  fi
  requested=$(unv_requested_start_map)
  while IFS= read -r map; do
    [[ -n $map ]] || continue
    list+=("$map")
  done < <(unv_rotation_pool "$maps" "$gamedir")
  ((${#list[@]} > 0)) || unv_die "maps is empty."
  if [[ $requested == "random" ]]; then
    UNV_CHOSEN_START_MAP=${list[$((RANDOM % ${#list[@]}))]}
  else
    [[ $requested =~ ^[A-Za-z0-9_-]+$ ]] || unv_die "start_map '$requested' must be random or a map name."
    UNV_CHOSEN_START_MAP=$requested
  fi
  printf '%s\n' "$UNV_CHOSEN_START_MAP"
}

unv_rotated_rotation_maps() {
  local maps=$1 gamedir=$2 start=$3
  local map found=0
  local -a list=() rotated=()
  while IFS= read -r map; do
    [[ -n $map ]] || continue
    list+=("$map")
  done < <(unv_rotation_maps "$maps" "$gamedir")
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

unv_validate() {
  local port clients bots skill name host advertise lan_only community humans aliens counts
  port=$(unv_cfg port 27960)
  clients=$(unv_cfg max_clients 18)
  bots=$(unv_cfg bot_count 8)
  counts=$(unv_bot_counts)
  humans=${counts%% *}
  aliens=${counts##* }
  skill=$(unv_cfg bot_skill 6)
  name=$(unv_cfg server_name "Home Unvanquished")
  host=$(unv_cfg join_host "127.0.0.1")
  advertise=$(unv_cfg advertise false)
  lan_only=$(unv_cfg lan_only true)
  community=$(unv_cfg community_maps true)
  [[ $port =~ ^[0-9]+$ && $port -ge 1 && $port -le 65535 ]] || unv_die "port must be a number from 1 to 65535."
  [[ $clients =~ ^[0-9]+$ && $clients -ge 2 && $clients -le 64 ]] || unv_die "max_clients must be from 2 to 64."
  [[ $bots =~ ^[0-9]+$ && $bots -le 31 ]] || unv_die "bot_count must be a whole number from 0 to 31."
  [[ $(unv_cfg human_bot_count 0) =~ ^[0-9]+$ ]] || unv_die "human_bot_count must be a whole number from 0 to 31."
  [[ $(unv_cfg alien_bot_count 0) =~ ^[0-9]+$ ]] || unv_die "alien_bot_count must be a whole number from 0 to 31."
  ((humans <= 31 && aliens <= 31)) || unv_die "human_bot_count and alien_bot_count must be 31 or lower."
  ((humans + aliens < clients)) || unv_die "human_bot_count plus alien_bot_count must be lower than max_clients so a person can join."
  if ((humans + aliens > 0)); then
    [[ $skill =~ ^[0-9]+$ && $skill -ge 1 && $skill -le 9 ]] || unv_die "bot_skill must be a whole number from 1 to 9."
  fi
  case ${advertise,,} in
    1 | 0 | true | false | yes | no | on | off) ;;
    *) unv_die "advertise must be true or false." ;;
  esac
  case ${lan_only,,} in
    1 | 0 | true | false | yes | no | on | off) ;;
    *) unv_die "lan_only must be true or false." ;;
  esac
  case ${community,,} in
    1 | 0 | true | false | yes | no | on | off) ;;
    *) unv_die "community_maps must be true or false." ;;
  esac
  unv_squad_mode >/dev/null
  unv_gameplay_mode >/dev/null
  if [[ $(unv_squad_mode) == "mixed" ]] && ((humans > 14 || aliens > 14)); then
    unv_die "bot_squad_mode=mixed needs 14 or fewer bots on each team so every bot has a reserved name."
  fi
  unv_reject_text "server_name" "$name"
  ((${#name} <= 60)) || unv_die "server_name is too long."
  [[ $host =~ ^[A-Za-z0-9.-]+$ ]] || unv_die "join_host must be a hostname or an IPv4 address."
  unv_map_list "$(unv_cfg maps "")" >/dev/null
}

unv_template() {
  local name=$1 config_dir root
  config_dir=$(unv_config_dir)
  if [[ -f $config_dir/$name ]]; then
    printf '%s\n' "$config_dir/$name"
    return 0
  fi
  root=$(unv_project_root)
  printf '%s\n' "$root/config/$name"
}

unv_fill_template() {
  local template=$1
  local gamedir=${2-}
  local text bots skill private scope gameplay cvars counts humans aliens
  unv_start_map "$(unv_cfg maps "")" "$gamedir" >/dev/null
  text=$(<"$template")
  bots=$(unv_cfg bot_count 8)
  counts=$(unv_bot_counts)
  humans=${counts%% *}
  aliens=${counts##* }
  skill=$(unv_cfg bot_skill 6)
  gameplay=$(unv_gameplay_mode)
  cvars=$(unv_gameplay_cvars "$gameplay")
  if unv_is_true "$(unv_cfg advertise false)"; then
    private=0
    scope=2
  else
    private=1
    if unv_is_true "$(unv_cfg lan_only true)"; then
      scope=1
    else
      scope=2
    fi
  fi
  text=${text//__PORT__/$(unv_cfg port 27960)}
  text=${text//__MAX_CLIENTS__/$(unv_cfg max_clients 18)}
  text=${text//__SERVER_NAME__/$(unv_cfg server_name "Home Unvanquished")}
  text=${text//__GAME_PASS__/$(unv_local GAME_PASSWORD)}
  text=${text//__ADMIN_PASS__/$(unv_local ADMIN_PASSWORD)}
  text=${text//__SERVER_PRIVATE__/$private}
  text=${text//__NETWORK_SCOPE__/$scope}
  text=${text//__BOT_COUNT__/$bots}
  text=${text//__BOT_SKILL__/$skill}
  text=${text//__START_MAP__/$(unv_start_map "$(unv_cfg maps "")" "$gamedir")}
  text=${text//__MAP_ROTATION__/$(unv_map_rotation "$(unv_cfg maps "")" "$bots" "$skill" "$gamedir" "$humans" "$aliens")}
  text=${text//__GAMEPLAY_MODE__/$gameplay}
  text=${text//__GAMEPLAY_CVARS__/$cvars}
  if [[ $text == *"__"* ]]; then
    unv_die "A generated file still has an unfilled placeholder."
  fi
  printf '%s\n' "$text"
}

unv_home_path() {
  local root=$1 name=$2
  mkdir -p -- "$root/$name"
  printf '%s\n' "$root/$name"
}

unv_render_files() {
  local gamedir=$1
  local init_template rotation_template map_template bt_template home tree
  unv_reset_start_map
  unv_validate
  unv_reject_text "admin password" "$(unv_local ADMIN_PASSWORD)"
  unv_reject_text "game password" "$(unv_local GAME_PASSWORD)"
  init_template=$(unv_template server.cfg.template)
  rotation_template=$(unv_template maprotation.cfg.template)
  map_template=$(unv_template map-default.cfg)
  bt_template=$(unv_template default.bt)
  [[ -f $init_template && -f $rotation_template && -f $map_template && -f $bt_template ]] || unv_die "Config templates are missing."
  home=$(unv_home_path "$gamedir" home-server)
  mkdir -p -- "$home/config/map" "$home/game/bots"
  umask 077
  unv_fill_template "$init_template" "$gamedir" >"$home/config/server.cfg"
  unv_fill_template "$rotation_template" "$gamedir" >"$home/game/maprotation.cfg"
  counts=$(unv_bot_counts)
  unv_squad_config "${counts%% *}" "${counts##* }" >"$home/config/squad.cfg"
  unv_map_default_config "${counts%% *}" "${counts##* }" >"$home/config/map/default.cfg"
  cp -f -- "$bt_template" "$home/game/bots/default.bt"
  for tree in chatter.bt home_attack.bt home_defend.bt home_build.bt home_follow.bt; do
    cp -f -- "$(unv_template "$tree")" "$home/game/bots/$tree"
  done
  unv_write_swarm_pak "$gamedir"
  chmod 600 "$home/config/server.cfg" "$home/game/maprotation.cfg" "$home/config/squad.cfg" || true
  chmod 644 "$home/config/map/default.cfg" "$home/game/bots/"*.bt || true
}

unv_write_client_files() {
  local gamedir=$1
  local home
  home=$(unv_home_path "$gamedir" home-client)
  mkdir -p -- "$home/config"
  local counts humans aliens text
  counts=$(unv_bot_counts)
  humans=${counts%% *}
  aliens=${counts##* }
  text=$(<"$(unv_template bot-orders.cfg)")
  text=${text//__HUMAN_BOT_COUNT__/$humans}
  text=${text//__ALIEN_BOT_COUNT__/$aliens}
  printf '%s\n' "$text" >"$home/config/bot-orders.cfg"
  chmod 644 "$home/config/bot-orders.cfg" || true
  unv_write_swarm_pak "$gamedir"
}

unv_write_swarm_pak() {
  local gamedir=$1
  local src
  src="$(unv_project_root)/config/alien-swarm"
  [[ -d $src ]] || unv_die "Missing $src"
  mkdir -p -- "$gamedir/pkg"
  local py=python3
  if ! "$py" -c 'import zipfile' >/dev/null 2>&1; then
    py=python
  fi
  "$py" - "$src" "$gamedir/pkg/alienswarm_1.0.dpk" <<'PY'
import os, sys, zipfile
src, dest = sys.argv[1], sys.argv[2]
tmp = dest + ".tmp"
with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as z:
    for base, dirs, files in os.walk(src):
        dirs.sort()
        for name in sorted(files):
            full = os.path.join(base, name)
            rel = os.path.relpath(full, src).replace(os.sep, "/")
            z.write(full, rel)
os.replace(tmp, dest)
PY
}

unv_community_file_ok() {
  local path=$1 size=$2 sha=$3
  [[ -f $path ]] || return 1
  [[ $(unv_file_size "$path") == "$size" ]] || return 1
  [[ $(unv_sha256 "$path") == "${sha,,}" ]] || return 1
}

unv_install_community_maps() {
  local gamedir=$1
  local kind name file url size sha deps dest
  if ! unv_community_maps_enabled; then
    unv_log "community_maps=false. Stock maps only."
    return 0
  fi
  mkdir -p -- "$gamedir/pkg"
  while IFS=$'\t' read -r kind name file url size sha deps; do
    [[ $kind == "map" || $kind == "dep" ]] || continue
    dest="$gamedir/pkg/$file"
    if unv_community_file_ok "$dest" "$size" "$sha"; then
      unv_log "Using cached $file"
      continue
    fi
    rm -f -- "$dest"
    if unv_download "$url" "$dest" && unv_community_file_ok "$dest" "$size" "$sha"; then
      unv_log "Installed $file"
      continue
    fi
    unv_log "Warning: could not install $file. Continuing without it."
    rm -f -- "$dest"
  done < <(grep -v -E '^[[:space:]]*(#|$)' "$(unv_community_catalog)")
}

unv_server_bin() {
  local root=$1
  if [[ -x $root/daemonded ]]; then
    printf '%s\n' "$root/daemonded"
  else
    return 1
  fi
}

unv_client_bin() {
  local root=$1
  if [[ -x $root/daemon ]]; then
    printf '%s\n' "$root/daemon"
  else
    return 1
  fi
}

unv_has_engine() {
  local root=$1
  [[ -n $root && -x $root/daemonded && -x $root/daemon && -x $root/nacl_loader ]] || return 1
}

unv_has_game_dpk() {
  local root=$1
  [[ -f $root/pkg/$UNV_GAME_DPK ]] || return 1
  [[ $(unv_sha256 "$root/pkg/$UNV_GAME_DPK") == "$UNV_GAME_DPK_SHA256" ]] || return 1
}

unv_is_install() {
  local root=$1
  unv_has_engine "$root" || return 1
  unv_has_game_dpk "$root"
}

unv_map_present() {
  local root=$1 map=$2
  local hit
  hit=$(find "$root/pkg" -maxdepth 1 -type f -name "map-${map}_*.dpk" -print -quit 2>/dev/null || true)
  [[ -n $hit ]]
}

unv_pid_file() {
  printf '%s/unvanquished-server.pid' "$1"
}

unv_read_server_config() {
  unv_load_conf_file "$(unv_config_dir)/server.conf" server
  local envf
  envf="$(unv_config_dir)/local.env"
  [[ -f $envf ]] || unv_die "No local.env yet. Run setup first."
  unv_load_conf_file "$envf" local
}
