#!/usr/bin/env bash
# Show, and optionally add, the UDP rule the dedicated server needs.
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
  et_die "Usage: firewall.sh [--apply]"
fi

if [[ -f $(et_config_dir)/server.conf ]]; then
  et_load_conf_file "$(et_config_dir)/server.conf" server
fi

port=$(et_cfg port 27960)

cat <<EOF
ET: Legacy listens on UDP $port. That is the game port and the LAN browser port.
Do not open a TCP port. Remote console uses the same UDP port with the admin password.

ufw (append a rule; this script will not run 'ufw enable'):
  ufw allow proto udp from any to any port $port comment 'ET Legacy server'

iptables (append; do not flush existing rules):
  iptables -A INPUT -p udp --dport $port -j ACCEPT
EOF

if ((APPLY)); then
  if [[ $(id -u) -ne 0 ]]; then
    et_die "Adding firewall rules needs root."
  fi
  if ! command -v ufw >/dev/null 2>&1; then
    et_die "ufw is not installed. Use the iptables line above if you manage the firewall that way."
  fi
  ufw allow proto udp from any to any port "$port" comment "ET Legacy server"
  status_text=$(ufw status || true)
  if printf '%s\n' "$status_text" | grep -q "Status: inactive"; then
    et_log "The rule was added, but ufw is inactive, so it is not enforced yet."
    et_log "Do not enable ufw on a remote machine until you know SSH is allowed."
  else
    et_log "ufw rule added."
  fi
fi
