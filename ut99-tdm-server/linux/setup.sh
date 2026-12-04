#!/usr/bin/env bash
# Install or reuse a UT99 GOTY folder, apply the latest stable OldUnreal
# patch, and register a systemd service that runs the team-deathmatch server
# as an unprivileged user.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

INSTALL_PATH=""
ACCEPT_TOS=0
FORCE_STABLE=0
SHOW_PASSWORDS=0
APPLY_FIREWALL=0
ORIG_ARGS=("$@")

usage() {
  cat <<'EOF'
Usage: sudo ./linux/setup.sh [options]

  --install-path PATH   Use this UT folder, or install there if it is empty
  --accept-tos          Accept the Epic Games Terms of Service without a prompt
  --force-stable-patch  Unpack the stable patch even over a newer release candidate
  --show-passwords      Print the saved passwords again
  --apply-firewall      Add ufw rules for the game ports (does not enable ufw)
  -h, --help            Show this help

The game is downloaded from OldUnreal's file servers. archive.org is used
only if those servers fail, and only for UT_GOTY_CD1.iso. Checksums published
by OldUnreal are verified before anything is installed.
EOF
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --install-path)
      INSTALL_PATH=${2:-}
      [[ -n $INSTALL_PATH ]] || ut_die "--install-path needs a folder."
      shift 2
      ;;
    --accept-tos) ACCEPT_TOS=1; shift ;;
    --force-stable-patch) FORCE_STABLE=1; shift ;;
    --show-passwords) SHOW_PASSWORDS=1; shift ;;
    --apply-firewall) APPLY_FIREWALL=1; shift ;;
    -h | --help) usage; exit 0 ;;
    *) ut_die "Unknown option: $1" ;;
  esac
done

if [[ $(id -u) -ne 0 ]]; then
  ut_log "Setup needs root so it can install packages, create the ut99 user, and register systemd."
  exec sudo -- "$0" "${ORIG_ARGS[@]}"
fi

accept_tos() {
  cat <<'EOF'

The Epic Games Terms of Service apply to Unreal Tournament:
https://legal.epicgames.com/en-US/epicgames/tos

This setup downloads the GOTY disc image from OldUnreal
(https://files.oldunreal.net/UT_GOTY_CD1.ISO and the files2/files3 mirrors).
archive.org is only a fallback:
https://archive.org/download/ut-goty/UT_GOTY_CD1.iso

Do not use links posted in the reviews on https://archive.org/details/ut-goty.
Those are not the disc.

EOF
  if ((ACCEPT_TOS)); then
    return 0
  fi
  if [[ ! -t 0 ]]; then
    ut_die "Re-run with --accept-tos to confirm the Epic Games Terms of Service."
  fi
  local answer
  read -r -p "Type YES to accept the Epic terms and install UT99: " answer
  [[ $answer == "YES" ]] || ut_die "Installation cancelled."
}

install_deps() {
  local missing=()
  local cmd
  for cmd in curl tar sha256sum md5sum jq awk; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
  done
  if ! ut_sevenzip >/dev/null 2>&1; then
    missing+=("7z")
  fi
  if ((${#missing[@]} == 0)); then
    return 0
  fi
  if command -v apt-get >/dev/null 2>&1; then
    ut_log "Installing packages: curl ca-certificates tar bzip2 jq p7zip-full"
    apt-get update -qq
    apt-get install -y curl ca-certificates tar bzip2 jq p7zip-full || apt-get install -y curl ca-certificates tar bzip2 jq 7zip
  fi
  ut_need_cmd curl
  ut_need_cmd tar
  ut_need_cmd jq
  ut_sevenzip >/dev/null || ut_die "Install 7-Zip (p7zip-full or 7zip) and run setup again. It unpacks the disc image."
}

find_existing() {
  local path
  if [[ -n $INSTALL_PATH ]]; then
    if ut_is_install "$INSTALL_PATH"; then
      printf '%s\n' "$INSTALL_PATH"
      return 0
    fi
    return 1
  fi
  local envf
  envf="$(ut_config_dir)/local.env"
  if [[ -f $envf ]]; then
    # shellcheck disable=SC1090
    local saved
    saved=$(awk -F= '$1=="UT_INSTALL" {print substr($0, index($0, "=")+1); exit}' "$envf")
    if [[ -n $saved ]] && ut_is_install "$saved"; then
      printf '%s\n' "$saved"
      return 0
    fi
  fi
  while IFS= read -r path; do
    if ut_is_install "$path"; then
      printf '%s\n' "$path"
      return 0
    fi
  done < <(ut_common_install_paths)
  return 1
}

prompt_install_path() {
  if [[ -n $INSTALL_PATH ]]; then
    printf '%s\n' "$INSTALL_PATH"
    return 0
  fi
  if [[ ! -t 0 ]]; then
    printf '%s\n' "/opt/ut99"
    return 0
  fi
  local answer
  read -r -p "No UT99 install found. Press Enter to download it to /opt/ut99, or type an existing folder: " answer
  if [[ -z $answer ]]; then
    printf '%s\n' "/opt/ut99"
  else
    printf '%s\n' "$answer"
  fi
}

free_kb() {
  df -Pk "$1" | awk 'NR==2 {print $4}'
}

install_fresh() {
  local dest=$1
  local parent
  parent=$(dirname -- "$dest")
  mkdir -p -- "$parent"
  local free
  free=$(free_kb "$parent")
  if [[ -n $free && $free -lt 3000000 ]]; then
    ut_die "Need about 3 GB free on $parent. Found ${free} KB."
  fi
  local cache=${UT_CACHE_DIR:-/var/cache/ut99-tdm}
  mkdir -p -- "$cache"
  ut_log "Downloading the GOTY disc image (about 620 MB). This is the slow part."
  ut_download_verified "$cache/UT_GOTY_CD1.iso" "$UT_ISO_SIZE" "$UT_ISO_SHA256" "$UT_ISO_MD5" "${UT_ISO_URLS[@]}" \
    || ut_die "Could not download a disc image that matches OldUnreal's published checksum."
  ut_download_verified "$cache/utbonuspack4-zip.7z" "$UT_BP4_SIZE" "$UT_BP4_SHA256" "" "${UT_BP4_URLS[@]}" \
    || ut_die "Could not download bonus pack 4 from OldUnreal."
  local z7 tmp disc
  z7=$(ut_sevenzip)
  tmp=$(mktemp -d)
  ut_log "Unpacking the disc image."
  "$z7" x -y -o"$tmp" "$cache/UT_GOTY_CD1.iso" >/dev/null
  disc=$(ut_disc_root "$tmp") || ut_die "The disc image did not contain a Maps folder."
  mkdir -p -- "$dest"
  # Patch first so its texture files are not overwritten by the disc.
  apply_stable_patch "$dest" 1
  ut_install_disc_contents "$disc" "$dest"
  ut_normalize_dir_case "$dest"
  ut_install_bp4 "$cache/utbonuspack4-zip.7z" "$dest"
  ut_normalize_dir_case "$dest"
  ut_decompress_maps "$dest"
  rm -rf -- "$tmp"
  ut_is_install "$dest" || ut_die "The install finished but ucc or the maps are missing in $dest."
}

apply_stable_patch() {
  local dest=$1
  local force=${2:-0}
  local resolved tag url size sha name archive
  resolved=$(ut_resolve_patch linux)
  tag=${resolved%%$'\t'*}
  local rest=${resolved#*$'\t'}
  url=${rest%%$'\t'*}
  rest=${rest#*$'\t'}
  size=${rest%%$'\t'*}
  rest=${rest#*$'\t'}
  sha=${rest%%$'\t'*}
  name=${rest#*$'\t'}
  [[ -n $sha ]] || ut_die "GitHub did not publish a SHA-256 digest for $name."
  local current
  current=$(ut_installed_patch_tag "$dest" || true)
  if [[ $current == "$tag" && $force != "1" ]]; then
    ut_log "Patch $tag is already installed."
    return 0
  fi
  if [[ $force != "1" && -d $dest ]] && ut_release_notes_look_like_rc "$dest"; then
    if ((FORCE_STABLE)); then
      ut_log "Replacing a release-candidate install with stable patch $tag."
    else
      ut_log "This folder looks like an OldUnreal release candidate, which is newer than $tag."
      ut_log "Leaving it in place. Re-run with --force-stable-patch to unpack $tag on top."
      return 0
    fi
  fi
  local cache=${UT_CACHE_DIR:-/var/cache/ut99-tdm}
  mkdir -p -- "$cache"
  archive=$cache/$name
  ut_log "Downloading stable patch $tag ($name)."
  ut_download_verified "$archive" "$size" "$sha" "" "$url" \
    || ut_die "The patch download did not match the GitHub SHA-256 digest."
  ut_log "Unpacking $name onto $dest"
  ut_apply_patch_archive "$archive" "$dest"
  ut_mark_patch "$dest" "$tag"
  ut_log "Installed OldUnreal patch $tag."
}

ensure_service_user() {
  if id ut99 >/dev/null 2>&1; then
    return 0
  fi
  local shell=/usr/sbin/nologin
  [[ -x $shell ]] || shell=/bin/false
  useradd --system --home-dir /opt/ut99 --shell "$shell" ut99
}

install_runtime() {
  local service_user=$1
  local service_group
  service_group=$(id -gn "$service_user")
  local runtime=/opt/ut99/tdm
  mkdir -p -- "$runtime/linux/lib" "$runtime/config"
  cp -f -- "$SCRIPT_DIR/setup.sh" "$SCRIPT_DIR/start-server.sh" "$SCRIPT_DIR/stop-server.sh" \
    "$SCRIPT_DIR/join-server.sh" "$SCRIPT_DIR/firewall.sh" "$runtime/linux/"
  cp -f -- "$SCRIPT_DIR/lib/common.sh" "$runtime/linux/lib/"
  chmod 755 "$runtime/linux/"*.sh
  chmod 644 "$runtime/linux/lib/common.sh"
  local root
  root=$(ut_project_root)
  cp -f -- "$root/config/UnrealTournament.ini.template" "$root/config/TDMUser.ini.template" "$runtime/config/"
  if [[ ! -f $runtime/config/server.conf ]]; then
    cp -f -- "$root/config/server.conf" "$runtime/config/server.conf"
  fi
  chown -R root:"$service_group" "$runtime"
  chmod 750 "$runtime" "$runtime/linux" "$runtime/config" "$runtime/linux/lib"
  chmod 640 "$runtime/config/server.conf" "$runtime/config/"*.template
  chmod 750 "$runtime/linux/"*.sh
  if [[ ! -f $runtime/config/local.env ]]; then
    umask 077
    : >"$runtime/config/local.env"
  fi
  chown root:"$service_group" "$runtime/config/local.env"
  chmod 640 "$runtime/config/local.env"
  printf '%s\n' "$runtime"
}

write_unit() {
  local service_user=$1 service_group=$2 install=$3 config_dir=$4 start_script=$5
  local protect_home=""
  case $install in
    /home/*) protect_home="ProtectHome=false" ;;
    *) protect_home="ProtectHome=true" ;;
  esac
  local unit=/etc/systemd/system/ut99-tdm.service
  cat >"$unit" <<EOF
[Unit]
Description=Unreal Tournament 99 team deathmatch server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=$service_user
Group=$service_group
Environment=UT_CONFIG_DIR=$config_dir
Environment="UT_INSTALL=$install"
Environment=UT_PROJECT_ROOT=$(dirname -- "$config_dir")
ExecStart=$start_script
Restart=on-failure
RestartSec=5
StartLimitIntervalSec=120
StartLimitBurst=4
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ReadWritePaths="$install"
$protect_home

[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload
  systemctl enable ut99-tdm.service
}

main() {
  accept_tos
  install_deps
  local existing="" dest
  if existing=$(find_existing); then
    dest=$existing
    ut_log "Using existing install: $dest"
    apply_stable_patch "$dest" 0
  else
    dest=$(prompt_install_path)
    if [[ -n $dest ]] && ut_is_install "$dest"; then
      ut_log "Using existing install: $dest"
      apply_stable_patch "$dest" 0
    else
      ut_log "Installing Unreal Tournament GOTY into $dest"
      install_fresh "$dest"
    fi
  fi

  local owner service_user
  owner=$(stat -c '%U' "$dest")
  if [[ $owner == "root" ]]; then
    case $dest in
      /opt/ut99 | /opt/ut99/*)
        ensure_service_user
        service_user=ut99
        ;;
      *)
        ut_die "$dest is owned by root. Pass --install-path pointing at a folder your own user owns, or install to /opt/ut99."
        ;;
    esac
  else
    service_user=$owner
  fi

  if [[ $service_user == "ut99" ]]; then
    chown -R ut99:ut99 "$dest"
  fi

  local runtime config_dir
  runtime=$(install_runtime "$service_user")
  config_dir=$runtime/config
  # Point the installed config at the game, without clobbering passwords.
  export UT_CONFIG_DIR=$config_dir
  export UT_PROJECT_ROOT=$runtime
  if [[ -f $config_dir/local.env ]]; then
    ut_load_conf_file "$config_dir/local.env" local
  fi
  LOCAL_CONF[UT_INSTALL]=$dest
  ut_ensure_passwords "$config_dir/local.env"
  # ut_ensure_passwords does not rewrite UT_INSTALL if the file already had passwords.
  LOCAL_CONF[UT_INSTALL]=$dest
  ut_write_local_env "$config_dir/local.env"
  local group
  group=$(id -gn "$service_user")
  chown root:"$group" "$config_dir/local.env"
  chmod 640 "$config_dir/local.env"
  # The game directory was chowned to ut99 above. Put the launcher back to root.
  chown -R root:"$group" "$runtime"
  chmod 750 "$runtime/linux/"*.sh
  chmod 640 "$config_dir/local.env"

  ut_load_conf_file "$config_dir/server.conf" server
  local ucc sysdir
  ucc=$(ut_find_ucc "$dest") || ut_die "Could not find ucc in $dest."
  sysdir=$(dirname -- "$ucc")
  ut_render_files "$sysdir" "SDLDrv.SDLClient" >/dev/null
  chown "$service_user:$group" "$sysdir/TDMServer.ini" "$sysdir/TDMUser.ini" || true

  write_unit "$service_user" "$group" "$dest" "$config_dir" "$runtime/linux/start-server.sh"

  if ((APPLY_FIREWALL)); then
    "$runtime/linux/firewall.sh" --apply || ut_log "Firewall step did not complete. The commands are in the README."
  else
    ut_log "Firewall was not changed. See the README, or re-run with --apply-firewall."
    UT_CONFIG_DIR=$config_dir "$runtime/linux/firewall.sh" || true
  fi

  systemctl restart ut99-tdm.service || ut_log "The service did not start. Check: journalctl -u ut99-tdm -e"

  if ((SHOW_PASSWORDS)) || [[ ${LOCAL_CONF[PASSWORDS_SHOWN]} != "1" ]]; then
    ut_print_passwords "$config_dir/local.env"
    LOCAL_CONF[PASSWORDS_SHOWN]=1
    ut_write_local_env "$config_dir/local.env"
    chown root:"$group" "$config_dir/local.env"
    chmod 640 "$config_dir/local.env"
  fi

  cat <<EOF
Server service: ut99-tdm
Game folder: $dest
ucc: $ucc
Config: $config_dir/server.conf
Stop:  sudo systemctl stop ut99-tdm
Log:   journalctl -u ut99-tdm -e
       and $sysdir/TDMServer.log
EOF
}

main "$@"
