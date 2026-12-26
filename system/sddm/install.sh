#!/usr/bin/env bash
# Optional: SDDM login screen that matches the desktop. It changes the system login.
#
#   sudo system/sddm/install.sh             install the theme (keeps the current login manager)
#   sudo system/sddm/install.sh --enable    also make SDDM the login manager from the next boot
#   sudo system/sddm/install.sh --revert    go back to LightDM from the next boot
set -euo pipefail
D=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
ART=$(cd -- "$D/../../bspwm/.config/bspwm/bloqueo" && pwd -P)
THEME=/usr/share/sddm/themes/morado
[[ $EUID -eq 0 ]] || { echo "Run it with sudo" >&2; exit 1; }

login_manager() {               # login_manager NAME BINARY
  [[ -x $2 && -e /usr/lib/systemd/system/$1.service ]] || { echo "$1 is not installed" >&2; exit 1; }
  echo "$2" > /etc/X11/default-display-manager
  ln -sf "/usr/lib/systemd/system/$1.service" /etc/systemd/system/display-manager.service
  systemctl daemon-reload
  echo "$1 will be used from the next boot."
}

case ${1:-} in
  --revert) login_manager lightdm /usr/sbin/lightdm; exit ;;
  ''|--enable) ;;
  *) echo "Unknown option: $1" >&2; exit 1 ;;
esac

command -v sddm >/dev/null || { echo "Install it first: sudo apt install sddm" >&2; exit 1; }
for f in fondo.jpg letra-Regular.ttf letra-Bold.ttf; do
  [[ -e $ART/$f ]] || { echo "Missing $f: run scripts/third-party.sh and ./install.sh first" >&2; exit 1; }
done
if [[ -e $THEME ]]; then
  mkdir -p /var/backups/morado
  cp -a "$THEME" "/var/backups/morado/sddm-$(date +%Y%m%d-%H%M%S)"
fi
install -d -m 755 "$THEME" /etc/sddm.conf.d
install -m 644 "$D"/theme/* "$ART"/fondo.jpg "$ART"/letra-*.ttf "$THEME/"
if [[ -e $ART/fondo.mp4 ]]; then install -m 644 "$ART/fondo.mp4" "$THEME/"; fi
install -m 755 "$D/login-pantallas" /usr/local/bin/login-pantallas
if [[ ! -e /etc/sddm.conf.d/morado.conf ]]; then
  printf '[Theme]\nCurrent=morado\n[X11]\nDisplayCommand=/usr/local/bin/login-pantallas\n' > /etc/sddm.conf.d/morado.conf
fi
echo "Theme installed in $THEME"
if [[ ${1:-} == --enable ]]; then login_manager sddm /usr/bin/sddm; fi
