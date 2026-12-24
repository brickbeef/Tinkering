#!/usr/bin/env bash
# Install or reuse a freeware Tribes 2 folder, apply the TribesNEXT patch,
# and register a systemd service that runs the dedicated server under Wine
# as an unprivileged user.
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

  --install-path PATH   Use this GameData folder (the one that contains Tribes2.exe)
  --accept-tos          Accept the download terms without a prompt
  --show-passwords      Print the saved passwords again
  --apply-firewall      Add a ufw rule for the game port (does not enable ufw)
  -h, --help            Show this help

The game is the freeware installer linked from https://www.tribesnext.com/.
The patch is downloaded from www.tribesnext.com. Checksums are verified
before anything is installed. Tribes 2 is a Windows game, so the service
runs it with Wine.

Set T2_PATCH=rc2a before setup to install the stable RC2a patch instead of
the 2025-09-22 preview. The preview is the default because it is the newest
patch and the one TribesNEXT describes as working under Wine.
EOF
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --install-path)
      INSTALL_PATH=${2:-}
      [[ -n $INSTALL_PATH ]] || t2_die "--install-path needs a folder."
      shift 2
      ;;
    --accept-tos) ACCEPT_TOS=1; shift ;;
    --show-passwords) SHOW_PASSWORDS=1; shift ;;
    --apply-firewall) APPLY_FIREWALL=1; shift ;;
    -h | --help) usage; exit 0 ;;
    *) t2_die "Unknown option: $1" ;;
  esac
done

if [[ $(id -u) -ne 0 ]]; then
  t2_log "Setup needs root so it can install packages, create the tribes2 user, and register systemd."
  exec sudo -- "$0" "${ORIG_ARGS[@]}"
fi

accept_tos() {
  cat <<'EOF'

Tribes 2 was released as freeware by Sierra and Dynamix in 2004.
This setup downloads the installer linked from the TribesNEXT home page:

  https://www.tribesnext.com/
  https://depot.tribes2.net/legacy/tribes2gsi.exe

It then downloads the TribesNEXT patch from https://www.tribesnext.com/files/.
The game installer and the patch each have their own license, shown by
their setup programs. Installing them means you accept those licenses.

Do not use a copy from a random mirror, a forum attachment, or a review.

EOF
  if ((ACCEPT_TOS)); then
    return 0
  fi
  if [[ ! -t 0 ]]; then
    t2_die "Re-run with --accept-tos to confirm the freeware download and the patch license."
  fi
  local answer
  read -r -p "Type YES to download Tribes 2 and the TribesNEXT patch: " answer
  [[ $answer == "YES" ]] || t2_die "Installation cancelled."
}

install_deps() {
  local missing=()
  local cmd
  for cmd in curl sha256sum md5sum awk unzip; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
  done
  command -v wine >/dev/null 2>&1 || missing+=("wine")
  command -v xvfb-run >/dev/null 2>&1 || missing+=("xvfb")
  if ((${#missing[@]} == 0)); then
    return 0
  fi
  if command -v apt-get >/dev/null 2>&1; then
    t2_log "Installing packages: curl ca-certificates unzip wine xvfb"
    apt-get update -qq
    apt-get install -y curl ca-certificates unzip wine xvfb || apt-get install -y curl ca-certificates unzip wine64 xvfb || true
  fi
  t2_need_cmd curl
  t2_need_cmd sha256sum
  command -v wine >/dev/null 2>&1 || t2_die "Install Wine and run setup again. Tribes 2 is a 32-bit Windows game. On Debian or Ubuntu, 'sudo dpkg --add-architecture i386' and the wine32 package are sometimes required."
  command -v xvfb-run >/dev/null 2>&1 || t2_die "Install xvfb (the xvfb-run command) and run setup again. The dedicated server is started on a virtual display."
}

cache_dir() {
  printf '%s\n' "${T2_CACHE_DIR:-/var/cache/tribes2-server}"
}

ensure_service_user() {
  if id tribes2 >/dev/null 2>&1; then
    return 0
  fi
  local shell=/usr/sbin/nologin
  [[ -x $shell ]] || shell=/bin/false
  useradd --system --create-home --home-dir /opt/tribes2 --shell "$shell" tribes2
}

run_as_service_user() {
  local user=$1
  shift
  sudo -u "$user" -H env \
    HOME=/opt/tribes2 \
    WINEPREFIX="${T2_WINEPREFIX:-/opt/tribes2/prefix}" \
    WINEDEBUG=-all \
    "$@"
}

to_windows_path() {
  local prefix=${T2_WINEPREFIX:-/opt/tribes2/prefix}
  local full=$1 rest
  [[ $full == "$prefix/drive_c/"* ]] || return 1
  rest=${full#"$prefix/drive_c/"}
  printf 'C:\\%s\n' "${rest//\//\\}"
}

init_wine() {
  local user=$1
  local prefix=${T2_WINEPREFIX:-/opt/tribes2/prefix}
  mkdir -p -- "$prefix" /opt/tribes2
  chown -R "$user:$user" /opt/tribes2
  if [[ ! -d $prefix/drive_c ]]; then
    t2_log "Creating a Wine prefix at $prefix"
    run_as_service_user "$user" wineboot -u || t2_die "Wine could not create a prefix. If this CPU needs 32-bit Wine, install wine32 and run setup again."
  fi
}

default_game_dir() {
  printf '%s\n' "${T2_GAME_DIR:-/opt/tribes2/game}"
}

find_existing() {
  if [[ -n $INSTALL_PATH ]]; then
    if t2_is_install "$INSTALL_PATH"; then
      printf '%s\n' "$INSTALL_PATH"
      return 0
    fi
    return 1
  fi
  local dest envf saved
  dest=$(default_game_dir)
  if t2_is_install "$dest"; then
    printf '%s\n' "$dest"
    return 0
  fi
  envf="$(t2_config_dir)/local.env"
  if [[ -f $envf ]]; then
    saved=$(awk -F= '$1=="T2_INSTALL" {print substr($0, index($0, "=")+1); exit}' "$envf")
    if [[ -n $saved && $saved == "$dest" ]] && t2_is_install "$saved"; then
      printf '%s\n' "$saved"
      return 0
    fi
  fi
  return 1
}

run_installer() {
  local user=$1 exe=$2
  shift 2
  local log
  log="$(cache_dir)/installer.log"
  mkdir -p -- "$(cache_dir)"
  # Wise and NSIS installers can sit on a dialog. Do not wait forever.
  if ! run_as_service_user "$user" timeout 20m xvfb-run -a wine "$exe" "$@" >"$log" 2>&1; then
    t2_log "The installer did not finish on its own. The log is $log."
    return 1
  fi
}

install_game() {
  local user=$1
  local cache prefix stage flat
  cache=$(cache_dir)
  prefix=${T2_WINEPREFIX:-/opt/tribes2/prefix}
  mkdir -p -- "$cache"
  t2_log "Downloading the freeware Tribes 2 installer (about 539 MB). This is the slow part."
  t2_download_verified "$cache/$T2_GAME_NAME" "$T2_GAME_SIZE" "$T2_GAME_SHA256" "$T2_GAME_MD5" "$T2_GAME_URL" \
    || t2_die "Could not download a Tribes 2 installer that matches the checksum."
  # Wise /X extracts the cabinet. The path is inside the prefix so it has no spaces.
  flat=$prefix/drive_c/t2flat
  stage=$prefix/drive_c/t2game
  rm -rf -- "$flat" "$stage"
  mkdir -p -- "$flat" "$stage"
  chown -R "$user:$user" "$prefix"
  t2_log "Extracting the game (Wise /X). This does not open the setup wizard."
  run_installer "$user" "$cache/$T2_GAME_NAME" /X 'C:\t2flat' \
    || t2_die "The Wise extract did not finish. The log is $cache/installer.log."
  t2_apply_wise_layout "$flat" "$stage"
  chown -R "$user:$user" "$stage"
  printf '%s\n' "$stage"
}

apply_patch() {
  local user=$1 dest=$2
  local choice spec url size sha md5 name id current
  choice=$(t2_patch_choice)
  spec=$(t2_patch_spec)
  IFS=$'\t' read -r url size sha md5 name id <<<"$spec"
  current=$(t2_installed_patch_id "$dest" || true)
  if [[ $current == "$id" ]] && t2_patch_present "$dest" "$choice"; then
    t2_log "Patch $id is already installed."
    return 0
  fi
  if [[ $choice == "rc2a" ]]; then
    t2_log "RC2a is the patch the website calls stable. Under Wine it has needed a replacement Ruby DLL since 2009. The 2025 preview is the build TribesNEXT describes as working on Wine."
  fi
  local cache
  cache=$(cache_dir)
  mkdir -p -- "$cache"
  t2_log "Downloading TribesNEXT patch $id ($name)."
  t2_download_verified "$cache/$name" "$size" "$sha" "$md5" "$url" \
    || t2_die "The patch download did not match the checksum."
  # NSIS /D sets the install folder and must be the last argument, without quotes.
  # The installer runs inside Wine, so the folder has to be a drive_c path.
  local win_dest dir_arg
  win_dest=$(to_windows_path "$dest") || t2_die "$dest is outside the Wine prefix. Put GameData under ${T2_WINEPREFIX:-/opt/tribes2/prefix}/drive_c so the patch installer can see it."
  dir_arg="/D=${win_dest}"
  t2_log "Applying the patch to $win_dest"
  run_installer "$user" "$cache/$name" /S "$dir_arg" \
    || t2_die "The patch installer did not finish. The log is $cache/installer.log."
  if ! t2_patch_present "$dest" "$choice"; then
    t2_die "The patch installer did not put its files in $dest. Run it once on a desktop and point it at that folder, then run setup again."
  fi
  t2_mark_patch "$dest" "$id"
  t2_log "Installed TribesNEXT patch $id."
}

install_runtime() {
  local service_user=$1
  local service_group
  service_group=$(id -gn "$service_user")
  local runtime=/opt/tribes2/server
  mkdir -p -- "$runtime/linux/lib" "$runtime/config"
  cp -f -- "$SCRIPT_DIR/setup.sh" "$SCRIPT_DIR/start-server.sh" "$SCRIPT_DIR/stop-server.sh" \
    "$SCRIPT_DIR/join-server.sh" "$SCRIPT_DIR/firewall.sh" "$runtime/linux/"
  cp -f -- "$SCRIPT_DIR/lib/common.sh" "$runtime/linux/lib/"
  chmod 755 "$runtime/linux/"*.sh
  chmod 644 "$runtime/linux/lib/common.sh"
  local root
  root=$(t2_project_root)
  cp -f -- "$root/config/ServerPrefs.cs.template" "$root/config/autoexec.cs.template" \
    "$root/config/wise-layout.txt" "$runtime/config/"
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
  local service_user=$1 service_group=$2 install=$3 config_dir=$4 start_script=$5 prefix=$6
  local protect_home="ProtectHome=true"
  case $install in
    /home/*) protect_home="ProtectHome=false" ;;
  esac
  local unit=/etc/systemd/system/tribes2.service
  cat >"$unit" <<EOF
[Unit]
Description=Tribes 2 dedicated server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=$service_user
Group=$service_group
Environment=T2_CONFIG_DIR=$config_dir
Environment=T2_PROJECT_ROOT=$(dirname -- "$config_dir")
Environment=T2_WINEPREFIX=$prefix
Environment=WINEPREFIX=$prefix
Environment=WINEDEBUG=-all
Environment=HOME=/opt/tribes2
ExecStart=$start_script
Restart=on-failure
RestartSec=5
StartLimitIntervalSec=120
StartLimitBurst=4
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ReadWritePaths="$install" /opt/tribes2
$protect_home

[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload
  systemctl enable tribes2.service
}

main() {
  accept_tos
  install_deps
  ensure_service_user
  init_wine tribes2

  if [[ -n $INSTALL_PATH ]] && ! t2_is_install "$INSTALL_PATH"; then
    t2_die "$INSTALL_PATH does not contain Tribes2.exe and a base folder."
  fi
  local dest="" staged="" final
  final=$(default_game_dir)
  if dest=$(find_existing); then
    t2_log "Using existing install: $dest"
    # The patch installer only accepts a drive_c path with no spaces.
    if [[ $dest != ${T2_WINEPREFIX:-/opt/tribes2/prefix}/drive_c/* ]]; then
      staged=${T2_WINEPREFIX:-/opt/tribes2/prefix}/drive_c/t2game
      rm -rf -- "$staged"
      mkdir -p -- "$staged"
      cp -a -- "$dest/." "$staged/"
      chown -R tribes2:tribes2 "$staged"
      apply_patch tribes2 "$staged"
      rm -rf -- "$dest"
      mkdir -p -- "$dest"
      cp -a -- "$staged/." "$dest/"
    else
      apply_patch tribes2 "$dest"
    fi
  else
    staged=$(install_game tribes2)
    t2_log "Laying out GameData."
    apply_patch tribes2 "$staged"
    rm -rf -- "$final"
    mkdir -p -- "$final"
    cp -a -- "$staged/." "$final/"
    dest=$final
    t2_log "Installed Tribes 2 at $dest"
  fi
  t2_is_install "$dest" || t2_die "No Tribes 2 install at $dest."
  if [[ $dest == /opt/tribes2/* ]]; then
    chown -R tribes2:tribes2 "$dest"
  fi

  local runtime config_dir
  runtime=$(install_runtime tribes2)
  config_dir=$runtime/config
  export T2_CONFIG_DIR=$config_dir
  export T2_PROJECT_ROOT=$runtime
  if [[ -f $config_dir/local.env ]]; then
    t2_load_conf_file "$config_dir/local.env" local
  fi
  LOCAL_CONF[T2_INSTALL]=$dest
  LOCAL_CONF[T2_PATCH]=$(t2_patch_choice)
  t2_ensure_passwords "$config_dir/local.env"
  LOCAL_CONF[T2_INSTALL]=$dest
  LOCAL_CONF[T2_PATCH]=$(t2_patch_choice)
  t2_write_local_env "$config_dir/local.env"
  local group
  group=$(id -gn tribes2)
  chown root:"$group" "$config_dir/local.env"
  chmod 640 "$config_dir/local.env"
  chown -R root:"$group" "$runtime"
  chmod 750 "$runtime/linux/"*.sh
  chmod 640 "$config_dir/local.env"

  t2_load_conf_file "$config_dir/server.conf" server
  T2_CACHE_DIR=$(cache_dir) t2_install_advbots "$dest"
  t2_render_files "$dest" >/dev/null
  chown -R tribes2:"$group" "$(t2_mod_dir "$dest")" || true

  local prefix=${T2_WINEPREFIX:-/opt/tribes2/prefix}
  write_unit tribes2 "$group" "$dest" "$config_dir" "$runtime/linux/start-server.sh" "$prefix"

  if ((APPLY_FIREWALL)); then
    "$runtime/linux/firewall.sh" --apply || t2_log "Firewall step did not complete. The commands are in the README."
  else
    t2_log "Firewall was not changed. See the README, or re-run with --apply-firewall."
    T2_CONFIG_DIR=$config_dir "$runtime/linux/firewall.sh" || true
  fi

  systemctl restart tribes2.service || t2_log "The service did not start. Check: journalctl -u tribes2 -e"

  if ((SHOW_PASSWORDS)) || [[ ${LOCAL_CONF[PASSWORDS_SHOWN]} != "1" ]]; then
    t2_print_passwords "$config_dir/local.env"
    LOCAL_CONF[PASSWORDS_SHOWN]=1
    t2_write_local_env "$config_dir/local.env"
    chown root:"$group" "$config_dir/local.env"
    chmod 640 "$config_dir/local.env"
  fi

  cat <<EOF
Server service: tribes2
Game folder: $dest
Wine prefix: $prefix
Config: $config_dir/server.conf
Stop:  sudo systemctl stop tribes2
Log:   journalctl -u tribes2 -e
EOF
}

main "$@"
