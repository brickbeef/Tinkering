#!/usr/bin/env bash
# Show, and optionally add, the UDP rules the dedicated server needs.
# This never enables ufw and never flushes iptables.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

APPLY=0
if [[ ${1:-} == "--apply" ]]; then
  APPLY=1
elif [[ -n ${1:-} ]]; then
  sauer_die "Usage: firewall.sh [--apply]"
fi

if [[ -f $(sauer_config_dir)/server.conf ]]; then
  sauer_load_conf_file "$(sauer_config_dir)/server.conf" server
fi

port=$(sauer_cfg port 28785)
info=$(sauer_info_port)

cat <<EOF
Sauerbraten listens on UDP $port (the game) and UDP $info (server info and pings).
The LAN server browser also uses UDP 28784. This setup does not open 28784.
Join connects straight to the game port, so the browser port is not required.

ufw (append rules; this script will not run 'ufw enable'):
  ufw allow proto udp from any to any port ${port}:${info} comment 'Sauerbraten server'

iptables (append; do not flush existing rules):
  iptables -A INPUT -p udp --dport ${port}:${info} -j ACCEPT
EOF

if ((APPLY)); then
  if [[ $(id -u) -ne 0 ]]; then
    sauer_die "Adding firewall rules needs root."
  fi
  if ! command -v ufw >/dev/null 2>&1; then
    sauer_die "ufw is not installed. Use the iptables line above if you manage the firewall that way."
  fi
  ufw allow proto udp from any to any port "${port}:${info}" comment "Sauerbraten server"
  status_text=$(ufw status || true)
  if printf '%s\n' "$status_text" | grep -q "Status: inactive"; then
    sauer_log "The rule was added, but ufw is inactive, so it is not enforced yet."
    sauer_log "Do not enable ufw on a remote machine until you know SSH is allowed."
  else
    sauer_log "ufw rule added."
  fi
fi
