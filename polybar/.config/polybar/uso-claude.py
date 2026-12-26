#!/usr/bin/python3
"""Uso de Claude (5 h y semana) para la barra. Lee el menú de claude-usage-tray."""
import re, sys, time
import dbus

COLORES = {"5h": "#9dbcff", "7d": "#c8adff"}

def textos(bus):
    for n in bus.list_names():
        if not n.startswith("org.kde.StatusNotifierItem-"):
            continue
        try:
            item = bus.get_object(n, "/StatusNotifierItem")
            if item.Get("org.kde.StatusNotifierItem", "Id", dbus_interface=dbus.PROPERTIES_IFACE, timeout=3) != "claude-usage-tray":
                continue
            menu = dbus.Interface(bus.get_object(n, "/MenuBar"), "com.canonical.dbusmenu")
            _, (_, _, hijos) = menu.GetLayout(0, -1, ["label"], timeout=3)
            return [str(h[1].get("label", "")) for h in hijos]
        except dbus.DBusException:
            continue
    return []

def barra(nombre, pct):
    color = "#f7768e" if pct >= 90 else "#e0af68" if pct >= 75 else COLORES[nombre]
    n = max(0, min(6, round(pct / 100 * 6)))
    return f"{nombre} %{{F{color}}}{'━' * n}%{{F#4a5178}}{'━' * (6 - n)}%{{F-}} {pct}%"

def linea(bus):
    out = []
    for t in textos(bus):
        if m := re.match(r"(5h session|Week): (\d+)%", t):
            out.append(barra("5h" if m[1].startswith("5h") else "7d", int(m[2])))
    return "  ".join(out)

if __name__ == "__main__":
    while True:
        try:
            bus = dbus.SessionBus(private=True)
            texto = linea(bus)
            bus.close()
        except dbus.DBusException:
            texto = ""
        print(texto, flush=True)
        if "--una" in sys.argv:
            break
        time.sleep(30 if texto else 3)
