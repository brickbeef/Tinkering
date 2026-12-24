#!/usr/bin/env bash
# Install the official Xonotic standalone zip, then register a systemd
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

  --install-path PATH   Install into this folder instead of /opt/xonotic/game
  --accept-tos          Accept the download terms without a prompt
  --show-passwords      Print the saved password again
  --apply-firewall      Add a ufw rule for UDP 26000 (does not enable ufw)
  -h, --help            Show this help

Downloads Xonotic from dl.xonotic.org. Checksums are verified before
anything is unpacked. The dedicated server is the native
xonotic-linux64-dedicated binary.
EOF
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --install-path)
      INSTALL_PATH=${2:-}
      [[ -n $INSTALL_PATH ]] || xon_die "--install-path needs a folder."
      shift 2
      ;;
    --accept-tos) ACCEPT_TOS=1; shift ;;
    --show-passwords) SHOW_PASSWORDS=1; shift ;;
    --apply-firewall) APPLY_FIREWALL=1; shift ;;
    -h | --help) usage; exit 0 ;;
    *) xon_die "Unknown option: $1" ;;
  esac
done

if [[ $(id -u) -ne 0 ]]; then
  xon_log "Setup needs root so it can create the xonotic user and register systemd."
  exec sudo -- "$0" "${ORIG_ARGS[@]}"
fi

accept_tos() {
  cat <<'EOF'

Xonotic is free software. This setup downloads the official standalone
zip from the Xonotic download site:

  https://xonotic.org/download/
  https://dl.xonotic.org/xonotic-0.8.6.zip

The file is Xonotic 0.8.6, published 20 June 2023, still the latest
stable release. The same zip holds the Linux client and the dedicated
server. Setup checks SHA-512 and SHA-256 and does not try another site.

EOF
  if ((ACCEPT_TOS)); then
    return 0
  fi
  if [[ ! -t 0 ]]; then
    xon_die "Re-run with --accept-tos to confirm the Xonotic download."
  fi
  local answer
  read -r -p "Type YES to download Xonotic: " answer
  [[ $answer == "YES" ]] || xon_die "Installation cancelled."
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
    xon_log "Installing packages: curl ca-certificates unzip"
    apt-get update -qq
    apt-get install -y curl ca-certificates unzip
  fi
  xon_need_cmd curl
  xon_need_cmd sha256sum
  xon_need_cmd sha512sum
  xon_need_cmd unzip
}

ensure_service_user() {
  if id xonotic >/dev/null 2>&1; then
    return 0
  fi
  local shell=/usr/sbin/nologin
  [[ -x $shell ]] || shell=/bin/false
  useradd --system --create-home --home-dir /opt/xonotic --shell "$shell" xonotic
}

install_game() {
  local dest=$1
  local cache=${XON_CACHE_DIR:-/var/cache/xonotic-server}
  mkdir -p -- "$cache"
  xon_log "Downloading Xonotic (about 1182 MB). This is the slow part."
  xon_download_verified "$cache/$XON_LINUX_NAME" "$XON_LINUX_SIZE" "$XON_LINUX_SHA512" "$XON_LINUX_SHA256" "$XON_LINUX_URL" \
    || xon_die "Could not download a Xonotic archive that matches the checksum."
  local stage
  stage=$(mktemp -d)
  xon_log "Extracting the release."
  unzip -q "$cache/$XON_LINUX_NAME" -d "$stage"
  [[ -d $stage/Xonotic ]] || xon_die "The archive did not contain a Xonotic folder."
  mkdir -p -- "$dest"
  cp -a -- "$stage/Xonotic/." "$dest/"
  rm -rf -- "$stage"
  chmod 755 "$dest/xonotic-linux64-dedicated" "$dest/xonotic-linux64-sdl" "$dest/xonotic-linux64-glx" || true
  xon_is_install "$dest" || xon_die "The archive did not contain the Linux dedicated server and map pack."
}

install_runtime() {
  local service_user=$1
  local service_group
  service_group=$(id -gn "$service_user")
  local runtime=/opt/xonotic/server
  mkdir -p -- "$runtime/linux/lib" "$runtime/config"
  cp -f -- "$SCRIPT_DIR/setup.sh" "$SCRIPT_DIR/start-server.sh" "$SCRIPT_DIR/stop-server.sh" \
    "$SCRIPT_DIR/join-server.sh" "$SCRIPT_DIR/firewall.sh" "$runtime/linux/"
  cp -f -- "$SCRIPT_DIR/lib/common.sh" "$runtime/linux/lib/"
  chmod 755 "$runtime/linux/"*.sh
  chmod 644 "$runtime/linux/lib/common.sh"
  local root
  root=$(xon_project_root)
  cp -f -- "$root/config/home-server.cfg.template" "$root/config/bots-live-lobby.txt" "$runtime/config/"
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
  local unit=/etc/systemd/system/xonotic.service
  cat >"$unit" <<EOF
[Unit]
Description=Xonotic dedicated server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=$service_user
Group=$service_group
Environment=XON_CONFIG_DIR=$config_dir
Environment=XON_PROJECT_ROOT=$(dirname -- "$config_dir")
Environment=HOME=/opt/xonotic
WorkingDirectory=$install
ExecStart=$start_script
Restart=on-failure
RestartSec=5
StartLimitIntervalSec=120
StartLimitBurst=4
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ReadWritePaths=$install /opt/xonotic
$protect_home

[Install]
WantedBy=multi-user.target
EOF
  if command -v systemctl >/dev/null 2>&1; then
    systemctl daemon-reload || xon_log "systemd did not reload. The unit file is $unit."
    systemctl enable xonotic.service || xon_log "Could not enable xonotic.service."
  fi
}

main() {
  local arch
  arch=$(uname -m)
  [[ $arch == "x86_64" ]] || xon_die "This Linux setup installs the x86_64 Xonotic build. This machine is $arch."

  accept_tos
  install_deps
  ensure_service_user
  local dest
  if [[ -n $INSTALL_PATH ]]; then
    dest=$(mkdir -p -- "$INSTALL_PATH" && cd -- "$INSTALL_PATH" && pwd)
  else
    dest=/opt/xonotic/game
  fi
  if xon_is_install "$dest"; then
    xon_log "Using existing Xonotic install: $dest"
  else
    if [[ -d $dest ]] && [[ -n $(find "$dest" -mindepth 1 -maxdepth 1 -print -quit) ]] && ! xon_is_install "$dest"; then
      xon_die "$dest is not empty and is not a Xonotic install."
    fi
    install_game "$dest"
    xon_log "Installed Xonotic at $dest"
  fi
  xon_is_install "$dest" || xon_die "The install is missing the dedicated server or the map pack."
  chown -R xonotic:xonotic "$dest" || true

  local runtime config_dir
  runtime=$(install_runtime xonotic)
  config_dir=$runtime/config
  export XON_CONFIG_DIR=$config_dir
  export XON_PROJECT_ROOT=$runtime
  if [[ -f $config_dir/local.env ]]; then
    xon_load_conf_file "$config_dir/local.env" local
  fi
  LOCAL_CONF[XONOTIC_INSTALL]=$dest
  xon_ensure_passwords "$config_dir/local.env"
  LOCAL_CONF[XONOTIC_INSTALL]=$dest
  xon_write_local_env "$config_dir/local.env"
  local group
  group=$(id -gn xonotic)
  chown root:"$group" "$config_dir/local.env"
  chmod 640 "$config_dir/local.env"

  xon_load_conf_file "$config_dir/server.conf" server
  xon_render_files "$dest"
  chown -R xonotic:"$group" "$dest/home-server" || true

  write_unit xonotic "$group" "$dest" "$config_dir" "$runtime/linux/start-server.sh"

  if ((APPLY_FIREWALL)); then
    XON_CONFIG_DIR=$config_dir "$runtime/linux/firewall.sh" --apply || xon_log "Firewall step did not complete. The commands are in the README."
  else
    xon_log "Firewall was not changed. See the README, or re-run with --apply-firewall."
    XON_CONFIG_DIR=$config_dir "$runtime/linux/firewall.sh" || true
  fi

  if command -v systemctl >/dev/null 2>&1; then
    systemctl restart xonotic.service || xon_log "The service did not start. Check: journalctl -u xonotic -e"
  else
    xon_log "systemd is not available. Start the server with $runtime/linux/start-server.sh"
  fi

  if ((SHOW_PASSWORDS)) || [[ ${LOCAL_CONF[PASSWORDS_SHOWN]-0} != "1" ]]; then
    xon_print_passwords "$config_dir/local.env"
    LOCAL_CONF[PASSWORDS_SHOWN]=1
    xon_write_local_env "$config_dir/local.env"
    chown root:"$group" "$config_dir/local.env"
    chmod 640 "$config_dir/local.env"
  fi

  cat <<EOF
Server service: xonotic
Game folder: $dest
Config: $config_dir/server.conf
Stop:  sudo systemctl stop xonotic
Log:   journalctl -u xonotic -e
The game log is also $dest/home-server/data/server.log
EOF
}

main "$@"
