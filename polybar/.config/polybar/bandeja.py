#!/usr/bin/python3
"""Puente de bandeja: muestra en polybar los iconos modernos (StatusNotifierItem).

polybar solo entiende iconos XEmbed. claude-usage-tray no se dibuja aquí
porque la barra ya muestra sus datos (uso-claude.py).
"""
import warnings
warnings.filterwarnings("ignore")
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gdk, GdkPixbuf, GLib, Gtk
import dbus, dbus.service
from dbus.mainloop.glib import DBusGMainLoop

W = "org.kde.StatusNotifierWatcher"
I = "org.kde.StatusNotifierItem"
M = "com.canonical.dbusmenu"
P = dbus.PROPERTIES_IFACE
OCULTOS = {"claude-usage-tray"}
nada = lambda *a: None


class Icono:
    def __init__(self, bus, nombre, ruta):
        self.bus, self.nombre, self.ruta = bus, nombre, ruta
        self.obj = bus.get_object(nombre, ruta, introspect=False)
        self.menu = None
        self.icono = None
        self.props = {}
        self.senal = bus.add_signal_receiver(self.leer, dbus_interface=I, bus_name=nombre, path=ruta)
        self.leer()

    def leer(self, *_):
        self.obj.GetAll(I, dbus_interface=P, reply_handler=self.pintar, error_handler=nada)

    def pintar(self, p):
        self.props = p
        if str(p.get("Id", "")) in OCULTOS:
            return
        if self.icono is None:
            self.icono = Gtk.StatusIcon()
            self.icono.connect("activate", self.clic)
            self.icono.connect("popup-menu", self.abrir_menu)
        if p.get("IconThemePath"):
            Gtk.IconTheme.get_default().append_search_path(str(p["IconThemePath"]))
        if p.get("IconName"):
            n = str(p["IconName"])
            (self.icono.set_from_file if n.startswith("/") else self.icono.set_from_icon_name)(n)
        elif p.get("IconPixmap"):
            an, al, datos = max(p["IconPixmap"], key=lambda x: x[0])
            b = bytes(datos)
            rgba = bytearray(len(b))
            rgba[0::4], rgba[1::4], rgba[2::4], rgba[3::4] = b[1::4], b[2::4], b[3::4], b[0::4]
            self.icono.set_from_pixbuf(GdkPixbuf.Pixbuf.new_from_bytes(
                GLib.Bytes.new(bytes(rgba)), GdkPixbuf.Colorspace.RGB, True, 8, an, al, an * 4))
        tip = p.get("ToolTip")
        self.icono.set_tooltip_text(str(p.get("Title") or (tip[2] if tip else "") or p.get("Id", "")))
        self.icono.set_visible(str(p.get("Status", "Active")) != "Passive")

    def clic(self, _):
        if self.props.get("ItemIsMenu"):
            return self.abrir_menu(None, 1, Gtk.get_current_event_time())
        t = Gtk.get_current_event_time()
        self.obj.Activate(0, 0, dbus_interface=I, reply_handler=nada,
                          error_handler=lambda e: self.abrir_menu(None, 1, t))

    def abrir_menu(self, _, boton, tiempo):
        ruta = self.props.get("Menu")
        if not ruta:
            return
        m = self.bus.get_object(self.nombre, ruta, introspect=False)
        def listo(_rev, raiz):
            self.menu = self.construir(m, raiz[2])
            self.menu.show_all()
            self.menu.popup(None, None, None, None, boton, tiempo)
        def pedir(*_):
            m.GetLayout(0, -1, dbus.Array([], "s"), dbus_interface=M, reply_handler=listo, error_handler=nada)
        m.AboutToShow(0, dbus_interface=M, reply_handler=pedir, error_handler=pedir)

    def construir(self, m, hijos):
        menu = Gtk.Menu()
        for ident, p, sub in hijos:
            if not p.get("visible", True):
                continue
            if p.get("type") == "separator":
                menu.append(Gtk.SeparatorMenuItem())
                continue
            texto = str(p.get("label", ""))
            if p.get("toggle-type"):
                e = Gtk.CheckMenuItem(label=texto, use_underline=True)
                e.set_draw_as_radio(p["toggle-type"] == "radio")
                e.set_active(p.get("toggle-state", 0) == 1)
            else:
                e = Gtk.MenuItem(label=texto, use_underline=True)
            e.set_sensitive(bool(p.get("enabled", True)))
            if sub:
                e.set_submenu(self.construir(m, sub))
            else:
                e.connect("activate", lambda _e, i=ident: m.Event(
                    i, "clicked", dbus.String("", variant_level=1), dbus.UInt32(0),
                    dbus_interface=M, reply_handler=nada, error_handler=nada))
            menu.append(e)
        return menu

    def quitar(self):
        self.senal.remove()
        if self.icono:
            self.icono.set_visible(False)


class Vigilante(dbus.service.Object):
    def __init__(self, bus):
        self.nombre = dbus.service.BusName(W, bus, do_not_queue=True)
        super().__init__(bus, "/StatusNotifierWatcher")
        self.bus, self.iconos = bus, {}
        bus.add_signal_receiver(self.cambio, "NameOwnerChanged", "org.freedesktop.DBus")

    @dbus.service.method(W, in_signature="s", sender_keyword="quien")
    def RegisterStatusNotifierItem(self, servicio, quien=None):
        nombre, ruta = (quien, servicio) if servicio.startswith("/") else (servicio, "/StatusNotifierItem")
        clave = nombre + ruta
        if clave not in self.iconos:
            self.iconos[clave] = Icono(self.bus, nombre, ruta)
            self.StatusNotifierItemRegistered(clave)

    @dbus.service.method(W, in_signature="s")
    def RegisterStatusNotifierHost(self, servicio):
        pass

    @dbus.service.signal(W, signature="s")
    def StatusNotifierItemRegistered(self, s): pass

    @dbus.service.signal(W, signature="s")
    def StatusNotifierItemUnregistered(self, s): pass

    @dbus.service.signal(W)
    def StatusNotifierHostRegistered(self): pass

    def cambio(self, nombre, _antes, ahora):
        if ahora:
            return
        for clave in [c for c, i in self.iconos.items() if i.nombre == nombre]:
            self.iconos.pop(clave).quitar()
            self.StatusNotifierItemUnregistered(clave)

    @dbus.service.method(P, in_signature="ss", out_signature="v")
    def Get(self, interfaz, prop):
        return self.GetAll(interfaz)[prop]

    @dbus.service.method(P, in_signature="s", out_signature="a{sv}")
    def GetAll(self, interfaz):
        return {"IsStatusNotifierHostRegistered": True, "ProtocolVersion": dbus.Int32(0),
                "RegisteredStatusNotifierItems": dbus.Array(list(self.iconos), signature="s")}


DBusGMainLoop(set_as_default=True)
try:
    v = Vigilante(dbus.SessionBus())
except dbus.exceptions.NameExistsException:
    raise SystemExit("Ya hay una bandeja en marcha")
v.StatusNotifierHostRegistered()
Gdk.Screen.get_default()
Gtk.main()
