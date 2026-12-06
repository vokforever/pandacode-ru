#!/usr/bin/env bash
# Build a Russian PandaCode AppImage from an upstream tag.
#
# Usage:
#   ./scripts/build-ru.sh v0.3.173
#   ./scripts/build-ru.sh main
#
# Environment:
#   PANDACODE_SRC   checkout directory (default: ~/.cache/pandacode-ru/src-<tag>)
#   OUT_DIR         output directory (default: <package>/dist)
#   REUSE=1         keep an existing checkout and node_modules
#
# Requirements: Node.js 22, Rust stable, the Tauri Linux prerequisites
# (libwebkit2gtk-4.1-dev, libsoup-3.0-dev, libgtk-3-dev, libayatana-appindicator3-dev,
# librsvg2-dev, build-essential) and network access to GitHub/npm.
set -euo pipefail

TAG="${1:-main}"
PACKAGE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${OUT_DIR:-$PACKAGE/dist}"
SRC="${PANDACODE_SRC:-$HOME/.cache/pandacode-ru/src-${TAG//\//-}}"
INJECT="$PACKAGE/src/inject.mjs"

command -v node >/dev/null || { echo "node is required" >&2; exit 1; }
command -v npm >/dev/null || { echo "npm is required" >&2; exit 1; }
command -v cargo >/dev/null || { echo "cargo is required" >&2; exit 1; }

if [[ -d "$SRC/.git" ]]; then
  if [[ "${REUSE:-0}" == "1" ]]; then
    echo "==> reusing $SRC"
  else
    echo "==> updating $SRC"
    git -C "$SRC" fetch --depth 1 origin "$TAG"
    git -C "$SRC" checkout --detach FETCH_HEAD
  fi
else
  echo "==> cloning aicodeking/pandacode at $TAG"
  mkdir -p "$(dirname "$SRC")"
  git clone --depth 1 --branch "$TAG" https://github.com/aicodeking/pandacode.git "$SRC"
fi

cd "$SRC"

if [[ ! -d node_modules || "${REUSE:-0}" != "1" ]]; then
  echo "==> npm ci"
  npm ci --no-audit --no-fund
fi

echo "==> building the frontend with the Russian overlay"
# Tauri runs beforeBuildCommand as a shell command in this directory. Keeping the
# upstream build command first means the overlay follows exactly the same Vite
# output that a normal build embeds.
CONFIG="{\"build\":{\"beforeBuildCommand\":\"npm run build && node '$INJECT' dist\"}}"
npx tauri build --bundles appimage --config "$CONFIG"

APPIMAGE="$(find src-tauri/target/release/bundle/appimage -maxdepth 1 -name '*.AppImage' -print -quit)"
if [[ -z "$APPIMAGE" ]]; then
  echo "No AppImage was produced. Check the Tauri build output above." >&2
  exit 1
fi

mkdir -p "$OUT_DIR"
VERSION="${TAG#v}"
OUT="$OUT_DIR/PandaCode-RU-${VERSION}-x86_64.AppImage"
cp "$APPIMAGE" "$OUT"
chmod +x "$OUT"
( cd "$OUT_DIR" && sha256sum "$(basename "$OUT")" > "$(basename "$OUT").sha256" )

echo
echo "Built: $OUT"
echo " sha256: $(cut -d' ' -f1 "$OUT.sha256")"
