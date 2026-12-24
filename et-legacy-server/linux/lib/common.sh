#!/usr/bin/env bash
# Shared helpers for the ET: Legacy home server.
# Safe to source. Does not download or start anything on its own.
# shellcheck disable=SC2034 # read by setup.sh after this file is sourced

# Official ET: Legacy 2.86.2 Linux x86_64 archive from https://www.etlegacy.com/download
# SHA-256 and MD5 are the checksums published on that page. Checked on 23 December 2026.
ET_LINUX_URL="https://www.etlegacy.com/download/file/785"
ET_LINUX_SIZE=92464590
ET_LINUX_SHA256=7f0d5aa3f630cbe6574592d1f41b2feb5542c5e7decada30f84251b3f8908018
ET_LINUX_NAME="etlegacy-v2.86.2-x86_64.tar.gz"

# Official Splash Damage freeware Linux zip, linked from
# https://www.splashdamage.com/games/wolfenstein-enemy-territory/
# Size and SHA-256 computed from that CDN file on 23 December 2026.
ET_ASSETS_URL="https://cdn.splashdamage.com/downloads/games/wet/et260b.x86_full.zip"
ET_ASSETS_SIZE=275647724
ET_ASSETS_SHA256=2a8fef8e8558efffcad658bb9a8b12df8740418b3514142350eba3b7641eb3e0
ET_ASSETS_NAME="et260b.x86_full.zip"

# Genuine pak files extracted from the Splash Damage installers.
ET_PAK0_SHA256=712966b20e06523fe81419516500e499c86b2b4fec823856ddbd333fcb3d26e5
ET_PAK1_SHA256=5610fd749024405b4425a7ce6397e58187b941d22092ef11d4844b427df53e5d
ET_PAK2_SHA256=a48ab749a1a12ab4d9137286b1f23d642c29da59845b2bafc8f64e052cf06f3e

declare -gA SERVER_CONF=()
declare -gA LOCAL_CONF=()

et_project_root() {
  if [[ -n ${ET_PROJECT_ROOT:-} ]]; then
    printf '%s\n' "$ET_PROJECT_ROOT"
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

et_config_dir() {
  if [[ -n ${ET_CONFIG_DIR:-} ]]; then
    printf '%s\n' "$ET_CONFIG_DIR"
    return 0
  fi
  printf '%s/config\n' "$(et_project_root)"
}

et_default_game_dir() {
  if [[ -n ${ET_GAME_DIR:-} ]]; then
    printf '%s\n' "$ET_GAME_DIR"
    return 0
  fi
  printf '%s\n' "${ET_LINUX_GAME_DIR:-/opt/etlegacy/game}"
}

et_log() {
  printf '%s\n' "$*" >&2
}

et_die() {
  et_log "error: $*"
  exit 1
}

et_need_cmd() {
  local cmd=$1
  command -v "$cmd" >/dev/null 2>&1 || et_die "Required program '$cmd' is not installed."
}

et_sha256() {
  sha256sum "$1" | awk '{print $1}'
}

et_file_size() {
  stat -c '%s' "$1"
}

et_download() {
  local url=$1 dest=$2
  local tmp="${dest}.partial"
  mkdir -p -- "$(dirname -- "$dest")"
  et_log "Downloading $url"
  curl -fL --retry 4 --retry-delay 2 -A "et-legacy-server" -o "$tmp" "$url" || {
    rm -f -- "$tmp"
    return 1
  }
  mv -f -- "$tmp" "$dest"
}

et_verify_file() {
  local path=$1 expect_size=$2 expect_sha=$3
  local actual_size actual_sha
  [[ -f $path ]] || return 1
  actual_size=$(et_file_size "$path")
  if [[ $actual_size != "$expect_size" ]]; then
    et_log "Size mismatch for $(basename -- "$path"): got $actual_size, expected $expect_size."
    return 1
  fi
  actual_sha=$(et_sha256 "$path")
  if [[ ${actual_sha,,} != "${expect_sha,,}" ]]; then
    et_log "SHA-256 mismatch for $(basename -- "$path")."
    return 1
  fi
  return 0
}

et_download_verified() {
  local dest=$1 expect_size=$2 expect_sha=$3 url=$4
  if et_verify_file "$dest" "$expect_size" "$expect_sha"; then
    et_log "Using cached $(basename -- "$dest")"
    return 0
  fi
  rm -f -- "$dest"
  if et_download "$url" "$dest" && et_verify_file "$dest" "$expect_size" "$expect_sha"; then
    return 0
  fi
  et_log "That copy failed the checksum. Not using it."
  rm -f -- "$dest"
  return 1
}

et_load_conf_file() {
  local file=$1
  local which=$2
  local line key val
  [[ -f $file ]] || et_die "Missing $file"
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

et_cfg() {
  local key=$1
  local def=${2-}
  if [[ -v SERVER_CONF[$key] ]]; then
    printf '%s' "${SERVER_CONF[$key]}"
  else
    printf '%s' "$def"
  fi
}

et_local() {
  local key=$1
  local def=${2-}
  if [[ -v LOCAL_CONF[$key] ]]; then
    printf '%s' "${LOCAL_CONF[$key]}"
  else
    printf '%s' "$def"
  fi
}

et_is_true() {
  local v=${1,,}
  [[ $v == "1" || $v == "true" || $v == "yes" || $v == "on" ]]
}

et_new_password() {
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

et_write_local_env() {
  local file=$1
  mkdir -p -- "$(dirname -- "$file")"
  umask 077
  cat >"$file" <<EOF
# Generated by et-legacy-server setup. Do not commit this file.
ET_INSTALL=${LOCAL_CONF[ET_INSTALL]-}
ADMIN_PASSWORD=${LOCAL_CONF[ADMIN_PASSWORD]-}
GAME_PASSWORD=${LOCAL_CONF[GAME_PASSWORD]-}
PASSWORDS_SHOWN=${LOCAL_CONF[PASSWORDS_SHOWN]-0}
EOF
  chmod 600 "$file" || true
}

et_ensure_passwords() {
  local file=$1
  if [[ -f $file ]]; then
    et_load_conf_file "$file" local
  fi
  local changed=0
  if [[ -z ${LOCAL_CONF[ADMIN_PASSWORD]-} || ${LOCAL_CONF[ADMIN_PASSWORD]} == "generate-me" ]]; then
    LOCAL_CONF[ADMIN_PASSWORD]=$(et_new_password)
    changed=1
  fi
  if [[ -z ${LOCAL_CONF[GAME_PASSWORD]-} || ${LOCAL_CONF[GAME_PASSWORD]} == "generate-me" ]]; then
    LOCAL_CONF[GAME_PASSWORD]=$(et_new_password)
    changed=1
  fi
  if [[ -z ${LOCAL_CONF[PASSWORDS_SHOWN]-} ]]; then
    LOCAL_CONF[PASSWORDS_SHOWN]=0
    changed=1
  fi
  if ((changed)); then
    et_write_local_env "$file"
  fi
}

et_print_passwords() {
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

et_reject_text() {
  local label=$1 value=$2
  [[ -n $value ]] || et_die "$label is empty."
  case $value in
    *\"* | *\\* | *'$'* | *';'* | *'__'* | *$'\n'* | *$'\r'*)
      et_die "$label cannot contain quotes, a backslash, a dollar sign, or a semicolon."
      ;;
  esac
}

et_reset_start_map() {
  ET_CHOSEN_START_MAP=""
}

et_requested_start_map() {
  local value
  if [[ -n ${ET_CLI_MAP:-} ]]; then
    value=$ET_CLI_MAP
  else
    value=$(et_cfg start_map random)
  fi
  value=${value#"${value%%[![:space:]]*}"}
  value=${value%"${value##*[![:space:]]}"}
  if [[ -z $value || ${value,,} == "random" ]]; then
    printf '%s' random
  else
    printf '%s' "$value"
  fi
}

et_collect_maps() {
  local maps=$1
  local -n et_map_dest=$2
  local IFS=','
  local item
  et_map_dest=()
  for item in $maps; do
    item=${item#"${item%%[![:space:]]*}"}
    item=${item%"${item##*[![:space:]]}"}
    [[ -n $item ]] || continue
    [[ $item =~ ^[A-Za-z0-9_-]+$ ]] || et_die "Map '$item' must be letters, numbers, underscores, or hyphens."
    et_map_dest+=("$item")
  done
  ((${#et_map_dest[@]} > 0)) || et_die "maps is empty."
}

et_start_map() {
  local maps=$1
  local requested
  local -a list=()
  if [[ -n ${ET_CHOSEN_START_MAP:-} ]]; then
    printf '%s' "$ET_CHOSEN_START_MAP"
    return 0
  fi
  requested=$(et_requested_start_map)
  et_collect_maps "$maps" list
  if [[ $requested == "random" ]]; then
    ET_CHOSEN_START_MAP=${list[$((RANDOM % ${#list[@]}))]}
  else
    [[ $requested =~ ^[A-Za-z0-9_-]+$ ]] || et_die "start_map '$requested' must be random or a map name."
    ET_CHOSEN_START_MAP=$requested
  fi
  printf '%s' "$ET_CHOSEN_START_MAP"
}

et_map_cycle() {
  local maps=$1
  local -a list=() rotated=()
  local map n next start found=0
  et_collect_maps "$maps" list
  start=$(et_start_map "$maps")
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
  for n in "${!rotated[@]}"; do
    next=$((n + 2))
    if ((next > ${#rotated[@]})); then
      next=1
    fi
    printf 'set d%s "set g_gametype 2 ; map %s ; set nextmap vstr d%s"\n' "$((n + 1))" "${rotated[$n]}" "$next"
  done
  printf 'vstr d1\n'
}

et_validate() {
  local port clients bots skill move name host advertise
  et_reset_start_map
  port=$(et_cfg port 27960)
  clients=$(et_cfg max_clients 20)
  bots=$(et_cfg bot_count 18)
  skill=$(et_cfg bot_skill 4)
  move=$(et_cfg bot_moveskill 3)
  name=$(et_cfg server_name "Home ET")
  host=$(et_cfg join_host "127.0.0.1")
  advertise=$(et_cfg advertise false)
  [[ $port =~ ^[0-9]+$ && $port -ge 1 && $port -le 65535 ]] || et_die "port must be a number from 1 to 65535."
  [[ $clients =~ ^[0-9]+$ && $clients -ge 2 && $clients -le 64 ]] || et_die "max_clients must be from 2 to 64."
  [[ $bots =~ ^[0-9]+$ && $bots -le 63 ]] || et_die "bot_count must be a whole number from 0 to 63."
  ((bots < clients)) || et_die "bot_count must be lower than max_clients so a person can join."
  if ((bots > 0)); then
    [[ $skill =~ ^[0-9]+$ && $skill -le 6 ]] || et_die "bot_skill must be a whole number from 0 to 6."
    [[ $move =~ ^[0-9]+$ && $move -le 4 ]] || et_die "bot_moveskill must be a whole number from 0 to 4."
  fi
  case ${advertise,,} in
    1 | 0 | true | false | yes | no | on | off) ;;
    *) et_die "advertise must be true or false." ;;
  esac
  et_reject_text "server_name" "$name"
  ((${#name} <= 26)) || et_die "server_name is too long. ET: Legacy allows 26 characters."
  [[ $host =~ ^[A-Za-z0-9.-]+$ ]] || et_die "join_host must be a hostname or an IPv4 address."
  et_map_cycle "$(et_cfg maps "")" >/dev/null
}

et_template() {
  local name=$1 config_dir root
  config_dir=$(et_config_dir)
  if [[ -f $config_dir/$name ]]; then
    printf '%s\n' "$config_dir/$name"
    return 0
  fi
  root=$(et_project_root)
  printf '%s\n' "$root/config/$name"
}

et_fill_template() {
  local template=$1
  local text bots enable maxbots dedicated advert master
  et_start_map "$(et_cfg maps "")" >/dev/null
  text=$(<"$template")
  bots=$(et_cfg bot_count 18)
  if ((bots > 0)); then
    enable=1
    maxbots=$bots
  else
    enable=0
    maxbots=-1
  fi
  local talk=false
  if et_is_true "$(et_cfg bot_chatter true)"; then
    talk=true
  fi
  if et_is_true "$(et_cfg advertise false)"; then
    dedicated=2
    advert=1
    master="etmaster.idsoftware.com"
  else
    dedicated=1
    advert=0
    master=""
  fi
  text=${text//__PORT__/$(et_cfg port 27960)}
  text=${text//__MAX_CLIENTS__/$(et_cfg max_clients 20)}
  text=${text//__SERVER_NAME__/$(et_cfg server_name "Home ET")}
  text=${text//__GAME_PASS__/$(et_local GAME_PASSWORD)}
  text=${text//__ADMIN_PASS__/$(et_local ADMIN_PASSWORD)}
  text=${text//__DEDICATED__/$dedicated}
  text=${text//__SV_ADVERT__/$advert}
  text=${text//__MASTER1__/$master}
  text=${text//__OMNIBOT_ENABLE__/$enable}
  text=${text//__BOT_COUNT__/$maxbots}
  text=${text//__BOT_SKILL__/$(et_cfg bot_skill 4)}
  text=${text//__BOT_MOVESKILL__/$(et_cfg bot_moveskill 3)}
  text=${text//__MAP_CYCLE__/$(et_map_cycle "$(et_cfg maps "")")}
  text=${text//__MAP_TALK__/$talk}
  if [[ $text == *"__"* ]]; then
    et_die "A generated file still has an unfilled placeholder."
  fi
  printf '%s\n' "$text"
}

et_render_files() {
  local gamedir=$1
  local init_template omni_template
  et_validate
  et_reject_text "admin password" "$(et_local ADMIN_PASSWORD)"
  et_reject_text "game password" "$(et_local GAME_PASSWORD)"
  init_template=$(et_template home-server.cfg.template)
  omni_template=$(et_template omni-bot.cfg.template)
  names_template=$(et_template et_botnames_ext.gm.template)
  user_template=$(et_template et_autoexec_user.gm.template)
  [[ -f $init_template && -f $omni_template && -f $names_template && -f $user_template ]] || et_die "Config templates are missing."
  mkdir -p -- "$gamedir/etmain" "$gamedir/legacy/omni-bot/et/user" "$gamedir/legacy/omni-bot/et/scripts"
  umask 077
  et_fill_template "$init_template" >"$gamedir/etmain/home-server.cfg"
  et_fill_template "$omni_template" >"$gamedir/legacy/omni-bot/et/user/omni-bot.cfg"
  et_fill_template "$names_template" >"$gamedir/legacy/omni-bot/et/scripts/et_botnames_ext.gm"
  et_fill_template "$user_template" >"$gamedir/legacy/omni-bot/et/scripts/et_autoexec_user.gm"
  chmod 600 "$gamedir/etmain/home-server.cfg" "$gamedir/legacy/omni-bot/et/user/omni-bot.cfg" \
    "$gamedir/legacy/omni-bot/et/scripts/et_botnames_ext.gm" \
    "$gamedir/legacy/omni-bot/et/scripts/et_autoexec_user.gm" || true
}

et_server_bin() {
  local root=$1
  if [[ -x $root/etlded.x86_64 ]]; then
    printf '%s\n' "$root/etlded.x86_64"
  else
    return 1
  fi
}

et_client_bin() {
  local root=$1
  if [[ -x $root/etl.x86_64 ]]; then
    printf '%s\n' "$root/etl.x86_64"
  else
    return 1
  fi
}

et_has_paks() {
  local root=$1
  [[ -f $root/etmain/pak0.pk3 && -f $root/etmain/pak1.pk3 && -f $root/etmain/pak2.pk3 ]] || return 1
  [[ $(et_sha256 "$root/etmain/pak0.pk3") == "$ET_PAK0_SHA256" ]] || return 1
  [[ $(et_sha256 "$root/etmain/pak1.pk3") == "$ET_PAK1_SHA256" ]] || return 1
  [[ $(et_sha256 "$root/etmain/pak2.pk3") == "$ET_PAK2_SHA256" ]] || return 1
}

et_has_engine() {
  local root=$1
  [[ -n $root && -x $root/etlded.x86_64 && -x $root/etl.x86_64 ]] || return 1
  [[ -f $root/legacy/omni-bot/omnibot_et.x86_64.so ]] || return 1
}

et_is_install() {
  local root=$1
  et_has_engine "$root" || return 1
  et_has_paks "$root"
}

et_pid_file() {
  printf '%s/etlegacy-server.pid' "$1"
}

et_home_path() {
  local root=$1 name=$2
  mkdir -p -- "$root/$name"
  printf '%s\n' "$root/$name"
}

et_read_server_config() {
  et_load_conf_file "$(et_config_dir)/server.conf" server
  local envf
  envf="$(et_config_dir)/local.env"
  [[ -f $envf ]] || et_die "No local.env yet. Run setup first."
  et_load_conf_file "$envf" local
}
