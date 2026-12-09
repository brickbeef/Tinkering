#!/usr/bin/env bash
# Ask the dedicated server to exit, then force it if it stays up.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

sauer_read_server_config
install=$(sauer_local SAUER_INSTALL)
pidfile=$(sauer_pid_file "$install")
if [[ ! -f $pidfile ]]; then
  sauer_log "No pid file. If systemd is running the server: sudo systemctl stop sauerbraten"
  exit 0
fi
pid=$(tr -d '[:space:]' <"$pidfile" || true)
if [[ -z $pid ]] || ! kill -0 "$pid" 2>/dev/null; then
  rm -f -- "$pidfile"
  sauer_log "Server is not running."
  exit 0
fi
kill -TERM "$pid" 2>/dev/null || true
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
  if ! kill -0 "$pid" 2>/dev/null; then
    rm -f -- "$pidfile"
    sauer_log "Server stopped."
    exit 0
  fi
  sleep 1
done
kill -KILL "$pid" 2>/dev/null || true
rm -f -- "$pidfile"
sauer_log "Server stopped."
