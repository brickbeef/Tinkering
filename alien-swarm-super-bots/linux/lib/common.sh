#!/usr/bin/env bash
# Shared helpers for the Alien Swarm Super Bots install on Linux / Proton.
# Safe to source. Does not install anything on its own.

# Used by install-super-bots.sh and uninstall-super-bots.sh after this file is sourced.
# shellcheck disable=SC2034
SB_APP_ID=563560
# shellcheck disable=SC2034
SB_ADDON_NAME="alien-swarm-super-bots"

sb_project_root() {
  local here
  here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
  cd -- "$here/../.." && pwd
}

sb_log_dir() {
  if [[ -n ${XDG_STATE_HOME:-} ]]; then
    printf '%s\n' "$XDG_STATE_HOME/alien-swarm-super-bots"
  else
    printf '%s\n' "$HOME/.local/state/alien-swarm-super-bots"
  fi
}

sb_log() {
  printf '%s\n' "$*" >&2
}

sb_die() {
  sb_log "error: $*"
  exit 1
}

sb_game_ok() {
  local root=$1
  [[ -n $root && -f $root/reactivedrop/GameInfo.txt ]]
}

sb_steam_roots() {
  local root
  for root in \
    "${STEAM_DIR:-}" \
    "$HOME/.steam/steam" \
    "$HOME/.local/share/Steam" \
    "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"
  do
    [[ -n $root && -d $root ]] && printf '%s\n' "$root"
  done
}

sb_library_folders() {
  local steam=$1 vdf line library
  printf '%s\n' "$steam"
  vdf=$steam/steamapps/libraryfolders.vdf
  [[ -f $vdf ]] || return 0
  while IFS= read -r line || [[ -n $line ]]; do
    if [[ $line =~ \"path\"[[:space:]]+\"([^\"]+)\" ]]; then
      library=${BASH_REMATCH[1]}
      library=${library//\\\\/\\}
      printf '%s\n' "$library"
    fi
  done <"$vdf"
}

sb_find_game() {
  local override=${1:-}
  local steam library candidate
  if [[ -n $override ]]; then
    sb_game_ok "$override" || sb_die "Install path is not an Alien Swarm: Reactive Drop folder: $override"
    printf '%s\n' "$override"
    return 0
  fi
  while IFS= read -r steam; do
    while IFS= read -r library; do
      candidate=$library/steamapps/common/Alien\ Swarm\ Reactive\ Drop
      if sb_game_ok "$candidate"; then
        printf '%s\n' "$candidate"
        return 0
      fi
    done < <(sb_library_folders "$steam")
  done < <(sb_steam_roots)
  return 1
}

sb_enable_addonlist() {
  local game=$1 name=$2 list tmp
  list=$game/reactivedrop/addonlist.txt
  tmp=$(mktemp)
  if [[ -f $list ]]; then
    grep -v "\"$name\"" "$list" >"$tmp" || true
  else
    printf '"AddonList"\n{\n}\n' >"$tmp"
  fi
  if grep -q '^}' "$tmp"; then
    awk -v name="$name" '
      BEGIN { added=0 }
      /^}/ && !added { print "\t\"" name "\"\t\"1\""; added=1 }
      { print }
    ' "$tmp" >"$list"
  else
    cat "$tmp" >"$list"
    printf '\t"%s"\t"1"\n' "$name" >>"$list"
  fi
  rm -f -- "$tmp"
}

sb_disable_addonlist() {
  local game=$1 name=$2 list tmp
  list=$game/reactivedrop/addonlist.txt
  [[ -f $list ]] || return 0
  tmp=$(mktemp)
  grep -v "\"$name\"" "$list" >"$tmp" || true
  mv -f -- "$tmp" "$list"
}
