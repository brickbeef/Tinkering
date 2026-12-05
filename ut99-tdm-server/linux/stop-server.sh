#!/usr/bin/env bash
# Ask the dedicated server to exit, then force it if it stays up.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

ut_read_server_config
install=$(ut_local UT_INSTALL)
ucc=$(ut_find_ucc "$install") || ut_die "Could not find ucc in $install."
pidfile=$(ut_pid_file "$ucc")
if [[ ! -f $pidfile ]]; then
  ut_log "No pid file. If systemd is running the server: sudo systemctl stop ut99-tdm"
  exit 0
fi
pid=$(tr -d '[:space:]' <"$pidfile" || true)
if [[ -z $pid ]] || ! kill -0 "$pid" 2>/dev/null; then
  rm -f -- "$pidfile"
  ut_log "Server is not running."
  exit 0
fi
kill -TERM "$pid" 2>/dev/null || true
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
  if ! kill -0 "$pid" 2>/dev/null; then
    rm -f -- "$pidfile"
    ut_log "Server stopped."
    exit 0
  fi
  sleep 1
done
kill -KILL "$pid" 2>/dev/null || true
rm -f -- "$pidfile"
ut_log "Server stopped."
