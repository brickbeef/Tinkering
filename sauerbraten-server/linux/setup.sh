#!/usr/bin/env bash
# Install the official Sauerbraten release and register a systemd service
# that runs the dedicated server as an unprivileged user.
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

  --install-path PATH   Install into this folder instead of /opt/sauerbraten/game
  --accept-tos          Accept the download terms without a prompt
  --show-passwords      Print the saved passwords again
  --apply-firewall      Add a ufw rule for UDP 28785-28786 (does not enable ufw)
  -h, --help            Show this help

Downloads the Linux release from SourceForge. The checksum is verified
before the archive is unpacked. The dedicated server is the native
linux_64_server binary. It does not use Wine.
EOF
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --install-path)
      INSTALL_PATH=${2:-}
      [[ -n $INSTALL_PATH ]] || sauer_die "--install-path needs a folder."
      shift 2
      ;;
    --accept-tos) ACCEPT_TOS=1; shift ;;
    --show-passwords) SHOW_PASSWORDS=1; shift ;;
    --apply-firewall) APPLY_FIREWALL=1; shift ;;
    -h | --help) usage; exit 0 ;;
    *) sauer_die "Unknown option: $1" ;;
  esac
done

if [[ $(id -u) -ne 0 ]]; then
  sauer_log "Setup needs root so it can create the sauerbraten user and register systemd."
  exec sudo -- "$0" "${ORIG_ARGS[@]}"
fi

accept_tos() {
  cat <<'EOF'

Cube 2: Sauerbraten is free software. This setup downloads the official
Linux release from SourceForge:

  https://sourceforge.net/projects/sauerbraten/files/sauerbraten/2020_11_29/sauerbraten_2020_12_29_linux.tar.bz2

The file is the 29 December 2020 build, the latest stable Linux release.
Setup checks its SHA-256 and does not try another site.

EOF
  if ((ACCEPT_TOS)); then
    return 0
  fi
  if [[ ! -t 0 ]]; then
    sauer_die "Re-run with --accept-tos to confirm the Sauerbraten download."
  fi
  local answer
  read -r -p "Type YES to download Sauerbraten: " answer
  [[ $answer == "YES" ]] || sauer_die "Installation cancelled."
}

install_deps() {
  local missing=()
  local cmd
  for cmd in curl sha256sum tar; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
  done
  if ((${#missing[@]} == 0)); then
    return 0
  fi
  if command -v apt-get >/dev/null 2>&1; then
    sauer_log "Installing packages: curl ca-certificates bzip2"
    apt-get update -qq
    apt-get install -y curl ca-certificates bzip2
  fi
  sauer_need_cmd curl
  sauer_need_cmd sha256sum
  sauer_need_cmd tar
}

ensure_service_user() {
  if id sauerbraten >/dev/null 2>&1; then
    return 0
  fi
  local shell=/usr/sbin/nologin
  [[ -x $shell ]] || shell=/bin/false
  useradd --system --create-home --home-dir /opt/sauerbraten --shell "$shell" sauerbraten
}

install_game() {
  local dest=$1
  local cache=${SAUER_CACHE_DIR:-/var/cache/sauerbraten-server}
  mkdir -p -- "$cache"
  sauer_log "Downloading Sauerbraten for Linux (about 941 MB). This is the slow part."
  sauer_download_verified "$cache/$SAUER_LINUX_NAME" "$SAUER_LINUX_SIZE" "$SAUER_LINUX_SHA256" "$SAUER_LINUX_URL" \
    || sauer_die "Could not download a Sauerbraten archive that matches the checksum."
  local stage
  stage=$(mktemp -d)
  sauer_log "Extracting the release."
  tar --restrict -xjf "$cache/$SAUER_LINUX_NAME" -C "$stage"
  [[ -d $stage/sauerbraten ]] || sauer_die "The archive did not contain a sauerbraten folder."
  if [[ -d $dest ]]; then
    if [[ -n $(find "$dest" -mindepth 1 -maxdepth 1 -print -quit) ]] && ! sauer_is_install "$dest"; then
      rm -rf -- "$stage"
      sauer_die "$dest is not empty and is not a Sauerbraten install."
    fi
    rm -rf -- "$dest"
  fi
  mkdir -p -- "$(dirname -- "$dest")"
  mv -- "$stage/sauerbraten" "$dest"
  rm -rf -- "$stage"
  sauer_is_install "$dest" || sauer_die "The archive did not contain the Linux server and packages/base."
}

install_runtime() {
  local service_user=$1
  local service_group
  service_group=$(id -gn "$service_user")
  local runtime=/opt/sauerbraten/server
  mkdir -p -- "$runtime/linux/lib" "$runtime/config"
  cp -f -- "$SCRIPT_DIR/setup.sh" "$SCRIPT_DIR/start-server.sh" "$SCRIPT_DIR/stop-server.sh" \
    "$SCRIPT_DIR/join-server.sh" "$SCRIPT_DIR/firewall.sh" "$runtime/linux/"
  cp -f -- "$SCRIPT_DIR/lib/common.sh" "$runtime/linux/lib/"
  chmod 755 "$runtime/linux/"*.sh
  chmod 644 "$runtime/linux/lib/common.sh"
  local root
  root=$(sauer_project_root)
  cp -f -- "$root/config/server-init.cfg.template" "$root/config/home-join.cfg.template" "$runtime/config/"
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
  local unit=/etc/systemd/system/sauerbraten.service
  cat >"$unit" <<EOF
[Unit]
Description=Sauerbraten dedicated server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=$service_user
Group=$service_group
Environment=SAUER_CONFIG_DIR=$config_dir
Environment=SAUER_PROJECT_ROOT=$(dirname -- "$config_dir")
Environment=HOME=/opt/sauerbraten
WorkingDirectory=$install
ExecStart=$start_script
Restart=on-failure
RestartSec=5
StartLimitIntervalSec=120
StartLimitBurst=4
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ReadWritePaths=$install /opt/sauerbraten
$protect_home

[Install]
WantedBy=multi-user.target
EOF
  if command -v systemctl >/dev/null 2>&1; then
    systemctl daemon-reload || sauer_log "systemd did not reload. The unit file is $unit."
    systemctl enable sauerbraten.service || sauer_log "Could not enable sauerbraten.service."
  fi
}

main() {
  accept_tos
  install_deps
  ensure_service_user
  local dest
  if [[ -n $INSTALL_PATH ]]; then
    dest=$(mkdir -p -- "$INSTALL_PATH" && cd -- "$INSTALL_PATH" && pwd)
    # mkdir -p of an existing file-as-dir is wrong if the path is a file.
    # The cd above fails in that case because of set -e.
  else
    dest=/opt/sauerbraten/game
  fi
  if sauer_is_install "$dest"; then
    sauer_log "Using existing install: $dest"
  else
    install_game "$dest"
    sauer_log "Installed Sauerbraten at $dest"
  fi
  chown -R sauerbraten:sauerbraten "$dest" || true

  local runtime config_dir
  runtime=$(install_runtime sauerbraten)
  config_dir=$runtime/config
  export SAUER_CONFIG_DIR=$config_dir
  export SAUER_PROJECT_ROOT=$runtime
  if [[ -f $config_dir/local.env ]]; then
    sauer_load_conf_file "$config_dir/local.env" local
  fi
  LOCAL_CONF[SAUER_INSTALL]=$dest
  sauer_ensure_passwords "$config_dir/local.env"
  LOCAL_CONF[SAUER_INSTALL]=$dest
  sauer_write_local_env "$config_dir/local.env"
  local group
  group=$(id -gn sauerbraten)
  chown root:"$group" "$config_dir/local.env"
  chmod 640 "$config_dir/local.env"

  sauer_load_conf_file "$config_dir/server.conf" server
  # Render once so a stock server-init.cfg with updatemaster 1 is not left behind.
  # start-server.sh renders again as the service user.
  sauer_render_files "$dest"
  chown sauerbraten:"$group" "$dest/server-init.cfg" "$dest/home-join.cfg" || true

  write_unit sauerbraten "$group" "$dest" "$config_dir" "$runtime/linux/start-server.sh"

  if ((APPLY_FIREWALL)); then
    SAUER_CONFIG_DIR=$config_dir "$runtime/linux/firewall.sh" --apply || sauer_log "Firewall step did not complete. The commands are in the README."
  else
    sauer_log "Firewall was not changed. See the README, or re-run with --apply-firewall."
    SAUER_CONFIG_DIR=$config_dir "$runtime/linux/firewall.sh" || true
  fi

  if command -v systemctl >/dev/null 2>&1; then
    systemctl restart sauerbraten.service || sauer_log "The service did not start. Check: journalctl -u sauerbraten -e"
  else
    sauer_log "systemd is not available. Start the server with $runtime/linux/start-server.sh"
  fi

  if ((SHOW_PASSWORDS)) || [[ ${LOCAL_CONF[PASSWORDS_SHOWN]-0} != "1" ]]; then
    sauer_print_passwords "$config_dir/local.env"
    LOCAL_CONF[PASSWORDS_SHOWN]=1
    sauer_write_local_env "$config_dir/local.env"
    chown root:"$group" "$config_dir/local.env"
    chmod 640 "$config_dir/local.env"
  fi

  cat <<EOF
Server service: sauerbraten
Game folder: $dest
Config: $config_dir/server.conf
Stop:  sudo systemctl stop sauerbraten
Log:   journalctl -u sauerbraten -e
The game log is also $dest/server-log.txt
EOF
}

main "$@"
