"""Iconos del tema puesto con scripts/iconos, para usarlos en QML como image://icono/NOMBRE"""
import glob, os, urllib.parse
from PyQt5.QtCore import QSize
from PyQt5.QtGui import QIcon
from PyQt5.QtQuick import QQuickImageProvider

CASA = os.path.expanduser("~")
TEMA_ICONOS = "Mint-Y-Purple"
for _l in open(CASA + "/.config/xsettingsd/xsettingsd.conf"):
    if _l.startswith("Net/IconThemeName"):
        TEMA_ICONOS = _l.split('"')[1]


class Iconos(QQuickImageProvider):
    def __init__(self):
        super().__init__(QQuickImageProvider.Pixmap)

    def requestPixmap(self, nombre, pedido):
        n = urllib.parse.unquote(nombre)
        propio = f"{CASA}/.local/share/icons/hicolor/scalable/apps/{n}.svg"
        if os.path.exists(propio):
            n = propio                              # iconos hechos por nosotras, como el de Claude
        t = pedido if pedido.width() > 0 else QSize(44, 44)
        if not n.startswith("/") and not glob.glob(f"/usr/share/icons/Mint-Y*/apps/*/{n}.*") \
                and not glob.glob(f"{CASA}/.local/share/icons/{TEMA_ICONOS}/scalable/*/{n}.svg"):
            # Qt acorta "brave-origin" a "brave" antes de mirar los iconos propios del programa
            n = next(iter(glob.glob(f"/usr/share/icons/hicolor/128x128/apps/{n}.png")), n)
        i = QIcon(n) if n.startswith("/") else QIcon.fromTheme(n)
        if i.isNull():
            i = QIcon.fromTheme("application-x-executable")
        p = i.pixmap(t)
        if TEMA_ICONOS == "Kokoro-Dark" and os.path.exists(f"{CASA}/.local/share/icons/{TEMA_ICONOS}/scalable/apps/{n}.svg"):
            g = i.pixmap(t * 1.2)                   # estos dibujos traen margen: se amplían y se recorta
            p = g.copy((g.width() - t.width()) // 2, (g.height() - t.height()) // 2, t.width(), t.height())
        return p, p.size()


def empezar():
    QIcon.setThemeSearchPaths([CASA + "/.local/share/icons", CASA + "/.icons", CASA + "/.local/share/flatpak/exports/share/icons",
                               "/var/lib/flatpak/exports/share/icons", "/usr/share/icons", "/usr/share/pixmaps"])
    QIcon.setThemeName(TEMA_ICONOS)
