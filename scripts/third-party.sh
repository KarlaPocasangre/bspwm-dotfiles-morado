#!/usr/bin/env bash
# Downloads the third-party pieces that this repository does not redistribute.
# Versions are pinned. What is already installed is left as it is.
#
#   scripts/third-party.sh [font] [icons] [kokoro] [picom]     (default: font icons)
set -euo pipefail
NERD_VERSION=v3.5.1
NERD_SHA256=04d5e8f903693f9dd13e16f867e994834e681eb3c72c0d337a770dcda09010cf
DRACULA=de2a8edd94608ba0ac4dcf5a187af0ffaa511ebc
KOKORO=0572d874d3959add9e16a67132051e2217f2d24a
PICOM_COMMIT=a456d438d0a681365d90a8adbf0941cede41aaa9   # tag v12.5
SHARE=${HOME:?}/.local/share
TMP=$(mktemp -d); trap 'rm -rf -- "${TMP:?}"' EXIT
say() { printf '\033[1;35m::\033[0m %s\n' "$*"; }

fetch_commit() {                # fetch_commit URL COMMIT FOLDER
  git init -q "$3"
  git -C "$3" fetch -q --depth 1 "$1" "$2"
  git -C "$3" -c advice.detachedHead=false checkout -q FETCH_HEAD
}

font() {
  local d=$SHARE/fonts/JetBrainsMonoNerd
  if [[ -d $d ]]; then say "Font: already installed"; return; fi
  say "Font: JetBrainsMono Nerd Font $NERD_VERSION (7 MB)"
  curl -fL --proto '=https' -o "$TMP/font.tar.xz" \
    "https://github.com/ryanoasis/nerd-fonts/releases/download/$NERD_VERSION/JetBrainsMono.tar.xz"
  echo "$NERD_SHA256  $TMP/font.tar.xz" | sha256sum -c --quiet
  mkdir "$TMP/font"; tar -xJf "$TMP/font.tar.xz" -C "$TMP/font"
  mkdir -p "$SHARE/fonts"; mv "$TMP/font" "$d"
  fc-cache -f "$d"
}

icon_theme() {                  # icon_theme FOLDER NAME: uses the Mint icons as fallback
  mkdir -p "$SHARE/icons"
  if [[ -d $1/.git ]]; then mv "$1/.git" "$TMP/$2.git"; fi
  sed -i 's/^Inherits=.*/Inherits=Mint-Y-Purple,Mint-Y,hicolor/' "$1/index.theme"
  mv "$1" "$SHARE/icons/$2"
}

icons() {
  if [[ -d $SHARE/icons/Dracula ]]; then say "Dracula icons: already installed"; return; fi
  say "Dracula icons"
  fetch_commit https://github.com/m4thewz/dracula-icons "$DRACULA" "$TMP/dracula"
  icon_theme "$TMP/dracula" Dracula
}

kokoro() {
  if [[ -d $SHARE/icons/Kokoro-Dark ]]; then say "Kokoro icons: already installed"; return; fi
  say "Kokoro-Dark icons"
  fetch_commit https://github.com/UniCone-dev/Tomo-OS-Kokoro-Desktop "$KOKORO" "$TMP/kokoro"
  local d; d=$(find "$TMP/kokoro" -type d -name Kokoro-Dark -exec test -e '{}/index.theme' ';' -print -quit)
  [[ -n $d ]] || { echo "Kokoro-Dark not found in the download" >&2; return 1; }
  if [[ -e $TMP/kokoro/LICENSE && ! -e $d/LICENSE ]]; then cp "$TMP/kokoro/LICENSE" "$d/"; fi
  icon_theme "$d" Kokoro-Dark
}

picom() {                       # optional: animations. Without it, the packaged picom is used
  local p=$HOME/.local/opt/picom-12.5
  if [[ -x $p/bin/picom ]]; then say "picom 12.5: already installed"; return; fi
  say "picom 12.5, compiled in ~/.local/opt"
  local deps=(meson ninja-build cmake pkg-config libdrm-dev libdbus-1-dev libegl-dev libev-dev libgl-dev
    libepoxy-dev libpcre2-dev libpixman-1-dev libx11-xcb-dev libxcb1-dev libxcb-composite0-dev
    libxcb-damage0-dev libxcb-glx0-dev libxcb-image0-dev libxcb-present-dev libxcb-randr0-dev
    libxcb-render0-dev libxcb-render-util0-dev libxcb-shape0-dev libxcb-util-dev libxcb-xfixes0-dev
    libxcb-sync-dev uthash-dev)
  sudo apt-get install --no-install-recommends "${deps[@]}"
  fetch_commit https://github.com/yshui/picom "$PICOM_COMMIT" "$TMP/picom"
  meson setup "$TMP/picom/build" "$TMP/picom" --buildtype=release --prefix="$p" -Dwith_docs=false
  ninja -C "$TMP/picom/build" install
}

if (($# == 0)); then set -- font icons; fi
for what; do
  case $what in font|icons|kokoro|picom) "$what" ;; *) echo "Unknown: $what" >&2; exit 1 ;; esac
done
