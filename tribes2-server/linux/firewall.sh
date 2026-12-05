#!/usr/bin/env bash
# Show, and optionally add, the one UDP rule the dedicated server needs.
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
  t2_die "Usage: firewall.sh [--apply]"
fi

if [[ -f $(t2_config_dir)/server.conf ]]; then
  t2_load_conf_file "$(t2_config_dir)/server.conf" server
fi

port=$(t2_cfg port 28000)

cat <<EOF
Tribes 2 listens on UDP $port. That is the game port and the LAN browser port.
TribesNEXT's guide says this is the only port a server needs.
Do not open a TCP port. Remote admin (telnet) is not enabled.
Do not forward any port except this one, and only if you are not using Tailscale.

ufw (append a rule; this script will not run 'ufw enable'):
  ufw allow proto udp from any to any port $port comment 'Tribes 2 server'

iptables (append; do not flush existing rules):
  iptables -A INPUT -p udp --dport $port -j ACCEPT
EOF

if ((APPLY)); then
  if [[ $(id -u) -ne 0 ]]; then
    t2_die "Adding firewall rules needs root."
  fi
  if ! command -v ufw >/dev/null 2>&1; then
    t2_die "ufw is not installed. Use the iptables line above if you manage the firewall that way."
  fi
  ufw allow proto udp from any to any port "$port" comment "Tribes 2 server"
  status_text=$(ufw status || true)
  if printf '%s\n' "$status_text" | grep -q "Status: inactive"; then
    t2_log "The rule was added, but ufw is inactive, so it is not enforced yet."
    t2_log "Do not enable ufw on a remote machine until you know SSH is allowed."
  else
    t2_log "ufw rule added."
  fi
fi
