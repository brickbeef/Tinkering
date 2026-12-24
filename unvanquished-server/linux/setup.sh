#!/usr/bin/env bash
# Install the official Unvanquished universal zip, then register a systemd
# service that runs the dedicated server as an unprivileged user.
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

  --install-path PATH   Install into this folder instead of /opt/unvanquished/game
  --accept-tos          Accept the download terms without a prompt
  --show-passwords      Print the saved passwords again
  --apply-firewall      Add a ufw rule for UDP 27960 (does not enable ufw)
  -h, --help            Show this help

Downloads the official Unvanquished universal zip. Checksums are verified
before anything is unpacked. The dedicated server is the native daemonded
binary. It does not use Wine. The machine needs to be x86_64.
EOF
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --install-path)
      INSTALL_PATH=${2:-}
      [[ -n $INSTALL_PATH ]] || unv_die "--install-path needs a folder."
      shift 2
      ;;
    --accept-tos) ACCEPT_TOS=1; shift ;;
    --show-passwords) SHOW_PASSWORDS=1; shift ;;
    --apply-firewall) APPLY_FIREWALL=1; shift ;;
    -h | --help) usage; exit 0 ;;
    *) unv_die "Unknown option: $1" ;;
  esac
done

if [[ $(id -u) -ne 0 ]]; then
  unv_log "Setup needs root so it can create the unvanquished user and register systemd."
  exec sudo -- "$0" "${ORIG_ARGS[@]}"
fi

accept_tos() {
  cat <<'EOF'

Unvanquished is free software. This setup downloads the official 0.56.2
universal zip, the standalone release that contains the Linux engine
and the game packages:

  https://unvanquished.net/download/
  https://dl.unvanquished.net/release/unvanquished_0.56.2.zip

The file is unvanquished_0.56.2.zip, published 12 May 2026.
Setup checks SHA-256 and SHA-512 and does not try another site.

EOF
  if ((ACCEPT_TOS)); then
    return 0
  fi
  if [[ ! -t 0 ]]; then
    unv_die "Re-run with --accept-tos to confirm the Unvanquished download."
  fi
  local answer
  read -r -p "Type YES to download Unvanquished: " answer
  [[ $answer == "YES" ]] || unv_die "Installation cancelled."
}

install_deps() {
  local missing=()
  local cmd
  for cmd in curl sha256sum sha512sum unzip; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
  done
  if ((${#missing[@]} == 0)); then
    return 0
  fi
  if command -v apt-get >/dev/null 2>&1; then
    unv_log "Installing packages: curl ca-certificates unzip coreutils"
    apt-get update -qq
    apt-get install -y curl ca-certificates unzip coreutils
  fi
  unv_need_cmd curl
  unv_need_cmd sha256sum
  unv_need_cmd sha512sum
  unv_need_cmd unzip
}

ensure_service_user() {
  if id unvanquished >/dev/null 2>&1; then
    return 0
  fi
  local shell=/usr/sbin/nologin
  [[ -x $shell ]] || shell=/bin/false
  useradd --system --create-home --home-dir /opt/unvanquished --shell "$shell" unvanquished
}

install_game() {
  local dest=$1
  local cache=${UNV_CACHE_DIR:-/var/cache/unvanquished-server}
  mkdir -p -- "$cache"
  unv_log "Downloading Unvanquished (about 598 MB). This is the slow part."
  unv_download_verified "$cache/$UNV_ZIP_NAME" "$UNV_ZIP_SIZE" "$UNV_ZIP_SHA256" "$UNV_ZIP_SHA512" "$UNV_ZIP_URL" \
    || unv_die "Could not download an Unvanquished archive that matches the checksum."
  local stage
  stage=$(mktemp -d)
  unv_log "Extracting the universal zip."
  unzip -oq "$cache/$UNV_ZIP_NAME" -d "$stage"
  [[ -d $stage/$UNV_RELEASE_DIR ]] || {
    rm -rf -- "$stage"
    unv_die "The archive did not contain an $UNV_RELEASE_DIR folder."
  }
  [[ -f $stage/$UNV_RELEASE_DIR/$UNV_LINUX_ENGINE ]] || {
    rm -rf -- "$stage"
    unv_die "The archive did not contain $UNV_LINUX_ENGINE."
  }
  [[ -d $stage/$UNV_RELEASE_DIR/pkg ]] || {
    rm -rf -- "$stage"
    unv_die "The archive did not contain the pkg folder."
  }
  mkdir -p -- "$dest"
  unzip -oq "$stage/$UNV_RELEASE_DIR/$UNV_LINUX_ENGINE" -d "$dest"
  mkdir -p -- "$dest/pkg"
  cp -a -- "$stage/$UNV_RELEASE_DIR/pkg/." "$dest/pkg/"
  rm -rf -- "$stage"
  chmod 755 "$dest/daemonded" "$dest/daemon" "$dest/nacl_loader" "$dest/nacl_helper_bootstrap" "$dest/crash_server" || true
  unv_is_install "$dest" || unv_die "The archive did not contain the Linux server, client, and game packages."
}

install_runtime() {
  local service_user=$1
  local service_group
  service_group=$(id -gn "$service_user")
  local runtime=/opt/unvanquished/server
  mkdir -p -- "$runtime/linux/lib" "$runtime/config"
  cp -f -- "$SCRIPT_DIR/setup.sh" "$SCRIPT_DIR/start-server.sh" "$SCRIPT_DIR/stop-server.sh" \
    "$SCRIPT_DIR/join-server.sh" "$SCRIPT_DIR/firewall.sh" "$runtime/linux/"
  cp -f -- "$SCRIPT_DIR/lib/common.sh" "$runtime/linux/lib/"
  chmod 755 "$runtime/linux/"*.sh
  chmod 644 "$runtime/linux/lib/common.sh"
  local root
  root=$(unv_project_root)
  cp -f -- "$root/config/server.cfg.template" "$root/config/maprotation.cfg.template" \
    "$root/config/map-default.cfg" "$root/config/default.bt" "$root/config/chatter.bt" \
    "$root/config/home_attack.bt" "$root/config/home_defend.bt" "$root/config/home_build.bt" \
    "$root/config/home_follow.bt" "$root/config/bot-orders.cfg" "$root/config/community-maps.tsv" \
    "$runtime/config/"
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
  local protect_home="ProtectHome=true"
  case $install in
    /home/*) protect_home="ProtectHome=false" ;;
  esac
  local unit=/etc/systemd/system/unvanquished.service
  cat >"$unit" <<EOF
[Unit]
Description=Unvanquished dedicated server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=$service_user
Group=$service_group
Environment=UNV_CONFIG_DIR=$config_dir
Environment=UNV_PROJECT_ROOT=$(dirname -- "$config_dir")
Environment=HOME=/opt/unvanquished
WorkingDirectory=$install
ExecStart=$start_script
Restart=on-failure
RestartSec=5
StartLimitIntervalSec=120
StartLimitBurst=4
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ReadWritePaths=$install /opt/unvanquished
$protect_home

[Install]
WantedBy=multi-user.target
EOF
  if command -v systemctl >/dev/null 2>&1; then
    systemctl daemon-reload || unv_log "systemd did not reload. The unit file is $unit."
    systemctl enable unvanquished.service || unv_log "Could not enable unvanquished.service."
  fi
}

main() {
  local arch
  arch=$(uname -m)
  [[ $arch == "x86_64" ]] || unv_die "This Linux setup installs the x86_64 Unvanquished build. This machine is $arch."

  accept_tos
  install_deps
  ensure_service_user
  local dest
  if [[ -n $INSTALL_PATH ]]; then
    dest=$(mkdir -p -- "$INSTALL_PATH" && cd -- "$INSTALL_PATH" && pwd)
  else
    dest=/opt/unvanquished/game
  fi
  if unv_is_install "$dest"; then
    unv_log "Using existing Unvanquished install: $dest"
  else
    if [[ -d $dest ]] && [[ -n $(find "$dest" -mindepth 1 -maxdepth 1 -print -quit) ]] && ! unv_has_engine "$dest"; then
      unv_die "$dest is not empty and is not an Unvanquished install."
    fi
    install_game "$dest"
    unv_log "Installed Unvanquished at $dest"
  fi
  unv_is_install "$dest" || unv_die "The install is missing the engine or the game packages."
  chown -R unvanquished:unvanquished "$dest" || true

  local runtime config_dir
  runtime=$(install_runtime unvanquished)
  config_dir=$runtime/config
  export UNV_CONFIG_DIR=$config_dir
  export UNV_PROJECT_ROOT=$runtime
  if [[ -f $config_dir/local.env ]]; then
    unv_load_conf_file "$config_dir/local.env" local
  fi
  LOCAL_CONF[UNV_INSTALL]=$dest
  unv_ensure_passwords "$config_dir/local.env"
  LOCAL_CONF[UNV_INSTALL]=$dest
  unv_write_local_env "$config_dir/local.env"
  local group
  group=$(id -gn unvanquished)
  chown root:"$group" "$config_dir/local.env"
  chmod 640 "$config_dir/local.env"

  unv_load_conf_file "$config_dir/server.conf" server
  unv_install_community_maps "$dest"
  unv_render_files "$dest"
  unv_write_client_files "$dest"
  chown -R unvanquished:"$group" "$dest/home-server" "$dest/home-client" "$dest/pkg" || true

  write_unit unvanquished "$group" "$dest" "$config_dir" "$runtime/linux/start-server.sh"

  if ((APPLY_FIREWALL)); then
    UNV_CONFIG_DIR=$config_dir "$runtime/linux/firewall.sh" --apply || unv_log "Firewall step did not complete. The commands are in the README."
  else
    unv_log "Firewall was not changed. See the README, or re-run with --apply-firewall."
    UNV_CONFIG_DIR=$config_dir "$runtime/linux/firewall.sh" || true
  fi

  if command -v systemctl >/dev/null 2>&1; then
    systemctl restart unvanquished.service || unv_log "The service did not start. Check: journalctl -u unvanquished -e"
  else
    unv_log "systemd is not available. Start the server with $runtime/linux/start-server.sh"
  fi

  if ((SHOW_PASSWORDS)) || [[ ${LOCAL_CONF[PASSWORDS_SHOWN]-0} != "1" ]]; then
    unv_print_passwords "$config_dir/local.env"
    LOCAL_CONF[PASSWORDS_SHOWN]=1
    unv_write_local_env "$config_dir/local.env"
    chown root:"$group" "$config_dir/local.env"
    chmod 640 "$config_dir/local.env"
  fi

  cat <<EOF
Server service: unvanquished
Game folder: $dest
Config: $config_dir/server.conf
Stop:  sudo systemctl stop unvanquished
Log:   journalctl -u unvanquished -e
The game log is also $dest/home-server/daemon.log
EOF
}

main "$@"
