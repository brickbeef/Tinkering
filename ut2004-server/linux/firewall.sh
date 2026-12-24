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
  u4_die "Usage: firewall.sh [--apply]"
fi

if [[ -f $(u4_config_dir)/server.conf ]]; then
  u4_load_conf_file "$(u4_config_dir)/server.conf" server
fi

port=$(u4_cfg port 7777)
web=$(u4_cfg web_admin_port 8080)
query=$((port + 1))
gamespy=$((port + 10))

cat <<EOF
UT2004 listens on UDP $port (game), $query (query), $gamespy (old GameSpy query), and 10777 (LAN query).
Do not open TCP 28902. That port is only used outbound, when the server talks to a master server.
Do not forward the web-admin port. It stays off unless web_admin=true, and then it
should be reachable from the home LAN only.

ufw (append rules; this script will not run 'ufw enable'):
  ufw allow proto udp from any to any port $port comment 'UT2004'
  ufw allow proto udp from any to any port $query comment 'UT2004 query'
  ufw allow proto udp from any to any port $gamespy comment 'UT2004 GameSpy query'
  ufw allow proto udp from any to any port 10777 comment 'UT2004 LAN query'

iptables (append; do not flush existing rules):
  iptables -A INPUT -p udp --dport $port -j ACCEPT
  iptables -A INPUT -p udp --dport $query -j ACCEPT
  iptables -A INPUT -p udp --dport $gamespy -j ACCEPT
  iptables -A INPUT -p udp --dport 10777 -j ACCEPT
EOF

if u4_is_true "$(u4_cfg web_admin false)"; then
  cat <<EOF

Web admin is enabled. Allow TCP $web from the LAN and this machine only:
  ufw allow proto tcp from 127.0.0.0/8 to any port $web comment 'UT2004 web admin'
  ufw allow proto tcp from 10.0.0.0/8 to any port $web comment 'UT2004 web admin'
  ufw allow proto tcp from 172.16.0.0/12 to any port $web comment 'UT2004 web admin'
  ufw allow proto tcp from 192.168.0.0/16 to any port $web comment 'UT2004 web admin'
  iptables -A INPUT -p tcp -s 127.0.0.0/8 --dport $web -j ACCEPT
  iptables -A INPUT -p tcp -s 10.0.0.0/8 --dport $web -j ACCEPT
  iptables -A INPUT -p tcp -s 172.16.0.0/12 --dport $web -j ACCEPT
  iptables -A INPUT -p tcp -s 192.168.0.0/16 --dport $web -j ACCEPT
EOF
else
  echo
  echo "Web admin is off. No TCP port is required."
fi

if ((APPLY)); then
  if [[ $(id -u) -ne 0 ]]; then
    u4_die "Adding firewall rules needs root."
  fi
  if ! command -v ufw >/dev/null 2>&1; then
    u4_die "ufw is not installed. Use the iptables lines above if you manage the firewall that way."
  fi
  ufw allow proto udp from any to any port "$port" comment "UT2004"
  ufw allow proto udp from any to any port "$query" comment "UT2004 query"
  ufw allow proto udp from any to any port "$gamespy" comment "UT2004 GameSpy query"
  ufw allow proto udp from any to any port 10777 comment "UT2004 LAN query"
  if u4_is_true "$(u4_cfg web_admin false)"; then
    ufw allow proto tcp from 127.0.0.0/8 to any port "$web" comment "UT2004 web admin"
    ufw allow proto tcp from 10.0.0.0/8 to any port "$web" comment "UT2004 web admin"
    ufw allow proto tcp from 172.16.0.0/12 to any port "$web" comment "UT2004 web admin"
    ufw allow proto tcp from 192.168.0.0/16 to any port "$web" comment "UT2004 web admin"
  fi
  status_text=$(ufw status || true)
  if printf '%s\n' "$status_text" | grep -q "Status: inactive"; then
    u4_log "Rules were added, but ufw is inactive, so they are not enforced yet."
    u4_log "Do not enable ufw on a remote machine until you know SSH is allowed."
  else
    u4_log "ufw rules added."
  fi
fi
