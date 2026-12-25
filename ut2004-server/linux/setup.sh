#!/usr/bin/env bash
# Install UT2004 ECE from OldUnreal, apply the current Linux patch, and
# register a systemd service that runs the dedicated server as an
# unprivileged user.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

INSTALL_PATH=""
ACCEPT_TOS=0
SHOW_PASSWORDS=0
APPLY_FIREWALL=0
ORIG_ARGS=("$@")

usage() {
  cat <<'EOF'
Usage: sudo ./linux/setup.sh [options]

  --install-path PATH   Install into this folder instead of /opt/ut2004/game
  --accept-tos          Accept the Epic Games Terms of Service without a prompt
  --show-passwords      Print the saved passwords again
  --apply-firewall      Add ufw rules for the game ports (does not enable ufw)
  -h, --help            Show this help

The game is downloaded from OldUnreal's file servers. archive.org is used
only if those servers fail. Checksums published by OldUnreal are verified
before anything is installed.
EOF
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --install-path)
      INSTALL_PATH=${2:-}
      [[ -n $INSTALL_PATH ]] || u4_die "--install-path needs a folder."
      shift 2
      ;;
    --accept-tos) ACCEPT_TOS=1; shift ;;
    --show-passwords) SHOW_PASSWORDS=1; shift ;;
    --apply-firewall) APPLY_FIREWALL=1; shift ;;
    -h | --help) usage; exit 0 ;;
    *) u4_die "Unknown option: $1" ;;
  esac
done

if [[ $(id -u) -ne 0 ]]; then
  u4_log "Setup needs root so it can install packages, create the ut2004 user, and register systemd."
  exec sudo -- "$0" "${ORIG_ARGS[@]}"
fi

accept_tos() {
  cat <<'EOF'

The Epic Games Terms of Service apply to Unreal Tournament 2004:
https://legal.epicgames.com/en-US/epicgames/tos

This setup downloads the ECE disc image from OldUnreal
(https://files.oldunreal.net/UT2004.ISO and the files2/files3 mirrors).
archive.org is only a fallback for the redump zip of that same disc.

The official Linux installer is interactive. This setup downloads the same
disc, unpacks the InstallShield files with unshield, and applies the
OldUnreal Linux patch.

EOF
  if ((ACCEPT_TOS)); then
    return 0
  fi
  if [[ ! -t 0 ]]; then
    u4_die "Re-run with --accept-tos to confirm the Epic Games Terms of Service."
  fi
  local answer
  read -r -p "Type YES to accept the Epic terms and install UT2004: " answer
  [[ $answer == "YES" ]] || u4_die "Installation cancelled."
}

install_deps() {
  local missing=()
  local cmd
  for cmd in curl tar sha256sum md5sum jq awk unshield bzip2 unzip; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
  done
  if ! u4_sevenzip >/dev/null 2>&1; then
    missing+=("7z")
  fi
  if ((${#missing[@]} == 0)); then
    return 0
  fi
  if command -v apt-get >/dev/null 2>&1; then
    u4_log "Installing packages: curl ca-certificates tar bzip2 jq p7zip-full unshield"
    apt-get update -qq
    apt-get install -y curl ca-certificates tar bzip2 jq p7zip-full unshield || apt-get install -y curl ca-certificates tar bzip2 jq 7zip unshield
  fi
  u4_need_cmd curl
  u4_need_cmd tar
  u4_need_cmd jq
  u4_need_cmd unshield
  u4_sevenzip >/dev/null || u4_die "Install 7-Zip (p7zip-full or 7zip) and run setup again. It unpacks the disc image."
}

free_kb() {
  df -Pk "$1" | awk 'NR==2 {print $4}'
}

obtain_iso() {
  local cache=$1
  local iso=$cache/UT2004.ISO
  if u4_verify_file "$iso" "$U4_ISO_SIZE" "$U4_ISO_SHA256" "$U4_ISO_MD5"; then
    u4_log "Using cached UT2004.ISO"
    printf '%s\n' "$iso"
    return 0
  fi
  u4_log "Downloading the ECE disc image (about 2.8 GB). This is the slow part."
  if u4_download_verified "$iso" "$U4_ISO_SIZE" "$U4_ISO_SHA256" "$U4_ISO_MD5" "${U4_ISO_URLS[@]}"; then
    printf '%s\n' "$iso"
    return 0
  fi
  u4_log "OldUnreal file servers did not yield a matching disc. Trying the archive.org fallback."
  local zip=$cache/UT2004-ece.zip
  u4_download_verified "$zip" "$U4_ARCHIVE_ZIP_SIZE" "$U4_ARCHIVE_ZIP_SHA256" "" "$U4_ARCHIVE_ZIP_URL" \
    || u4_die "Could not download a disc image that matches OldUnreal's published checksum."
  local extract found
  extract=$(mktemp -d)
  unzip -oq "$zip" -d "$extract"
  found=$(find "$extract" -type f -iname '*.iso' | head -n 1)
  [[ -n $found ]] || u4_die "The archive.org zip did not contain an ISO."
  mv -f -- "$found" "$iso"
  rm -rf -- "$extract"
  u4_verify_file "$iso" "$U4_ISO_SIZE" "$U4_ISO_SHA256" "$U4_ISO_MD5" \
    || u4_die "The ISO inside the archive.org zip did not match the published checksum."
  printf '%s\n' "$iso"
}

install_from_iso() {
  local iso=$1 dest=$2
  local z7 tmp disc cabs data disk cab
  z7=$(u4_sevenzip)
  tmp=$(mktemp -d)
  u4_log "Unpacking the disc image."
  "$z7" x -y -o"$tmp" "$iso" >/dev/null
  disc=$(u4_disc_root "$tmp") || u4_die "The disc image did not contain a Disk1 folder."
  cabs=$tmp/cabs
  mkdir -p -- "$cabs"
  shopt -s nullglob
  for disk in "$disc"/Disk* "$disc"/disk*; do
    [[ -d $disk ]] || continue
    for cab in "$disk"/*.cab "$disk"/*.CAB "$disk"/*.hdr "$disk"/*.HDR; do
      [[ -f $cab ]] || continue
      ln -sfn -- "$cab" "$cabs/$(basename -- "$cab" | tr '[:upper:]' '[:lower:]')"
    done
  done
  shopt -u nullglob
  [[ -f $cabs/data1.cab ]] || u4_die "The disc image did not contain data1.cab."
  data=$tmp/data
  mkdir -p -- "$data"
  u4_log "Unpacking the InstallShield files."
  unshield -d "$data" x "$cabs/data1.cab" >/dev/null
  u4_install_unshielded "$data" "$dest"
  rm -rf -- "$tmp"
}

apply_patch() {
  local dest=$1
  local resolved tag url size sha name archive current
  resolved=$(u4_resolve_patch linux)
  tag=${resolved%%$'\t'*}
  local rest=${resolved#*$'\t'}
  url=${rest%%$'\t'*}
  rest=${rest#*$'\t'}
  size=${rest%%$'\t'*}
  rest=${rest#*$'\t'}
  sha=${rest%%$'\t'*}
  name=${rest#*$'\t'}
  [[ -n $sha ]] || u4_die "GitHub did not publish a SHA-256 digest for $name."
  current=$(u4_installed_patch_tag "$dest" || true)
  if [[ $current == "$tag" ]]; then
    u4_log "Patch $tag is already installed."
    return 0
  fi
  local cache=${UT2004_CACHE_DIR:-/var/cache/ut2004-server}
  mkdir -p -- "$cache"
  archive=$cache/$name
  u4_log "Downloading OldUnreal patch $tag ($name)."
  u4_download_verified "$archive" "$size" "$sha" "" "$url" \
    || u4_die "The patch download did not match the GitHub SHA-256 digest."
  u4_log "Unpacking $name onto $dest"
  u4_apply_patch_archive "$archive" "$dest"
  u4_mark_patch "$dest" "$tag"
  u4_log "Installed OldUnreal patch $tag."
}

ensure_service_user() {
  if id ut2004 >/dev/null 2>&1; then
    return 0
  fi
  local shell=/usr/sbin/nologin
  [[ -x $shell ]] || shell=/bin/false
  useradd --system --create-home --home-dir /opt/ut2004 --shell "$shell" ut2004
}

install_runtime() {
  local service_user=$1
  local service_group
  service_group=$(id -gn "$service_user")
  local runtime=/opt/ut2004/server
  mkdir -p -- "$runtime/linux/lib" "$runtime/config"
  cp -f -- "$SCRIPT_DIR/setup.sh" "$SCRIPT_DIR/start-server.sh" "$SCRIPT_DIR/stop-server.sh" \
    "$SCRIPT_DIR/join-server.sh" "$SCRIPT_DIR/firewall.sh" "$runtime/linux/"
  cp -f -- "$SCRIPT_DIR/lib/common.sh" "$runtime/linux/lib/"
  chmod 755 "$runtime/linux/"*.sh
  chmod 644 "$runtime/linux/lib/common.sh"
  local root
  root=$(u4_project_root)
  cp -f -- "$root/config/HomeServer.ini.template" "$root/config/HomeUser.ini.template" "$runtime/config/"
  mkdir -p -- "$runtime/config/presets"
  cp -f -- "$root/config/presets/"*.conf "$runtime/config/presets/"
  if [[ ! -f $runtime/config/server.conf ]]; then
    cp -f -- "$root/config/server.conf" "$runtime/config/server.conf"
  fi
  chown -R root:"$service_group" "$runtime"
  chmod 750 "$runtime" "$runtime/linux" "$runtime/config" "$runtime/linux/lib"
  chmod 640 "$runtime/config/server.conf" "$runtime/config/"*.template "$runtime/config/presets/"*.conf
  chmod 750 "$runtime/config/presets"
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
  local protect_home="ProtectHome=true"
  case $install in
    /home/*) protect_home="ProtectHome=false" ;;
  esac
  local unit=/etc/systemd/system/ut2004.service
  cat >"$unit" <<EOF
[Unit]
Description=Unreal Tournament 2004 dedicated server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=$service_user
Group=$service_group
Environment=UT2004_CONFIG_DIR=$config_dir
Environment=UT2004_PROJECT_ROOT=$(dirname -- "$config_dir")
Environment=HOME=/opt/ut2004
WorkingDirectory=$install
ExecStart=$start_script
Restart=on-failure
RestartSec=5
StartLimitIntervalSec=120
StartLimitBurst=4
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ReadWritePaths=$install /opt/ut2004
$protect_home

[Install]
WantedBy=multi-user.target
EOF
  if command -v systemctl >/dev/null 2>&1; then
    systemctl daemon-reload || u4_log "systemd did not reload. The unit file is $unit."
    systemctl enable ut2004.service || u4_log "Could not enable ut2004.service."
  fi
}

main() {
  local arch
  arch=$(uname -m)
  case $arch in
    x86_64 | amd64 | aarch64 | arm64) ;;
    *) u4_die "This Linux setup installs the OldUnreal 64-bit patch. This machine is $arch." ;;
  esac

  accept_tos
  install_deps
  local dest
  if [[ -n $INSTALL_PATH ]]; then
    dest=$(mkdir -p -- "$INSTALL_PATH" && cd -- "$INSTALL_PATH" && pwd)
  else
    dest=/opt/ut2004/game
  fi
  if u4_is_install "$dest"; then
    u4_log "Using existing install: $dest"
    apply_patch "$dest"
  else
    if [[ -d $dest ]] && [[ -n $(find "$dest" -mindepth 1 -maxdepth 1 -print -quit) ]] && ! u4_is_install "$dest"; then
      u4_die "$dest is not empty and is not a UT2004 install."
    fi
    local parent
    parent=$(dirname -- "$dest")
    mkdir -p -- "$parent"
    local free
    free=$(free_kb "$parent")
    if [[ -n $free && $free -lt 15000000 ]]; then
      u4_die "Need about 15 GB free on $parent. Found ${free} KB."
    fi
    local cache=${UT2004_CACHE_DIR:-/var/cache/ut2004-server}
    mkdir -p -- "$cache"
    local iso
    iso=$(obtain_iso "$cache")
    mkdir -p -- "$dest"
    install_from_iso "$iso" "$dest"
    apply_patch "$dest"
    u4_is_install "$dest" || u4_die "The install finished but UCC or the maps are missing in $dest."
    u4_log "Installed UT2004 at $dest"
  fi

  ensure_service_user
  chown -R ut2004:ut2004 "$dest" || true

  local runtime config_dir
  runtime=$(install_runtime ut2004)
  config_dir=$runtime/config
  export UT2004_CONFIG_DIR=$config_dir
  export UT2004_PROJECT_ROOT=$runtime
  if [[ -f $config_dir/local.env ]]; then
    u4_load_conf_file "$config_dir/local.env" local
  fi
  LOCAL_CONF[UT_INSTALL]=$dest
  u4_ensure_passwords "$config_dir/local.env"
  LOCAL_CONF[UT_INSTALL]=$dest
  u4_write_local_env "$config_dir/local.env"
  local group
  group=$(id -gn ut2004)
  chown root:"$group" "$config_dir/local.env"
  chmod 640 "$config_dir/local.env"

  u4_load_conf_file "$config_dir/server.conf" server
  local ucc sysdir
  ucc=$(u4_find_ucc "$dest") || u4_die "Could not find UCC in $dest."
  sysdir=$(dirname -- "$ucc")
  u4_install_smarter_bots "$sysdir"
  u4_render_files "$sysdir" "SDLDrv.SDLClient" >/dev/null
  chown ut2004:"$group" "$sysdir/HomeServer.ini" "$sysdir/HomeUser.ini" || true
  if [[ -f $sysdir/SmarterBots.u ]]; then
    chown ut2004:"$group" "$sysdir/SmarterBots.u" "$sysdir/SmarterBots.ucl" || true
  fi

  write_unit ut2004 "$group" "$dest" "$config_dir" "$runtime/linux/start-server.sh"

  if ((APPLY_FIREWALL)); then
    UT2004_CONFIG_DIR=$config_dir "$runtime/linux/firewall.sh" --apply || u4_log "Firewall step did not complete. The commands are in the README."
  else
    u4_log "Firewall was not changed. See the README, or re-run with --apply-firewall."
    UT2004_CONFIG_DIR=$config_dir "$runtime/linux/firewall.sh" || true
  fi

  if command -v systemctl >/dev/null 2>&1; then
    systemctl restart ut2004.service || u4_log "The service did not start. Check: journalctl -u ut2004 -e"
  else
    u4_log "systemd is not available. Start the server with $runtime/linux/start-server.sh"
  fi

  if ((SHOW_PASSWORDS)) || [[ ${LOCAL_CONF[PASSWORDS_SHOWN]-0} != "1" ]]; then
    u4_print_passwords "$config_dir/local.env"
    LOCAL_CONF[PASSWORDS_SHOWN]=1
    u4_write_local_env "$config_dir/local.env"
    chown root:"$group" "$config_dir/local.env"
    chmod 640 "$config_dir/local.env"
  fi

  cat <<EOF
Server service: ut2004
Game folder: $dest
Config: $config_dir/server.conf
Stop:  sudo systemctl stop ut2004
Log:   journalctl -u ut2004 -e
The game log is also $sysdir/HomeServer.log
EOF
}

main "$@"
