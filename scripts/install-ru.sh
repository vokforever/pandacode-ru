#!/usr/bin/env bash
# Install a PandaCode RU AppImage next to the official app.
#
# Usage:
#   ./scripts/install-ru.sh dist/PandaCode-RU-0.3.173-x86_64.AppImage
#   ./scripts/install-ru.sh --replace dist/PandaCode-RU-0.3.173-x86_64.AppImage
#   ./scripts/install-ru.sh --uninstall
#
# The default keeps the official AppImage untouched and creates a second
# desktop entry. PandaCode is single-instance per app identifier, so close an
# official window before starting the RU build. Both builds share the same app
# data directory (projects, settings, agents).
set -euo pipefail

PACKAGE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PREFIX="${PREFIX:-$HOME/.local}"
OPT="$PREFIX/opt/pandacode-ru"
BIN="$OPT/PandaCode-RU.AppImage"
APPS="$PREFIX/share/applications"
ICONS="$PREFIX/share/icons/hicolor/128x128/apps"
DESKTOP="$APPS/PandaCode-RU.desktop"
OFFICIAL="$PREFIX/opt/pandacode/PandaCode-Linux-x86_64.AppImage"
BACKUP="$OFFICIAL.en-backup"

usage() {
  sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'
}

uninstall() {
  rm -f "$DESKTOP"
  rm -rf "$OPT"
  if [[ -f "$BACKUP" ]]; then
    mv "$BACKUP" "$OFFICIAL"
    echo "Restored the official AppImage from $BACKUP"
  fi
  command -v update-desktop-database >/dev/null && update-desktop-database "$APPS" || true
  echo "PandaCode RU removed."
}

REPLACE=0
if [[ "${1:-}" == "--uninstall" ]]; then
  uninstall
  exit 0
fi
if [[ "${1:-}" == "--replace" ]]; then
  REPLACE=1
  shift
fi
if [[ $# -ne 1 || ! -f "$1" ]]; then
  usage >&2
  exit 2
fi

SOURCE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
mkdir -p "$OPT" "$APPS" "$ICONS"

if [[ "$REPLACE" == "1" ]]; then
  mkdir -p "$(dirname "$OFFICIAL")"
  if [[ -f "$OFFICIAL" && ! -f "$BACKUP" ]]; then
    cp -a "$OFFICIAL" "$BACKUP"
    echo "Backed up the official AppImage to $BACKUP"
  fi
  install -m 755 "$SOURCE" "$OFFICIAL"
  # The official checksum no longer describes this file.
  rm -f "$OFFICIAL.sha256"
  echo "Installed as the main PandaCode AppImage: $OFFICIAL"
  echo "Note: PandaCode's own updater may replace this file with an English build."
  echo "Set Settings → About → Updates to Off, or rebuild after each upstream release."
  exit 0
fi

install -m 755 "$SOURCE" "$BIN"
ICON_SRC="$PREFIX/opt/pandacode/pandacode.png"
if [[ -f "$ICON_SRC" ]]; then
  cp -f "$ICON_SRC" "$ICONS/pandacode-ru.png"
  ICON="$ICONS/pandacode-ru.png"
else
  ICON="pandacode"
fi

cat > "$DESKTOP" <<EOF
[Desktop Entry]
Categories=Development;
Comment=Lightweight coding agent workspace (Russian interface)
Exec=env GDK_BACKEND=x11 GTK_CSD=0 APPIMAGE_EXTRACT_AND_RUN=1 $BIN
StartupWMClass=pandacode
Icon=$ICON
Name=PandaCode RU
Terminal=false
Type=Application
EOF

command -v update-desktop-database >/dev/null && update-desktop-database "$APPS" || true
echo "Installed: $BIN"
echo "Desktop entry: $DESKTOP"
echo "The official app is untouched. Both share $HOME/.local/share/ai.pandacode.desktop."
echo "Close an official window before starting PandaCode RU (single-instance app id)."
