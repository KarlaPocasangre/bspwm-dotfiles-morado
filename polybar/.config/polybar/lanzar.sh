#!/usr/bin/env bash
# Barras Morado (bspwm/barra). Si existe barra/usar-anterior, la polybar de antes.
B="$HOME/.config/bspwm/barra"
pkill -u "$UID" -f 'bspwm/barra/barra\.py$'
if [ ! -e "$B/usar-anterior" ]; then
  killall -q polybar
  while pgrep -u "$UID" -f 'bspwm/barra/barra\.py$' >/dev/null || pgrep -u "$UID" -x polybar >/dev/null; do sleep 0.1; done
  setsid "$B/barra.py" >/dev/null 2>"$XDG_RUNTIME_DIR/barra.log" </dev/null &
  exit 0
fi
for m in $(bspc query -M --names); do bspc config -m "$m" left_padding 0; bspc config -m "$m" top_padding 0; done

# Una barra por pantalla; la bandeja solo cabe en la principal.
killall -q polybar; while pgrep -u "$UID" -x polybar >/dev/null; do sleep 0.1; done
p=$(xrandr --query | awk '/ connected primary/{print $1; exit}')
[ -n "$p" ] || p=$(polybar --list-monitors | head -1 | cut -d: -f1)
for m in $(polybar --list-monitors | cut -d: -f1); do
  if [ "$m" = "$p" ]; then MONITOR=$m polybar -q principal >/dev/null 2>&1 & else MONITOR=$m polybar -q segunda >/dev/null 2>&1 & fi
done
