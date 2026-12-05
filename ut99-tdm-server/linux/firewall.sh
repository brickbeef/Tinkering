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
  ut_die "Usage: firewall.sh [--apply]"
fi

if [[ -f $(ut_config_dir)/server.conf ]]; then
  ut_load_conf_file "$(ut_config_dir)/server.conf" server
fi

port=$(ut_cfg port 7777)
web=$(ut_cfg web_admin_port 8080)
q1=$((port + 1))
q2=$((port + 2))
lan=$((port + 1000))

cat <<EOF
UT99 listens on UDP $port (game), $q1 and $q2 (server browser), and $lan (LAN browser).
Do not open UDP 27900. That port is only used outbound, toward the master servers.
Do not forward the web-admin port. It stays off unless web_admin=true, and then it
should be reachable from the home LAN only.

ufw (append rules; this script will not run 'ufw enable'):
  ufw allow proto udp from any to any port ${port}:${q2} comment 'UT99 TDM'
  ufw allow proto udp from any to any port ${lan} comment 'UT99 TDM LAN query'

iptables (append; do not flush existing rules):
  iptables -A INPUT -p udp --dport ${port}:${q2} -j ACCEPT
  iptables -A INPUT -p udp --dport ${lan} -j ACCEPT
  ip6tables -A INPUT -p udp --dport ${port}:${q2} -j ACCEPT
  ip6tables -A INPUT -p udp --dport ${lan} -j ACCEPT
EOF

if ut_is_true "$(ut_cfg web_admin false)"; then
  cat <<EOF

Web admin is enabled. Allow TCP $web from the LAN and this machine only:
  ufw allow proto tcp from 127.0.0.0/8 to any port $web comment 'UT99 web admin'
  ufw allow proto tcp from 10.0.0.0/8 to any port $web comment 'UT99 web admin'
  ufw allow proto tcp from 172.16.0.0/12 to any port $web comment 'UT99 web admin'
  ufw allow proto tcp from 192.168.0.0/16 to any port $web comment 'UT99 web admin'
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
    ut_die "Adding firewall rules needs root."
  fi
  if ! command -v ufw >/dev/null 2>&1; then
    ut_die "ufw is not installed. Use the iptables lines above if you manage the firewall that way."
  fi
  ufw allow proto udp from any to any port "${port}:${q2}" comment "UT99 TDM"
  ufw allow proto udp from any to any port "$lan" comment "UT99 TDM LAN query"
  if ut_is_true "$(ut_cfg web_admin false)"; then
    ufw allow proto tcp from 127.0.0.0/8 to any port "$web" comment "UT99 web admin"
    ufw allow proto tcp from 10.0.0.0/8 to any port "$web" comment "UT99 web admin"
    ufw allow proto tcp from 172.16.0.0/12 to any port "$web" comment "UT99 web admin"
    ufw allow proto tcp from 192.168.0.0/16 to any port "$web" comment "UT99 web admin"
  fi
  status_text=$(ufw status || true)
  if printf '%s\n' "$status_text" | grep -q "Status: inactive"; then
    ut_log "Rules were added, but ufw is inactive, so they are not enforced yet."
    ut_log "Do not enable ufw on a remote machine until you know SSH is allowed."
  else
    ut_log "ufw rules added."
  fi
fi
