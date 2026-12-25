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

u4_preset_name() {
  local raw
  if [[ -n ${U4_CLI_PRESET:-} ]]; then
    raw=$U4_CLI_PRESET
  else
    raw=$(u4_cfg preset "")
  fi
  raw=${raw,,}
  raw=${raw//_/-}
  case $raw in
    "" | none | default | off) printf '%s' "" ;;
    space-hulk-invasion) printf '%s' "space-hulk-invasion" ;;
    space-hulk-assault) printf '%s' "space-hulk-assault" ;;
    *) u4_die "preset must be empty, space-hulk-invasion, or space-hulk-assault." ;;
  esac
}

u4_preset_file() {
  local name=$1
  local config_dir root
  config_dir=$(u4_config_dir)
  if [[ -f $config_dir/presets/$name.conf ]]; then
    printf '%s\n' "$config_dir/presets/$name.conf"
    return 0
  fi
  root=$(u4_project_root)
  printf '%s\n' "$root/config/presets/$name.conf"
}

u4_apply_preset() {
  local name file key line
  local -A preset_conf=()
  name=$(u4_preset_name)
  [[ -n $name ]] || return 0
  file=$(u4_preset_file "$name")
  [[ -f $file ]] || u4_die "Preset file is missing: $file"
  while IFS= read -r line || [[ -n $line ]]; do
    line=${line%$'\r'}
    [[ $line =~ ^[[:space:]]*# ]] && continue
    [[ $line =~ ^[[:space:]]*$ ]] && continue
    [[ $line == *=* ]] || continue
    key=${line%%=*}
    key=${key//[[:space:]]/}
    preset_conf[$key]=${line#*=}
  done <"$file"
  SERVER_CONF[game_type]=${preset_conf[game_type]-}
  if [[ -z ${SERVER_CONF[maps]//[[:space:]]/} && -n ${preset_conf[maps]-} ]]; then
    SERVER_CONF[maps]=${preset_conf[maps]}
  fi
  if [[ ${SERVER_CONF[min_players]-16} == "16" && -n ${preset_conf[min_players]-} ]]; then
    SERVER_CONF[min_players]=${preset_conf[min_players]}
  fi
  if [[ ${SERVER_CONF[max_players]-18} == "18" && -n ${preset_conf[max_players]-} ]]; then
    SERVER_CONF[max_players]=${preset_conf[max_players]}
  fi
  if [[ ${SERVER_CONF[bot_skill]-4} == "4" && -n ${preset_conf[bot_skill]-} ]]; then
    SERVER_CONF[bot_skill]=${preset_conf[bot_skill]}
  fi
  if [[ ${SERVER_CONF[time_limit]-20} == "20" && -n ${preset_conf[time_limit]-} ]]; then
    SERVER_CONF[time_limit]=${preset_conf[time_limit]}
  fi
  if [[ ${SERVER_CONF[goal_score]-0} == "0" && -n ${preset_conf[goal_score]-} ]]; then
    SERVER_CONF[goal_score]=${preset_conf[goal_score]}
  fi
  if [[ ${SERVER_CONF[server_name]-Home UT2004} == "Home UT2004" && -n ${preset_conf[server_name]-} ]]; then
    SERVER_CONF[server_name]=${preset_conf[server_name]}
  fi
  if [[ -z ${SERVER_CONF[mutators]//[[:space:]]/} && -n ${preset_conf[mutators]-} ]]; then
    SERVER_CONF[mutators]=${preset_conf[mutators]}
  fi
  if [[ -n ${preset_conf[arena_weapon]-} ]]; then
    if [[ -z ${SERVER_CONF[arena_weapon]-} || ${SERVER_CONF[arena_weapon]} == "XWeapons.Minigun" ]]; then
      SERVER_CONF[arena_weapon]=${preset_conf[arena_weapon]}
    fi
  fi
  if [[ -n ${preset_conf[invasion_profile]-} ]]; then
    SERVER_CONF[invasion_profile]=${preset_conf[invasion_profile]}
  fi
  if [[ -n ${preset_conf[assault_round_limit]-} ]]; then
    SERVER_CONF[assault_round_limit]=${preset_conf[assault_round_limit]}
  fi
  if [[ -n ${preset_conf[assault_round_time]-} ]]; then
    SERVER_CONF[assault_round_time]=${preset_conf[assault_round_time]}
  fi
  if [[ -n ${preset_conf[assault_reinforcements]-} ]]; then
    SERVER_CONF[assault_reinforcements]=${preset_conf[assault_reinforcements]}
  fi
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
    invasion | inv) printf '%s' "invasion" ;;
    *) u4_die "game_type must be onslaught, ctf, assault, tdm, or invasion." ;;
  esac
}

u4_game_class() {
  case $(u4_game_type) in
    onslaught) printf '%s' "Onslaught.ONSOnslaughtGame" ;;
    ctf) printf '%s' "XGame.xCTFGame" ;;
    assault) printf '%s' "UT2k4Assault.ASGameInfo" ;;
    tdm) printf '%s' "XGame.xTeamGame" ;;
    invasion) printf '%s' "SkaarjPack.Invasion" ;;
  esac
}

u4_default_maps() {
  case $1 in
    onslaught) printf '%s' "ONS-Torlan,ONS-ArcticStronghold,ONS-Crossfire,ONS-Dria,ONS-Severance,ONS-RedPlanet,ONS-FrostBite,ONS-Primeval" ;;
    ctf) printf '%s' "CTF-FaceClassic,CTF-Citadel,CTF-BridgeOfFate,CTF-Magma,CTF-Grassyknoll,CTF-Smote,CTF-AbsoluteZero,CTF-Chrome" ;;
    assault) printf '%s' "AS-Convoy,AS-FallenCity,AS-MotherShip,AS-Glacier,AS-RobotFactory,AS-Junkyard" ;;
    tdm) printf '%s' "DM-Rankin,DM-Deck17,DM-Antalus,DM-Corrugation,DM-Gestalt,DM-Curse4,DM-Asbestos,DM-Metallurgy" ;;
    invasion) printf '%s' "DM-Deck17,DM-Corrugation,DM-Metallurgy,DM-Asbestos,DM-Rankin,DM-Rrajigar,DM-IronDeity,DM-Antalus" ;;
    *) u4_die "No default maps for $1." ;;
  esac
}

u4_character_block() {
  local csv=$1
  local raw name
  local IFS=','
  # shellcheck disable=SC2086
  for raw in $csv; do
    name=$(u4_trim "$raw")
    [[ -n $name ]] || continue
    printf 'Characters="%s"\n' "$name"
  done
}

u4_red_characters() {
  case $(u4_preset_name) in
    space-hulk-invasion | space-hulk-assault)
      printf '%s' "Malcolm,Jakob,Othello,Brock,Kane,Frostbite,Riker,Cannonball"
      ;;
    *)
      printf '%s' "Gorge,Brock,Kane,Rae,Frostbite,Outlaw,Drekorig,Axon"
      ;;
  esac
}

u4_blue_characters() {
  case $(u4_preset_name) in
    space-hulk-assault)
      printf '%s' "ClanLord,Xan,Drekorig,Sapphire,Tamika,Rae,Annika,BlackJack"
      ;;
    *)
      printf '%s' "Malcolm,Jakob,Xan,Tamika,Sapphire,ClanLord,Othello,Enigma"
      ;;
  esac
}

u4_dm_characters() {
  case $(u4_preset_name) in
    space-hulk-invasion)
      printf '%s' "Malcolm,Jakob,Othello,Brock,Kane,Frostbite,Riker,Cannonball,Axon,Enigma,Gorge,Outlaw"
      ;;
    space-hulk-assault)
      printf '%s' "Malcolm,Jakob,Othello,Brock,Kane,Frostbite,Riker,Cannonball,ClanLord,Xan,Drekorig,Sapphire"
      ;;
    *)
      printf '%s' "Gorge,Malcolm,Jakob,Xan,Brock,Tamika,Sapphire,Kane,Rae,ClanLord,Drekorig,Axon,Othello,Enigma,Frostbite,Outlaw"
      ;;
  esac
}

u4_motd() {
  case $(u4_preset_name) in
    space-hulk-invasion) printf '%s' "Space Hulk Invasion. Hold the corridors. Cover, hold, and follow orders." ;;
    space-hulk-assault) printf '%s' "Space Hulk Assault. Clear each objective with the squad." ;;
    *) printf '%s' "Private match. Bots fill in until friends arrive." ;;
  esac
}

u4_invasion_waves() {
  if [[ $(u4_cfg invasion_profile stock) == "space-hulk" ]]; then
    cat <<'EOF'
Waves[0]=(WaveMask=20491,WaveMaxMonsters=24,WaveDuration=100,WaveDifficulty=0.000000)
Waves[1]=(WaveMask=60,WaveMaxMonsters=24,WaveDuration=110,WaveDifficulty=0.250000)
Waves[2]=(WaveMask=105,WaveMaxMonsters=26,WaveDuration=120,WaveDifficulty=0.500000)
Waves[3]=(WaveMask=186,WaveMaxMonsters=26,WaveDuration=120,WaveDifficulty=0.750000)
Waves[4]=(WaveMask=225,WaveMaxMonsters=28,WaveDuration=130,WaveDifficulty=1.000000)
Waves[5]=(WaveMask=966,WaveMaxMonsters=28,WaveDuration=140,WaveDifficulty=1.000000)
Waves[6]=(WaveMask=4771,WaveMaxMonsters=28,WaveDuration=150,WaveDifficulty=1.250000)
Waves[7]=(WaveMask=917,WaveMaxMonsters=30,WaveDuration=150,WaveDifficulty=1.500000)
Waves[8]=(WaveMask=1689,WaveMaxMonsters=30,WaveDuration=160,WaveDifficulty=1.500000)
Waves[9]=(WaveMask=18260,WaveMaxMonsters=30,WaveDuration=170,WaveDifficulty=1.750000)
Waves[10]=(WaveMask=14340,WaveMaxMonsters=32,WaveDuration=180,WaveDifficulty=2.000000)
Waves[11]=(WaveMask=4021,WaveMaxMonsters=32,WaveDuration=190,WaveDifficulty=2.000000)
Waves[12]=(WaveMask=3729,WaveMaxMonsters=32,WaveDuration=200,WaveDifficulty=2.250000)
Waves[13]=(WaveMask=3972,WaveMaxMonsters=32,WaveDuration=210,WaveDifficulty=2.500000)
Waves[14]=(WaveMask=3712,WaveMaxMonsters=32,WaveDuration=220,WaveDifficulty=2.750000)
Waves[15]=(WaveMask=2048,WaveMaxMonsters=20,WaveDuration=255,WaveDifficulty=3.000000)
EOF
  else
    cat <<'EOF'
Waves[0]=(WaveMask=20491,WaveMaxMonsters=16,WaveDuration=90,WaveDifficulty=0.000000)
Waves[1]=(WaveMask=60,WaveMaxMonsters=12,WaveDuration=90,WaveDifficulty=0.000000)
Waves[2]=(WaveMask=105,WaveMaxMonsters=12,WaveDuration=90,WaveDifficulty=0.000000)
Waves[3]=(WaveMask=186,WaveMaxMonsters=12,WaveDuration=90,WaveDifficulty=0.500000)
Waves[4]=(WaveMask=225,WaveMaxMonsters=12,WaveDuration=90,WaveDifficulty=0.500000)
Waves[5]=(WaveMask=966,WaveMaxMonsters=12,WaveDuration=90,WaveDifficulty=0.500000)
Waves[6]=(WaveMask=4771,WaveMaxMonsters=12,WaveDuration=120,WaveDifficulty=1.000000)
Waves[7]=(WaveMask=917,WaveMaxMonsters=12,WaveDuration=120,WaveDifficulty=1.000000)
Waves[8]=(WaveMask=1689,WaveMaxMonsters=12,WaveDuration=120,WaveDifficulty=1.000000)
Waves[9]=(WaveMask=18260,WaveMaxMonsters=12,WaveDuration=120,WaveDifficulty=1.000000)
Waves[10]=(WaveMask=14340,WaveMaxMonsters=12,WaveDuration=180,WaveDifficulty=1.500000)
Waves[11]=(WaveMask=4021,WaveMaxMonsters=12,WaveDuration=180,WaveDifficulty=1.500000)
Waves[12]=(WaveMask=3729,WaveMaxMonsters=12,WaveDuration=180,WaveDifficulty=1.500000)
Waves[13]=(WaveMask=3972,WaveMaxMonsters=12,WaveDuration=180,WaveDifficulty=2.000000)
Waves[14]=(WaveMask=3712,WaveMaxMonsters=12,WaveDuration=180,WaveDifficulty=2.000000)
Waves[15]=(WaveMask=2048,WaveMaxMonsters=8,WaveDuration=255,WaveDifficulty=2.000000)
EOF
  fi
}

u4_mutators() {
  local raw part
  local IFS=','
  raw=$(u4_cfg mutators "")
  raw=${raw//[[:space:]]/}
  [[ -n $raw ]] || return 0
  # shellcheck disable=SC2086
  for part in $raw; do
    [[ $part =~ ^[A-Za-z][A-Za-z0-9_]*\.[A-Za-z][A-Za-z0-9_]*$ ]] || u4_die "mutators must be Package.Class names separated by commas."
    printf '%s\n' "$part"
  done
}

u4_mutator_csv() {
  local first=1 part
  while IFS= read -r part; do
    [[ -n $part ]] || continue
    if ((first)); then
      printf '%s' "$part"
      first=0
    else
      printf ',%s' "$part"
    fi
  done < <(u4_mutators)
}

u4_arena_weapon() {
  local weapon
  weapon=$(u4_cfg arena_weapon "XWeapons.Minigun")
  [[ $weapon =~ ^[A-Za-z][A-Za-z0-9_]*\.[A-Za-z][A-Za-z0-9_]*$ ]] || u4_die "arena_weapon must be a Package.Class name."
  printf '%s' "$weapon"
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

u4_map_list() {
  local maps=$1
  local raw name
  local IFS=','
  # shellcheck disable=SC2086
  for raw in $maps; do
    name=$(u4_map_base "$raw")
    [[ -n $name ]] || continue
    printf '%s\n' "$name"
  done
}

u4_reset_start_map() {
  U4_CHOSEN_START_MAP=""
}

u4_requested_start_map() {
  local value
  if [[ -n ${U4_CLI_MAP:-} ]]; then
    value=$U4_CLI_MAP
  else
    value=$(u4_cfg start_map random)
  fi
  value=$(u4_map_base "$value")
  if [[ -z $value || ${value,,} == "random" ]]; then
    printf '%s' random
  else
    printf '%s' "$value"
  fi
}

u4_start_map() {
  local maps=$1
  local requested map
  local -a list=()
  if [[ -n ${U4_CHOSEN_START_MAP:-} ]]; then
    printf '%s' "$U4_CHOSEN_START_MAP"
    return 0
  fi
  requested=$(u4_requested_start_map)
  while IFS= read -r map; do
    [[ -n $map ]] || continue
    list+=("$map")
  done < <(u4_map_list "$maps")
  ((${#list[@]} > 0)) || u4_die "maps is empty."
  if [[ $requested == "random" ]]; then
    U4_CHOSEN_START_MAP=${list[$((RANDOM % ${#list[@]}))]}
  else
    U4_CHOSEN_START_MAP=$requested
  fi
  printf '%s' "$U4_CHOSEN_START_MAP"
}

u4_rotated_map_csv() {
  local maps=$1 start=$2
  local map found=0 first=1
  local -a list=() rotated=()
  while IFS= read -r map; do
    [[ -n $map ]] || continue
    list+=("$map")
  done < <(u4_map_list "$maps")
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
    rotated=("${list[@]}")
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

u4_first_map() {
  u4_start_map "$1"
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
  u4_apply_preset
  u4_reset_start_map
  port=$(u4_cfg port 7777)
  skill=$(u4_cfg bot_skill 4)
  minp=$(u4_cfg min_players 16)
  maxp=$(u4_cfg max_players 18)
  time=$(u4_cfg time_limit 20)
  goal=$(u4_goal_score)
  friendly=$(u4_cfg friendly_fire 0)
  name=$(u4_cfg server_name "Home UT2004")
  host=$(u4_cfg join_host "127.0.0.1")
  advertise=$(u4_cfg advertise false)
  smarter=$(u4_cfg smarter_bots true)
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
  case ${smarter,,} in
    1 | 0 | true | false | yes | no | on | off) ;;
    *) u4_die "smarter_bots must be true or false." ;;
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
  u4_mutators >/dev/null
  u4_arena_weapon >/dev/null
  u4_preset_name >/dev/null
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

u4_smarter_bots_actor() {
  local sysdir=$1
  if u4_is_true "$(u4_cfg smarter_bots true)" && [[ -f $sysdir/SmarterBots.u ]]; then
    printf '%s' "ServerActors=SmarterBots.SmarterBots"
  fi
}

u4_fill_template() {
  local template=$1
  local viewport=$2
  local sysdir=${3:-}
  local text game_type maps first web_actor web_enabled smarter_actor
  u4_apply_preset
  u4_start_map "$(u4_active_maps)" >/dev/null
  local ons_maps ctf_maps as_maps tdm_maps inv_maps
  text=$(<"$template")
  game_type=$(u4_game_type)
  maps=$(u4_active_maps)
  first=$(u4_start_map "$maps")
  maps=$(u4_rotated_map_csv "$maps" "$first")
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
  inv_maps=$(u4_default_maps invasion)
  case $game_type in
    onslaught) ons_maps=$maps ;;
    ctf) ctf_maps=$maps ;;
    assault) as_maps=$maps ;;
    tdm) tdm_maps=$maps ;;
    invasion) inv_maps=$maps ;;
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
  text=${text//__MAX_PLAYERS__/$(u4_cfg max_players 18)}
  text=${text//__MIN_PLAYERS__/$(u4_cfg min_players 16)}
  text=${text//__TIME_LIMIT__/$(u4_cfg time_limit 20)}
  text=${text//__GOAL_SCORE__/$(u4_goal_score)}
  text=${text//__FRIENDLY_FIRE__/$(u4_cfg friendly_fire 0)}
  text=${text//__MAX_CLIENT_RATE__/$(u4_cfg max_client_rate 20000)}
  smarter_actor=""
  if [[ -n $sysdir ]]; then
    smarter_actor=$(u4_smarter_bots_actor "$sysdir")
  fi
  text=${text//__BOT_SKILL__/$(u4_cfg bot_skill 4)}
  text=${text//__SMARTER_BOTS_ACTOR__/$smarter_actor}
  text=${text//__START_MAP__/$first}
  text=${text//__ADMIN_PASSWORD__/$(u4_local ADMIN_PASSWORD)}
  text=${text//__GAME_PASSWORD__/$(u4_local GAME_PASSWORD)}
  text=${text//__ONS_MAPS__/$(u4_map_entries "$ons_maps" 1)}
  text=${text//__CTF_MAPS__/$(u4_map_entries "$ctf_maps" 0)}
  text=${text//__AS_MAPS__/$(u4_map_entries "$as_maps" 0)}
  text=${text//__TDM_MAPS__/$(u4_map_entries "$tdm_maps" 0)}
  text=${text//__INV_MAPS__/$(u4_map_entries "$inv_maps" 0)}
  text=${text//__INVASION_INITIAL_WAVE__/0}
  text=${text//__INVASION_FINAL_WAVE__/16}
  text=${text//__INVASION_WAVES__/$(u4_invasion_waves)}
  text=${text//__ARENA_WEAPON__/$(u4_arena_weapon)}
  text=${text//__AS_ROUND_LIMIT__/$(u4_cfg assault_round_limit 1)}
  text=${text//__AS_ROUND_TIME__/$(u4_cfg assault_round_time 10)}
  text=${text//__AS_REINFORCEMENTS__/$(u4_cfg assault_reinforcements 7)}
  text=${text//__RED_CHARACTERS__/$(u4_character_block "$(u4_red_characters)")}
  text=${text//__BLUE_CHARACTERS__/$(u4_character_block "$(u4_blue_characters)")}
  text=${text//__DM_CHARACTERS__/$(u4_character_block "$(u4_dm_characters)")}
  text=${text//__MOTD__/$(u4_motd)}
  if [[ $text == *"__"* ]]; then
    u4_die "A generated file still has an unfilled placeholder."
  fi
  printf '%s\n' "$text"
}

u4_render_files() {
  local sysdir=$1
  local viewport=$2
  local template user_template
  u4_apply_preset
  u4_reset_start_map
  u4_validate
  u4_reject_text "admin password" "$(u4_local ADMIN_PASSWORD)"
  u4_reject_text "game password" "$(u4_local GAME_PASSWORD)"
  template=$(u4_template HomeServer.ini.template)
  user_template=$(u4_template HomeUser.ini.template)
  [[ -f $template && -f $user_template ]] || u4_die "Ini templates are missing."
  mkdir -p -- "$sysdir"
  umask 077
  u4_fill_template "$template" "$viewport" "$sysdir" >"$sysdir/HomeServer.ini"
  u4_fill_template "$user_template" "$viewport" "$sysdir" >"$sysdir/HomeUser.ini"
  chmod 600 "$sysdir/HomeServer.ini" "$sysdir/HomeUser.ini" || true
  u4_start_map "$(u4_active_maps)"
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
  local mutators url
  u4_apply_preset
  # QuickStart lets bots start the match when nobody is connected yet.
  # NumBots is the initial fill, up to MinPlayers. Both are UnrealAdmin command-line options.
  url=$(printf '%s?game=%s?MinPlayers=%s?NumBots=%s?GameDifficulty=%s?MaxPlayers=%s?QuickStart=True?RedTeam=XGame.TeamRedConfigured?BlueTeam=XGame.TeamBlueConfigured?DMTeam=XGame.DMRosterConfigured' \
    "$map" "$(u4_game_class)" "$(u4_cfg min_players 16)" "$(u4_cfg min_players 16)" "$(u4_cfg bot_skill 4)" "$(u4_cfg max_players 18)")
  mutators=$(u4_mutator_csv)
  if [[ -n $mutators ]]; then
    url="${url}?mutator=${mutators}"
  fi
  printf '%s' "$url"
}

u4_parse_start_args() {
  U4_CLI_MAP=""
  U4_CLI_PRESET=""
  while (($#)); do
    case $1 in
      --preset)
        U4_CLI_PRESET=${2:-}
        [[ -n $U4_CLI_PRESET ]] || u4_die "Pass a preset name after --preset."
        shift 2
        ;;
      --map)
        U4_CLI_MAP=${2:-}
        [[ -n $U4_CLI_MAP ]] || u4_die "Pass a map name after --map."
        shift 2
        ;;
      --help | -h)
        U4_CLI_HELP=1
        shift
        ;;
      --*)
        u4_die "Unknown option: $1"
        ;;
      *)
        U4_CLI_MAP=$1
        shift
        ;;
    esac
  done
}

# Wormbo Smarter Bots. Zip SHA-256 checked on 24 December 2026.
U4_SMARTER_BOTS_ZIP_NAME="SmarterBots.zip"
U4_SMARTER_BOTS_ZIP_SIZE=19128
U4_SMARTER_BOTS_ZIP_SHA256=de33b52726da113dce4344c89ee2b3e9dc7b409acba4a611fd0aae7bee15d06c
U4_SMARTER_BOTS_URLS=(
  "https://unrealarchiveusa.blob.core.windows.net/files/Unreal%20Tournament%202004/Mutators/S/7/2/c225f9/SmarterBots.zip"
  "https://unrealarchivesgp.blob.core.windows.net/files/Unreal%20Tournament%202004/Mutators/S/7/2/c225f9/SmarterBots.zip"
  "https://unreal-archive-files-eu.s3.de.io.cloud.ovh.net/Unreal%20Tournament%202004/Mutators/S/7/2/c225f9/SmarterBots.zip"
  "https://unreal-archive-files-na.s3.ca-east-tor.io.cloud.ovh.net/Unreal%20Tournament%202004/Mutators/S/7/2/c225f9/SmarterBots.zip"
  "https://files.vohzd.com/unreal/unreal-tournament-2004/mutators/SmarterBots.zip"
)

u4_install_smarter_bots() {
  local sysdir=$1
  local cache archive stage
  if ! u4_is_true "$(u4_cfg smarter_bots true)"; then
    u4_log "Smarter Bots is off in server.conf."
    return 0
  fi
  if [[ -f $sysdir/SmarterBots.u ]]; then
    u4_log "Smarter Bots is already in the System folder."
    return 0
  fi
  cache=${UT2004_CACHE_DIR:-}
  if [[ -z $cache || ! -d $cache || ! -w $cache ]]; then
    if [[ -d /var/cache/ut2004-server && -w /var/cache/ut2004-server ]]; then
      cache=/var/cache/ut2004-server
    else
      cache=$sysdir/.cache
    fi
  fi
  mkdir -p -- "$cache"
  archive=$cache/$U4_SMARTER_BOTS_ZIP_NAME
  if ! u4_download_verified "$archive" "$U4_SMARTER_BOTS_ZIP_SIZE" "$U4_SMARTER_BOTS_ZIP_SHA256" "" "${U4_SMARTER_BOTS_URLS[@]}"; then
    u4_log "Smarter Bots could not be downloaded. The match will use the stock bot controller."
    return 0
  fi
  stage=$(mktemp -d)
  if command -v unzip >/dev/null 2>&1; then
    unzip -oq "$archive" -d "$stage" || {
      rm -rf -- "$stage"
      u4_log "Smarter Bots zip could not be unpacked. The match will use the stock bot controller."
      return 0
    }
  elif u4_sevenzip >/dev/null 2>&1; then
    "$(u4_sevenzip)" x -y -o"$stage" "$archive" >/dev/null || {
      rm -rf -- "$stage"
      u4_log "Smarter Bots zip could not be unpacked. The match will use the stock bot controller."
      return 0
    }
  else
    rm -rf -- "$stage"
    u4_log "Need unzip or 7z to unpack Smarter Bots. The match will use the stock bot controller."
    return 0
  fi
  if [[ ! -f $stage/SmarterBots.u || ! -f $stage/SmarterBots.ucl ]]; then
    rm -rf -- "$stage"
    u4_log "Smarter Bots zip did not contain SmarterBots.u and SmarterBots.ucl. The match will use the stock bot controller."
    return 0
  fi
  mkdir -p -- "$sysdir"
  cp -f -- "$stage/SmarterBots.u" "$stage/SmarterBots.ucl" "$sysdir/"
  rm -rf -- "$stage"
  u4_log "Installed Smarter Bots into the System folder."
}

u4_set_ini_key() {
  local file=$1 section=$2 key=$3 value=$4
  local tmp
  mkdir -p -- "$(dirname -- "$file")"
  if [[ ! -f $file ]]; then
    printf '[%s]\n%s=%s\n' "$section" "$key" "$value" >"$file"
    return 0
  fi
  tmp=$(mktemp)
  awk -v section="$section" -v key="$key" -v value="$value" '
    BEGIN { in_section=0; done=0; seen=0 }
    $0 ~ "^\\[" {
      if (in_section && !done) {
        print key "=" value
        done=1
      }
      in_section = ($0 == "[" section "]")
      if (in_section) seen=1
      print
      next
    }
    in_section && $0 ~ "^" key "=" {
      if (!done) {
        print key "=" value
        done=1
      }
      next
    }
    { print }
    END {
      if (in_section && !done) print key "=" value
      if (!seen) {
        print "[" section "]"
        print key "=" value
      }
    }
  ' "$file" >"$tmp"
  mv -f -- "$tmp" "$file"
}

u4_enable_client_voice() {
  local sysdir=$1
  local path backup defuser
  local -a candidates=()
  [[ -n $sysdir ]] && candidates+=("$sysdir/User.ini")
  [[ -n ${HOME:-} ]] && candidates+=("$HOME/.ut2004/System/User.ini")
  for path in "${candidates[@]}"; do
    if [[ ! -f $path ]]; then
      defuser=""
      if [[ -n $sysdir && -f $sysdir/DefUser.ini ]]; then
        defuser=$sysdir/DefUser.ini
      fi
      mkdir -p -- "$(dirname -- "$path")"
      if [[ -n $defuser ]]; then
        cp -f -- "$defuser" "$path"
      else
        printf '[Engine.PlayerController]\n' >"$path"
      fi
    fi
    backup=$path.ut2004-server.bak
    if [[ ! -f $backup ]]; then
      cp -f -- "$path" "$backup"
    fi
    u4_set_ini_key "$path" "Engine.PlayerController" "bNoVoiceMessages" "False"
    u4_set_ini_key "$path" "Engine.PlayerController" "bNoVoiceTaunts" "False"
    u4_set_ini_key "$path" "Engine.PlayerController" "bNoAutoTaunts" "False"
    u4_set_ini_key "$path" "Engine.PlayerController" "bAutoTaunt" "True"
    u4_set_ini_key "$path" "Engine.PlayerController" "bNoMatureLanguage" "False"
    u4_log "Unmuted voice taunts in $path"
  done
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
  u4_apply_preset
}
