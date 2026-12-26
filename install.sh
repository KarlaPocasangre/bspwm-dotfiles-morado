#!/usr/bin/env bash
# Deploys the Morado desktop with GNU Stow. Safe to run more than once.
#
#   ./install.sh               install packages, build helpers, back up, link
#   ./install.sh --dry-run     show what would happen and change nothing
#   ./install.sh --help        all options
set -Eeuo pipefail

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
TARGET=${HOME:?}
ALL=(bspwm sxhkd picom polybar rofi dunst gtk xsettingsd icons notes)
SELECTED=()
DRY=0 APT=1 ACTION=install WALLPAPER="" VIDEO=""
BACKUP="$TARGET/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
MOVED=()

usage() {
  cat <<'H'
Usage: ./install.sh [options] [package...]

Without packages, every package is deployed.

  -n, --dry-run         print the actions without changing anything
      --no-apt          do not install system packages
      --wallpaper FILE  image used for the desktop, panels and lock screen
      --video FILE      optional animated wallpaper (mp4)
      --uninstall       remove the links (your backups are kept)
      --list            list the packages
  -h, --help            this help

Files that are in the way are moved to ~/.dotfiles-backup/<date>/, never deleted.
H
}

say()  { printf '\033[1;35m::\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
die()  { warn "$*"; exit 1; }
run()  { if ((DRY)); then printf '   would run:'; printf ' %q' "$@"; echo; else "$@"; fi; }

while (($#)); do
  case $1 in
    -n|--dry-run) DRY=1 ;;
    --no-apt) APT=0 ;;
    --wallpaper) WALLPAPER=$(realpath -e -- "${2:?--wallpaper needs a file}"); shift ;;
    --video) VIDEO=$(realpath -e -- "${2:?--video needs a file}"); shift ;;
    --uninstall) ACTION=uninstall ;;
    --list) printf '%s\n' "${ALL[@]}"; exit ;;
    -h|--help) usage; exit ;;
    -*) usage >&2; die "Unknown option: $1" ;;
    *) [[ " ${ALL[*]} " == *" $1 "* ]] || die "Unknown package: $1 (see --list)"; SELECTED+=("$1") ;;
  esac
  shift
done
((${#SELECTED[@]})) || SELECTED=("${ALL[@]}")
[[ $EUID -ne 0 ]] || die "Run it as your user, not as root; sudo is only used for apt."
has() { [[ " ${SELECTED[*]} " == *" $1 "* ]]; }

# --- System packages ---------------------------------------------------------
install_packages() {
  command -v apt-get >/dev/null || die "Only apt-based systems are supported. Install packages.txt by hand and use --no-apt."
  local wanted missing=() p
  mapfile -t wanted < <(sed 's/#.*//; s/[[:space:]]//g; /^$/d' "$REPO/packages.txt")
  for p in "${wanted[@]}"; do
    [[ $(dpkg-query -W -f='${db:Status-Status}' "$p" 2>/dev/null || true) == installed ]] || missing+=("$p")
  done
  if ((${#missing[@]} == 0)); then say "System packages: nothing to install"; return; fi
  say "System packages to install: ${missing[*]}"
  run sudo apt-get install --no-install-recommends "${missing[@]}"
}

# --- Files made on this computer (ignored by git) ----------------------------
build_helpers() {
  local d="$REPO/bspwm/.config/bspwm"
  if [[ ! -x $d/panel/ondas || $d/panel/ondas.c -nt $d/panel/ondas ]]; then
    say "Compiling panel/ondas"; run gcc -O2 -o "$d/panel/ondas" "$d/panel/ondas.c" -lm
  fi
  if [[ ! -x $d/musica/barras-musica || $d/musica/barras-musica.c -nt $d/musica/barras-musica ]]; then
    say "Compiling musica/barras-musica"
    run gcc -O2 -o "$d/musica/barras-musica" "$d/musica/barras-musica.c" -lX11 -lm -ldl
  fi
}

install_media() {               # copies $1 to $2, keeping a backup of what was there
  if [[ -e $2 ]]; then
    if cmp -s -- "$1" "$2"; then return; fi
    if [[ $2 != "$REPO"/* ]]; then set_aside "$2"; fi
  fi
  run mkdir -p -- "$(dirname -- "$2")"
  run cp -- "$1" "$2"
}

build_art() {
  local d="$REPO/bspwm/.config/bspwm" w="$TARGET/Vídeos/Fondos" f font
  if [[ -n $WALLPAPER ]]; then
    say "Preparing images from $WALLPAPER"
    run "$REPO/scripts/make-art.py" "$WALLPAPER" "$d"
    install_media "$WALLPAPER" "$w/denia-4k.jpg"
  elif [[ ! -e $d/bloqueo.png ]]; then
    say "No wallpaper given: using a plain gradient (change it later with --wallpaper)"
    run "$REPO/scripts/make-art.py" --gradient "$d"
  fi
  if [[ -n $VIDEO ]]; then
    install_media "$VIDEO" "$w/denia-hd.mp4"
    install_media "$VIDEO" "$d/bloqueo/fondo.mp4"
  fi
  for f in Regular Bold; do     # the lock screen carries its own copy of the font
    font="$TARGET/.local/share/fonts/JetBrainsMonoNerd/JetBrainsMonoNerdFont-$f.ttf"
    if [[ -e $font && ! -e $d/bloqueo/letra-$f.ttf ]]; then run cp -- "$font" "$d/bloqueo/letra-$f.ttf"; fi
  done
}

# --- Links -------------------------------------------------------------------
set_aside() {
  local rel=${1#"$TARGET"/}
  if ((DRY)); then echo "   would back up: ~/$rel"; return; fi
  mkdir -p -- "$BACKUP/$(dirname -- "$rel")"
  mv -T -- "$1" "$BACKUP/$rel"
  MOVED+=("$rel")
}

restore_on_error() {
  local rc=$? rel
  trap - ERR EXIT INT TERM
  ((rc)) || exit 0
  if ((${#MOVED[@]})); then
    warn "Something failed: putting your files back"
    for rel in "${MOVED[@]}"; do
      mkdir -p -- "$(dirname -- "$TARGET/$rel")"
      if [[ -L $TARGET/$rel ]]; then rm -- "${TARGET:?}/${rel:?}"; fi
      if [[ -e $TARGET/$rel ]]; then warn "Left in the backup, the place is taken: $BACKUP/$rel"
      else mv -T -- "$BACKUP/$rel" "$TARGET/$rel"; fi
    done
  fi
  exit "$rc"
}

clear_the_way() {               # moves aside every file that Stow would refuse to replace
  local pkg src rel dst part n=0
  for pkg in "${SELECTED[@]}"; do
    while IFS= read -r -d '' src; do
      rel=${src#"$REPO/$pkg/"}
      if [[ $rel == .stow-local-ignore || $rel == *__pycache__* ]]; then continue; fi
      dst="$TARGET/$rel"
      # A linked parent folder that leads elsewhere would make Stow stop. Say so instead of guessing.
      part=$(dirname -- "$dst")
      while [[ $part != "$TARGET" ]]; do
        if [[ -L $part ]]; then die "$part is a link to a folder. Replace it with a real folder and run this again."; fi
        part=$(dirname -- "$part")
      done
      if [[ -e $dst || -L $dst ]]; then
        if [[ -L $dst && $dst -ef $src ]]; then continue; fi
        if [[ -d $dst && ! -L $dst ]]; then die "$dst is a folder where a file is expected."; fi
        set_aside "$dst"; n=$((n + 1))
      fi
    done < <(find "$REPO/$pkg" \( -type f -o -type l \) -print0)
  done
  if ((n && DRY)); then say "$n existing files would go to $BACKUP"
  elif ((n)); then say "$n existing files moved to $BACKUP"; fi
}

link_packages() {
  say "Linking: ${SELECTED[*]}"
  # --no-folding: real folders with linked files, so state written by the
  # programs stays in ~/.config and does not end up in the repository.
  run stow --no-folding --restow --dir="$REPO" --target="$TARGET" "${SELECTED[@]}"
}

finish() {
  # picom can stop when its configuration file is moved while it is running.
  if ((PICOM_ON)); then
    sleep 1
    if ! pgrep -u "$EUID" -x picom >/dev/null; then
      say "Starting picom again"
      setsid -f "$TARGET/.config/bspwm/scripts/compositor" >/dev/null 2>&1
    fi
  fi
  if has bspwm && [[ ! -e $TARGET/.config/bspwm/panel/ciudad.json ]]; then
    say "Weather: edit ~/.config/bspwm/panel/ciudad.json with your city"
    run cp -- "$REPO/assets/ciudad.example.json" "$TARGET/.config/bspwm/panel/ciudad.json"
  fi
  if has gtk && [[ ! -e $TARGET/.themes/Morado ]]; then
    say "Creating the Morado GTK theme"; run "$REPO/bspwm/.config/bspwm/tema/crear-tema"
  fi
}

if [[ $ACTION == uninstall ]]; then
  command -v stow >/dev/null || die "stow is not installed"
  say "Removing links: ${SELECTED[*]}"
  run stow --no-folding --delete --dir="$REPO" --target="$TARGET" "${SELECTED[@]}"
  if [[ -d $TARGET/.dotfiles-backup ]]; then say "Your earlier files are in ~/.dotfiles-backup/"; fi
  exit
fi

if ((DRY)); then say "Dry run: nothing will be changed"; fi
if ((APT)); then install_packages; fi
if ! ((DRY)); then command -v stow >/dev/null || die "stow is not installed: sudo apt install stow"; fi
trap restore_on_error ERR EXIT
trap 'exit 130' INT TERM
if has bspwm; then build_helpers; build_art; fi
PICOM_ON=0
if ! ((DRY)) && has picom && [[ -x $TARGET/.config/bspwm/scripts/compositor ]] && pgrep -u "$EUID" -x picom >/dev/null; then PICOM_ON=1; fi
clear_the_way
link_packages
MOVED=()                        # linked: from here on, the backup stays where it is
finish
if ((DRY)); then say "Dry run finished: nothing was changed"
else say "Done. Log out and choose bspwm, or press Super+Shift+R if you are already in it."; fi
