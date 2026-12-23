#!/usr/bin/env bash
# Install the official ET: Legacy Linux archive and the freeware Enemy
# Territory game data, then register a systemd service that runs the
# dedicated server as an unprivileged user.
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

  --install-path PATH   Install into this folder instead of /opt/etlegacy/game
  --accept-tos          Accept the download terms without a prompt
  --show-passwords      Print the saved passwords again
  --apply-firewall      Add a ufw rule for UDP 27960 (does not enable ufw)
  -h, --help            Show this help

Downloads ET: Legacy from etlegacy.com and the original Enemy Territory
game data from Splash Damage. Checksums are verified before anything is
unpacked. The dedicated server is the native etlded.x86_64 binary.
EOF
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --install-path)
      INSTALL_PATH=${2:-}
      [[ -n $INSTALL_PATH ]] || et_die "--install-path needs a folder."
      shift 2
      ;;
    --accept-tos) ACCEPT_TOS=1; shift ;;
    --show-passwords) SHOW_PASSWORDS=1; shift ;;
    --apply-firewall) APPLY_FIREWALL=1; shift ;;
    -h | --help) usage; exit 0 ;;
    *) et_die "Unknown option: $1" ;;
  esac
done

if [[ $(id -u) -ne 0 ]]; then
  et_log "Setup needs root so it can create the etlegacy user and register systemd."
  exec sudo -- "$0" "${ORIG_ARGS[@]}"
fi

accept_tos() {
  cat <<'EOF'

ET: Legacy is free software. This setup downloads the official Linux
archive from etlegacy.com, and the freeware Enemy Territory game data
from Splash Damage:

  https://www.etlegacy.com/download
  https://www.splashdamage.com/games/wolfenstein-enemy-territory/

The ET: Legacy file is the 2.86.2 x86_64 archive, published 11 October 2026.
The game data is et260b.x86_full.zip from Splash Damage's own CDN.
Setup checks SHA-256 and does not try another site.

EOF
  if ((ACCEPT_TOS)); then
    return 0
  fi
  if [[ ! -t 0 ]]; then
    et_die "Re-run with --accept-tos to confirm the ET: Legacy and Enemy Territory downloads."
  fi
  local answer
  read -r -p "Type YES to download ET: Legacy and Enemy Territory: " answer
  [[ $answer == "YES" ]] || et_die "Installation cancelled."
}

install_deps() {
  local missing=()
  local cmd
  for cmd in curl sha256sum tar unzip; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
  done
  if ((${#missing[@]} == 0)); then
    return 0
  fi
  if command -v apt-get >/dev/null 2>&1; then
    et_log "Installing packages: curl ca-certificates unzip tar"
    apt-get update -qq
    apt-get install -y curl ca-certificates unzip tar
  fi
  et_need_cmd curl
  et_need_cmd sha256sum
  et_need_cmd tar
  et_need_cmd unzip
}

ensure_service_user() {
  if id etlegacy >/dev/null 2>&1; then
    return 0
  fi
  local shell=/usr/sbin/nologin
  [[ -x $shell ]] || shell=/bin/false
  useradd --system --create-home --home-dir /opt/etlegacy --shell "$shell" etlegacy
}

install_engine() {
  local dest=$1
  local cache=${ET_CACHE_DIR:-/var/cache/et-legacy-server}
  mkdir -p -- "$cache"
  et_log "Downloading ET: Legacy for Linux (about 88 MB)."
  et_download_verified "$cache/$ET_LINUX_NAME" "$ET_LINUX_SIZE" "$ET_LINUX_SHA256" "$ET_LINUX_URL" \
    || et_die "Could not download an ET: Legacy archive that matches the checksum."
  local stage
  stage=$(mktemp -d)
  et_log "Extracting the release."
  tar --restrict -xzf "$cache/$ET_LINUX_NAME" -C "$stage"
  [[ -d $stage/etlegacy-v2.86.2-x86_64 ]] || et_die "The archive did not contain an etlegacy-v2.86.2-x86_64 folder."
  mkdir -p -- "$dest"
  cp -a -- "$stage/etlegacy-v2.86.2-x86_64/." "$dest/"
  rm -rf -- "$stage"
  chmod 755 "$dest/etlded.x86_64" "$dest/etl.x86_64" || true
  et_has_engine "$dest" || et_die "The archive did not contain the Linux server, client, and Omni-bot."
}

install_assets() {
  local dest=$1
  local cache=${ET_CACHE_DIR:-/var/cache/et-legacy-server}
  mkdir -p -- "$cache"
  et_log "Downloading Enemy Territory game data from Splash Damage (about 263 MB). This is the slow part."
  et_download_verified "$cache/$ET_ASSETS_NAME" "$ET_ASSETS_SIZE" "$ET_ASSETS_SHA256" "$ET_ASSETS_URL" \
    || et_die "Could not download the Enemy Territory archive that matches the checksum."
  local stage unpacked run
  stage=$(mktemp -d)
  unzip -oq "$cache/$ET_ASSETS_NAME" -d "$stage"
  run=$(find "$stage" -maxdepth 1 -type f -name 'et*.run' | head -n 1)
  [[ -n $run ]] || et_die "The Splash Damage zip did not contain the Linux installer."
  chmod +x "$run"
  unpacked=$stage/unpacked
  # --nox11 stops Makeself from trying to open an xterm when there is no tty.
  "$run" --nox11 --noexec --target "$unpacked" >/dev/null
  [[ -f $unpacked/etmain/pak0.pk3 ]] || et_die "The Splash Damage installer did not contain etmain/pak0.pk3."
  mkdir -p -- "$dest/etmain"
  cp -f -- "$unpacked/etmain/pak0.pk3" "$unpacked/etmain/pak1.pk3" "$unpacked/etmain/pak2.pk3" "$dest/etmain/"
  rm -rf -- "$stage"
  et_has_paks "$dest" || et_die "The extracted pak files did not match the official Enemy Territory checksums."
}

install_runtime() {
  local service_user=$1
  local service_group
  service_group=$(id -gn "$service_user")
  local runtime=/opt/etlegacy/server
  mkdir -p -- "$runtime/linux/lib" "$runtime/config"
  cp -f -- "$SCRIPT_DIR/setup.sh" "$SCRIPT_DIR/start-server.sh" "$SCRIPT_DIR/stop-server.sh" \
    "$SCRIPT_DIR/join-server.sh" "$SCRIPT_DIR/firewall.sh" "$runtime/linux/"
  cp -f -- "$SCRIPT_DIR/lib/common.sh" "$runtime/linux/lib/"
  chmod 755 "$runtime/linux/"*.sh
  chmod 644 "$runtime/linux/lib/common.sh"
  local root
  root=$(et_project_root)
  cp -f -- "$root/config/home-server.cfg.template" "$root/config/omni-bot.cfg.template" "$runtime/config/"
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
  local unit=/etc/systemd/system/etlegacy.service
  cat >"$unit" <<EOF
[Unit]
Description=ET Legacy dedicated server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=$service_user
Group=$service_group
Environment=ET_CONFIG_DIR=$config_dir
Environment=ET_PROJECT_ROOT=$(dirname -- "$config_dir")
Environment=HOME=/opt/etlegacy
WorkingDirectory=$install
ExecStart=$start_script
Restart=on-failure
RestartSec=5
StartLimitIntervalSec=120
StartLimitBurst=4
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ReadWritePaths=$install /opt/etlegacy
$protect_home

[Install]
WantedBy=multi-user.target
EOF
  if command -v systemctl >/dev/null 2>&1; then
    systemctl daemon-reload || et_log "systemd did not reload. The unit file is $unit."
    systemctl enable etlegacy.service || et_log "Could not enable etlegacy.service."
  fi
}

main() {
  local arch
  arch=$(uname -m)
  [[ $arch == "x86_64" ]] || et_die "This Linux setup installs the x86_64 ET: Legacy build. This machine is $arch."

  accept_tos
  install_deps
  ensure_service_user
  local dest
  if [[ -n $INSTALL_PATH ]]; then
    dest=$(mkdir -p -- "$INSTALL_PATH" && cd -- "$INSTALL_PATH" && pwd)
  else
    dest=/opt/etlegacy/game
  fi
  if et_has_engine "$dest"; then
    et_log "Using existing ET: Legacy engine: $dest"
  else
    if [[ -d $dest ]] && [[ -n $(find "$dest" -mindepth 1 -maxdepth 1 -print -quit) ]] && ! et_has_engine "$dest"; then
      et_die "$dest is not empty and is not an ET: Legacy install."
    fi
    install_engine "$dest"
    et_log "Installed ET: Legacy at $dest"
  fi
  if et_has_paks "$dest"; then
    et_log "Using existing Enemy Territory pak files."
  else
    install_assets "$dest"
  fi
  et_is_install "$dest" || et_die "The install is missing the engine or the original pak files."
  chown -R etlegacy:etlegacy "$dest" || true

  local runtime config_dir
  runtime=$(install_runtime etlegacy)
  config_dir=$runtime/config
  export ET_CONFIG_DIR=$config_dir
  export ET_PROJECT_ROOT=$runtime
  if [[ -f $config_dir/local.env ]]; then
    et_load_conf_file "$config_dir/local.env" local
  fi
  LOCAL_CONF[ET_INSTALL]=$dest
  et_ensure_passwords "$config_dir/local.env"
  LOCAL_CONF[ET_INSTALL]=$dest
  et_write_local_env "$config_dir/local.env"
  local group
  group=$(id -gn etlegacy)
  chown root:"$group" "$config_dir/local.env"
  chmod 640 "$config_dir/local.env"

  et_load_conf_file "$config_dir/server.conf" server
  et_render_files "$dest"
  chown etlegacy:"$group" "$dest/etmain/home-server.cfg" "$dest/legacy/omni-bot/et/user/omni-bot.cfg" || true

  write_unit etlegacy "$group" "$dest" "$config_dir" "$runtime/linux/start-server.sh"

  if ((APPLY_FIREWALL)); then
    ET_CONFIG_DIR=$config_dir "$runtime/linux/firewall.sh" --apply || et_log "Firewall step did not complete. The commands are in the README."
  else
    et_log "Firewall was not changed. See the README, or re-run with --apply-firewall."
    ET_CONFIG_DIR=$config_dir "$runtime/linux/firewall.sh" || true
  fi

  if command -v systemctl >/dev/null 2>&1; then
    systemctl restart etlegacy.service || et_log "The service did not start. Check: journalctl -u etlegacy -e"
  else
    et_log "systemd is not available. Start the server with $runtime/linux/start-server.sh"
  fi

  if ((SHOW_PASSWORDS)) || [[ ${LOCAL_CONF[PASSWORDS_SHOWN]-0} != "1" ]]; then
    et_print_passwords "$config_dir/local.env"
    LOCAL_CONF[PASSWORDS_SHOWN]=1
    et_write_local_env "$config_dir/local.env"
    chown root:"$group" "$config_dir/local.env"
    chmod 640 "$config_dir/local.env"
  fi

  cat <<EOF
Server service: etlegacy
Game folder: $dest
Config: $config_dir/server.conf
Stop:  sudo systemctl stop etlegacy
Log:   journalctl -u etlegacy -e
The game log is also $dest/home-server/legacy/etconsole.log
EOF
}

main "$@"
