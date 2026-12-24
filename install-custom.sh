#!/usr/bin/env bash
# Install the Colloid theme with the custom icons from this fork and bold
# GNOME panel icons. AppIndicator/tray icons are intentionally left untouched.
#
# Usage: ./install-custom.sh [options]
# Options are passed through to install.sh (-d, -n, -s, -t, -a, -p, -notint);
# -b/--bold is not needed (panel bold icons are always applied by this script).

set -euo pipefail

ROOT_UID=0
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
NAME=Colloid
DEST_DIR=""
uninstall=false
forward_args=()

usage() {
  cat <<'USAGE'
Usage: ./install-custom.sh [OPTION]...

Installs Colloid with the custom application icons from this fork and bold
GNOME panel/status symbolic icons. Tray/AppIndicator icons are left untouched.

Supported install.sh options (forwarded):
  -d, --dest DIR        Specify destination directory
  -n, --name NAME       Specify theme name (default: Colloid)
  -s, --scheme VARIANT  Folder color scheme variant(s)
  -t, --theme VARIANT   Folder color theme variant(s), e.g. green
  -a, --alternative     Install alternative icons
  -p, --kde-plasma      Replace Apple logo with KDE Plasma logo
  -notint, --notint     Disable Follow ColorScheme for folders on KDE Plasma
  -r, --remove, -u, --uninstall
                        Remove the installed theme(s)
  -h, --help            Show this help

Note: -b/--bold is accepted but ignored; this script always installs the
panel-only bold icon set and does not touch AppIndicator/tray icons.
USAGE
}

while [[ $# -gt 0 ]]; do
  case "${1:-}" in
    -b|--bold)
      # Always handled by this script as panel-only bold; do not let
      # install.sh copy the complete bold directory (which also changes
      # AppIndicator/tray icons).
      shift
      ;;
    -d|--dest)
      [[ $# -ge 2 ]] || { echo "ERROR: $1 needs an argument" >&2; exit 1; }
      DEST_DIR="$2"
      forward_args+=("$1" "$2")
      shift 2
      ;;
    -n|--name)
      [[ $# -ge 2 ]] || { echo "ERROR: $1 needs an argument" >&2; exit 1; }
      NAME="$2"
      forward_args+=("$1" "$2")
      shift 2
      ;;
    -r|--remove|-u|--uninstall)
      uninstall=true
      forward_args+=("$1")
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      forward_args+=("$1")
      shift
      ;;
  esac
done

if [[ -z "$DEST_DIR" ]]; then
  if [[ "$UID" -eq "$ROOT_UID" ]]; then
    DEST_DIR="/usr/share/icons"
  else
    DEST_DIR="$HOME/.local/share/icons"
  fi
elif [[ "$DEST_DIR" != /* ]]; then
  DEST_DIR="$(pwd)/$DEST_DIR"
fi

bash "$SCRIPT_DIR/install.sh" "${forward_args[@]}"

if [[ "$uninstall" == true ]]; then
  exit 0
fi

panel_bold() {
  local dir="$1"
  local wired f

  [[ -d "$dir/actions/symbolic" && -d "$dir/devices/symbolic" && -d "$dir/status/symbolic" ]] || return 0

  # Copy only the symbolic panel/status icons from bold/. Do not copy
  # bold/status/{16,22,24,32}/ or bold/apps/* (those affect tray/indicator icons).
  cp -f "$SCRIPT_DIR"/bold/actions/symbolic/*.svg "$dir/actions/symbolic/"
  cp -f "$SCRIPT_DIR"/bold/devices/symbolic/*.svg "$dir/devices/symbolic/"
  cp -f "$SCRIPT_DIR"/bold/status/symbolic/*.svg "$dir/status/symbolic/"

  # Dark variants use light-grey symbolic icons.
  if [[ "$(basename "$dir")" == *-Dark ]]; then
    sed -i 's/#363636/#dedede/g' "$dir"/actions/symbolic/*.svg "$dir"/devices/symbolic/*.svg "$dir"/status/symbolic/*.svg
  fi

  # Wi-Fi: bold/ has no network-wireless-symbolic.svg; nm-signal-100-symbolic
  # is the same Wi-Fi arcs+dot artwork in bold.
  if [[ -f "$dir/status/symbolic/nm-signal-100-symbolic.svg" ]]; then
    cp -f "$dir/status/symbolic/nm-signal-100-symbolic.svg" "$dir/devices/symbolic/network-wireless-symbolic.svg"
  fi

  # Wired: devices/symbolic shadows status/symbolic and uses a different
  # (network-tree) artwork; thicken that tree rather than replacing its design.
  wired="$dir/devices/symbolic/network-wired-symbolic.svg"
  if [[ -f "$wired" ]] && ! grep -q 'stroke-width=' "$wired"; then
    sed -i -E 's/fill="(#[0-9a-fA-F]+)"/fill="\1" stroke="\1" stroke-width="0.6" stroke-linejoin="round"/' "$wired"
  fi

  # Replace non-bold shadow symlinks in numeric directories with bold symbolic versions.
  for f in "$dir"/status/[0-9]*/audio-volume-muted-symbolic.svg; do
    [[ -e "$f" || -L "$f" ]] || continue
    rm -f "$f"
    cp -f "$dir/status/symbolic/audio-volume-muted-symbolic.svg" "$f"
  done
  for f in "$dir"/actions/[0-9]*/system-shutdown-symbolic.svg; do
    [[ -e "$f" || -L "$f" ]] || continue
    rm -f "$f"
    cp -f "$dir/status/symbolic/system-shutdown-symbolic.svg" "$f"
  done
  for f in "$dir"/actions/[0-9]*/system-lock-screen-symbolic.svg; do
    [[ -e "$f" || -L "$f" ]] || continue
    rm -f "$f"
    cp -f "$dir/actions/symbolic/system-lock-screen-symbolic.svg" "$f"
  done

  if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t "$dir" >/dev/null 2>&1 || true
  fi
}

for theme_dir in "$DEST_DIR"/"$NAME"*; do
  [[ -d "$theme_dir" && -f "$theme_dir/index.theme" ]] || continue
  case "$(basename "$theme_dir")" in
    *-Light|*-Dark) ;;
    *) continue ;;
  esac
  [[ -L "$theme_dir" ]] && continue
  panel_bold "$theme_dir"
done

for theme_dir in "$DEST_DIR"/"$NAME"*; do
  [[ -d "$theme_dir" && -f "$theme_dir/index.theme" ]] || continue
  if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t "$theme_dir" >/dev/null 2>&1 || true
  fi
done

echo "Installed Colloid with custom icons and bold GNOME panel icons."
