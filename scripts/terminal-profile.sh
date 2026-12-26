#!/usr/bin/env bash
# Adds the "Morado" profile to GNOME Terminal. Existing profiles are not touched.
set -euo pipefail
REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
BASE=/org/gnome/terminal/legacy/profiles:
command -v dconf >/dev/null || { echo "dconf-cli is missing" >&2; exit 1; }

if [[ $(dconf dump "$BASE/") == *"visible-name='Morado'"* ]]; then
  echo "The Morado profile already exists: nothing to do."
  exit
fi
id=$(cat /proc/sys/kernel/random/uuid)
list=$(dconf read "$BASE/list")
if [[ -z $list || $list == "@as []" ]]; then
  # With no list, GNOME Terminal uses one built-in profile: keep it.
  default=$(gsettings get org.gnome.Terminal.ProfilesList default | tr -d "'")
  list="['$default']"
fi
dconf load "$BASE/:$id/" < "$REPO/terminal/morado.dconf"
dconf write "$BASE/list" "${list%]}, '$id']"
echo "Morado profile added. It is used by Super+T; your default profile has not changed."
