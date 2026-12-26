#!/usr/bin/python3
"""Barras Morado: islas arriba y barra lateral a la izquierda.

  barra.py            las pone en todas las pantallas
  barra.py --prueba   no cambia nada: escribe las órdenes en la terminal
Volver a la barra anterior:  ~/.config/bspwm/scripts/barra antigua
"""
import glob, http.client, importlib.util, json, locale, os, re, signal, socket, subprocess, sys, threading, time, urllib.parse, urllib.request
os.environ["QT_QPA_PLATFORM"] = "xcb"
os.environ["QT_AUTO_SCREEN_SCALE_FACTOR"] = "0"
os.environ["QSG_RENDER_LOOP"] = "basic"
import psutil
from gi.repository import Gio
from Xlib import X, Xatom, display as xd
from PyQt5.QtCore import QObject, QPoint, QProcess, QSize, QSocketNotifier, Qt, QTimer, QUrl, pyqtSignal, pyqtSlot
from PyQt5.QtGui import QColor, QGuiApplication, QIcon, QSurfaceFormat
from PyQt5.QtQml import QQmlPropertyMap
from PyQt5.QtQuick import QQuickImageProvider, QQuickView

AQUI = os.path.dirname(os.path.realpath(__file__))
CASA = os.path.expanduser("~")
GUIONES, PANEL = CASA + "/.config/bspwm/scripts/", CASA + "/.config/bspwm/panel/"
RUN = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
SINK = "@DEFAULT_AUDIO_SINK@"
TERMINAL = ["gnome-terminal", "--hide-menubar", "--window-with-profile=Morado"]
TEMA_ICONOS = "Mint-Y-Purple"           # el que esté puesto con scripts/iconos
for _l in open(CASA + "/.config/xsettingsd/xsettingsd.conf"):
    if _l.startswith("Net/IconThemeName"):
        TEMA_ICONOS = _l.split('"')[1]
PRUEBA = "--prueba" in sys.argv
MAX_DOCK = 9

# Programas fijos: archivo .desktop, nombre y clases de ventana
FIJOS = [("brave-origin", "Brave", ("brave-origin", "brave-browser", "brave")),
         ("com.microsoft.VSCode", "VS Code", ("code", "com.microsoft.vscode")),
         ("org.gnome.Terminal", "Terminal", ("gnome-terminal-server", "gnome-terminal", "org.gnome.terminal")),
         ("nemo", "Archivos", ("nemo",)),
         ("com.discordapp.Discord", "Discord", ("com.discordapp.discord", "discord")),
         ("com.anthropic.Claude", "Claude", ("com.anthropic.claude", "claude-desktop")),
         ("spotify", "Spotify", ("spotify",)),
         ("io.dbeaver.DBeaverCommunity", "DBeaver", ("dbeaver", "io.dbeaver.dbeavercommunity"))]

CIELO = [((0,), "claro", "󰖙"), ((1, 2), "nubes", "󰖕"), ((3,), "nublado", "󰖐"), ((45, 48), "niebla", "󰖑"),
         ((51, 53, 55, 56, 57), "llovizna", "󰖗"), ((61, 63, 65, 66, 67, 80, 81, 82), "lluvia", "󰖖"),
         ((71, 73, 75, 77, 85, 86), "nieve", "󰖘"), ((95, 96, 99), "tormenta", "󰖓")]


def leer(*c, espera=5):
    try:
        return subprocess.run(c, capture_output=True, text=True, timeout=espera, stdin=subprocess.DEVNULL).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""


def lanzar(*c):
    if PRUEBA:
        print("orden:", *c, flush=True)
        return
    try:
        subprocess.Popen(c, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                         start_new_session=True, cwd=CASA)
    except OSError as e:
        print("barra:", e, file=sys.stderr)


def archivo(ruta, falta=""):
    try:
        with open(ruta) as f:
            return f.read().strip()
    except OSError:
        return falta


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


class Barra(QObject):
    _hecho = pyqtSignal(object, object)

    def __init__(self):
        super().__init__()
        self.d = QQmlPropertyMap(self)
        self.v = {}
        self.poner(dict(mon={}, dock=[], fecha="", hora="", titulo="", artista="", caratula="", suena=False, uso=[], crono="00:00",
                        cronoVa=False, vol=0, mudo=False, wifi=True, bat=100, carga=False, avisos="0", cielo="", icoCielo="󰖐", grados="",
                        cpu=0, ram=0, docker=0, dockerVa=False, nuevas=0, noche=False))
        self._hecho.connect(lambda f, r: f(r))
        self.ocupado, self.clases, self.procs, self.flotan = set(), {}, [], set()
        self.x = xd.Display(os.environ.get("BARRA_X")); self.x.set_error_handler(lambda *_: None)
        self.t0, self.antes, self.cpu_antes = 0.0, 0.0, (0, 0)
        self.wl = next((i for i in sorted(os.listdir("/sys/class/net")) if i.startswith("wl")), "")
        self.apps = {}
        for a in Gio.AppInfo.get_all():
            i = a.get_id().removesuffix(".desktop")
            ico = a.get_icon()
            f = dict(id=i, nombre=a.get_name(), icono=ico.to_string() if ico else "", ruta=a.get_filename())
            for k in {(a.get_startup_wm_class() or "").lower(), i.lower(), i.lower().split(".")[-1]} - {""}:
                self.apps.setdefault(k, f)
            self.apps["=" + i] = f
        self.r_dock = self.rebote(60, self.ver_dock)
        self.r_son = self.rebote(50, lambda: self.aparte("son", self.leer_sonido))
        self.seguir(["bspc", "subscribe", "report", "node_add", "node_remove", "node_focus", "node_transfer", "node_flag", "node_state", "desktop_focus"], self.de_bspwm)
        self.seguir(["playerctl", "--follow", "metadata", "--format", "\x1e{{status}}\x1f{{title}}\x1f{{artist}}\x1f{{mpris:artUrl}}"], self.de_musica)
        self.seguir(["env", "LC_ALL=C", "pactl", "subscribe"], lambda t: re.search(r" on (sink|source|server) ", t) and self.r_son.start())
        self.r_son.start()
        for ms, f in ((1000, self.segundo), (3000, self.equipo), (15000, lambda: self.aparte("docker", self.leer_docker)),
                      (30000, lambda: self.aparte("uso", self.leer_uso)), (1800000, lambda: self.aparte("clima", self.leer_clima)),
                      (7200000, lambda: self.aparte("nuevas", self.leer_nuevas))):
            t = QTimer(self); t.setInterval(ms); t.timeout.connect(f); t.start(); f()
        for ms in (5000, 15000):                    # al iniciar sesión, el medidor y la red tardan un poco
            QTimer.singleShot(ms, lambda: (self.aparte("uso", self.leer_uso), self.v["grados"] or self.aparte("clima", self.leer_clima)))

    # --- Ayudas
    def poner(self, d):
        for k, x in d.items():
            if k not in self.v or self.v[k] != x:
                self.v[k] = x
                self.d.insert(k, x)

    def rebote(self, ms, f):
        t = QTimer(self); t.setSingleShot(True); t.setInterval(ms); t.timeout.connect(f)
        return t

    def aparte(self, nombre, f):
        if nombre in self.ocupado:
            return
        self.ocupado.add(nombre)

        def tarea():
            try:
                r = f() or {}
            except Exception as e:
                print("barra:", nombre, e, file=sys.stderr)
                r = {}
            self._hecho.emit(lambda x: (self.ocupado.discard(nombre), self.poner(x)), r)
        threading.Thread(target=tarea, daemon=True).start()

    def seguir(self, orden, f):
        p = QProcess(self); p.setProcessChannelMode(QProcess.ForwardedErrorChannel)
        p.readyReadStandardOutput.connect(lambda: f(bytes(p.readAllStandardOutput()).decode(errors="ignore")))
        p.finished.connect(lambda *_: QTimer.singleShot(3000, lambda: p.start(orden[0], orden[1:])))
        p.start(orden[0], orden[1:]); self.procs.append(p)

    # --- Escritorios y ventanas
    def de_bspwm(self, t):
        rep = [l for l in t.splitlines() if l.startswith("W")]
        if rep:
            mon, m = {}, None
            for p in rep[-1][1:].split(":"):
                k, n = p[:1], p[1:]
                if k in "Mm":
                    m = mon.setdefault(n, [])
                elif k and k in "oOfFuU" and m is not None:
                    m.append(dict(n=n, aqui=k.isupper(), lleno=k in "oO", urge=k in "uU"))
            self.poner(dict(mon=mon))
        self.r_dock.start()

    def clase(self, w):
        if w not in self.clases:
            try:
                c = self.x.create_resource_object("window", int(w, 16)).get_wm_class()
            except Exception:
                c = None
            if not c:
                return ""
            self.clases[w] = c[1].lower()
        return self.clases[w]

    def marcar_flotantes(self, vs):
        """Flotantes y terminal: borde de 1 y una marca con la que picom les da radio 16."""
        ahora = set(leer("bspc", "query", "-N", "-n", ".floating.window").split())
        for w in ahora - self.flotan:
            self.encajar(w)
        ahora |= {w for w in vs if self.clase(w) in FIJOS[2][2]}        # la terminal, también en mosaico
        for w in ahora ^ self.flotan:
            if w not in vs or PRUEBA:
                continue
            leer("bspc", "config", "-n", w, "border_width", "1" if w in ahora else "2")
            v, m = self.x.create_resource_object("window", int(w, 16)), self.x.intern_atom("_FLOTANTE")
            v.change_property(m, Xatom.CARDINAL, 32, [1]) if w in ahora else v.delete_property(m)
        self.x.flush(); self.flotan = ahora

    def encajar(self, w):
        """Una flotante que no cabe en su pantalla se achica; si luego vuelve a caber, recupera su tamaño.

        La barra se reinicia al cambiar de pantallas, así que entonces se repasan todas."""
        try:
            m = json.loads(leer("bspc", "query", "-T", "-m", leer("bspc", "query", "-M", "-n", w)))
            r, p = m["rectangle"], m["padding"]
            v = self.x.create_resource_object("window", int(w, 16)); g = v.get_geometry()
            a = self.x.intern_atom("_TAMANO"); antes = v.get_full_property(a, Xatom.CARDINAL)
            an, al = g.width, g.height
            if antes and tuple(antes.value[2:]) == (an, al):
                an, al = antes.value[0], antes.value[1]
            x0, y0 = r["x"] + p["left"] + 12, r["y"] + p["top"] + 12
            na, nl = min(an, r["width"] - p["left"] - 24), min(al, r["height"] - p["top"] - 24)
            nx, ny = max(x0, min(g.x, r["x"] + r["width"] - 12 - na)), max(y0, min(g.y, r["y"] + r["height"] - 12 - nl))
            if (na, nl) != (an, al):
                v.change_property(a, Xatom.CARDINAL, 32, [an, al, na, nl])
            elif antes:
                v.delete_property(a)
            if (na, nl) != (g.width, g.height) or (g.width, g.height) != (an, al) or not (r["x"] <= g.x and g.x + g.width <= r["x"] + r["width"] and r["y"] <= g.y and g.y + g.height <= r["y"] + r["height"]):
                v.configure(x=nx, y=ny, width=na, height=nl); self.x.flush()
        except Exception as e:
            print("barra: encajar", w, e, file=sys.stderr)

    def ver_dock(self):
        vs = leer("bspc", "query", "-N", "-n", ".window").split()
        self.marcar_flotantes(vs)
        foco = leer("bspc", "query", "-N", "-n", "focused.window")
        ocultas = leer("bspc", "query", "-N", "-n", ".hidden.window").split()
        self.clases = {w: c for w, c in self.clases.items() if w in vs}
        grupos = {}
        for w in vs:
            c = self.clase(w)
            if c:
                i = next((f[0] for f in FIJOS if c in f[2]), None) or self.apps.get(c, {}).get("id") or c
                grupos.setdefault(i, []).append(w)
        lista = []
        for i, nombre in [(f[0], f[1]) for f in FIJOS] + [(i, None) for i in grupos if i not in {f[0] for f in FIJOS}]:
            a, v = self.apps.get("=" + i, {}), grupos.get(i, [])
            if not a and not v:
                continue                            # fijo que ya no está instalado
            lista.append(dict(id=i, nombre=nombre or a.get("nombre") or i, icono=a.get("icono") or i, ruta=a.get("ruta") or "", v=v, on=foco in v, oculta=sum(w in ocultas for w in v)))
        for x in [x for x in reversed(lista) if not x["v"]]:
            if len(lista) <= MAX_DOCK:
                break
            lista.remove(x)                         # si no caben, sobran los cerrados
        self.poner(dict(dock=lista[:MAX_DOCK]))

    @pyqtSlot(str, bool)
    def app(self, ident, nueva):
        x = next((x for x in self.v["dock"] if x["id"] == ident), None)
        if not x:
            return
        if x["v"] and not nueva:
            foco = leer("bspc", "query", "-N", "-n", "focused.window")
            i = x["v"].index(foco) + 1 if foco in x["v"] else 0
            lanzar("bspc", "node", x["v"][i % len(x["v"])], "-g", "hidden=off", "-f")
        elif ident == "org.gnome.Terminal":
            lanzar(*TERMINAL)
        elif x["ruta"]:
            lanzar(GUIONES + "abrir-app", x["ruta"])

    # --- Lecturas
    def segundo(self):
        t = time.localtime()
        s = int(self.antes + (time.monotonic() - self.t0 if self.v["cronoVa"] else 0))
        b = "/sys/class/power_supply/BAT0/"
        self.poner(dict(fecha=time.strftime("%a %d %b", t).replace(".", ""), hora=time.strftime("%H:%M", t),
                        crono=f"{s // 3600}:{s // 60 % 60:02}:{s % 60:02}" if s >= 3600 else f"{s // 60:02}:{s % 60:02}",
                        bat=int(archivo(b + "capacity", "100")), carga=archivo(b + "status") in ("Charging", "Full", "Not charging"),
                        wifi=archivo(f"/sys/class/net/{self.wl}/operstate") == "up", avisos=archivo(RUN + "/panel-avisos", "0"),
                        noche=os.path.exists(PANEL + "noche")))

    def equipo(self):
        c = psutil.cpu_times(); total = sum(c[:8]); libre = c.idle + c.iowait
        dt, dl = total - self.cpu_antes[0], libre - self.cpu_antes[1]
        primera, self.cpu_antes = self.cpu_antes == (0, 0), (total, libre)
        self.poner(dict(ram=round(psutil.virtual_memory().percent), cpu=0 if primera or dt <= 0 else round(100 * (1 - dl / dt))))

    def de_musica(self, t):
        l = t.split("\x1e")[-1].strip("\n")
        est, tit, art, img = (l.split("\x1f") + [""] * 4)[:4]
        if est not in ("Playing", "Paused"):
            tit = ""
        self.poner(dict(titulo=tit, artista=art, suena=est == "Playing" and bool(tit), caratula=img if img.startswith(("file:", "https:")) else ""))

    def leer_sonido(self):
        t = leer("wpctl", "get-volume", SINK)
        n = re.search(r"([\d.]+)", t)
        return dict(vol=round(float(n[1]) * 100), mudo="MUTED" in t) if n else {}

    def leer_docker(self):
        class C(http.client.HTTPConnection):
            def connect(s):
                s.sock = socket.socket(socket.AF_UNIX); s.sock.settimeout(4); s.sock.connect("/var/run/docker.sock")
        try:
            c = C("docker"); c.request("GET", "/containers/json"); n = len(json.loads(c.getresponse().read())); c.close()
            return dict(docker=n, dockerVa=True)
        except OSError:
            return dict(docker=0, dockerVa=False)

    def leer_uso(self):
        import dbus
        if not hasattr(self, "medidor"):
            e = importlib.util.spec_from_file_location("uso_claude", CASA + "/.config/polybar/uso-claude.py")
            self.medidor = importlib.util.module_from_spec(e); e.loader.exec_module(self.medidor)
        bus = dbus.SessionBus(private=True)
        try:
            r = [re.match(r"(5h session|Week): (\d+)%", t) for t in self.medidor.textos(bus)]
        finally:
            bus.close()
        return dict(uso=[dict(n="5h" if m[1].startswith("5h") else "7d", p=int(m[2])) for m in r if m])

    def leer_nuevas(self):
        return dict(nuevas=len([l for l in leer("mintupdate-cli", "list", espera=90).splitlines() if l.strip()]))

    def leer_clima(self):
        c = json.loads(archivo(PANEL + "ciudad.json"))
        u = "https://api.open-meteo.com/v1/forecast?" + urllib.parse.urlencode(dict(
            latitude=c["lat"], longitude=c["lon"], current="temperature_2m,weather_code", timezone="auto"))
        r = json.load(urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "panel-escritorio"}), timeout=8))["current"]
        nom, ico = next(((b, i) for a, b, i in CIELO if r["weather_code"] in a), ("", "󰖐"))
        return dict(cielo=nom, icoCielo=ico, grados=f"{round(r['temperature_2m'])}°")

    # --- Órdenes
    @pyqtSlot(str)
    def ir(self, escritorio):
        lanzar("bspc", "desktop", "-f", escritorio)

    @pyqtSlot(str)
    def musica(self, o):
        lanzar("sh", "-c", 'playerctl -p "$(playerctl metadata --format "{{playerInstance}}")" "$0"', o)   # el que se enseña, no el primero de la lista

    @pyqtSlot(int)
    def volumen(self, paso):
        n = max(0, min(100, self.v["vol"] + paso))
        self.poner(dict(vol=n)); lanzar("wpctl", "set-volume", SINK, f"{n}%")

    @pyqtSlot(bool)
    def cronometro(self, cero):
        ahora = time.monotonic()
        if cero:
            self.antes = 0.0; self.poner(dict(cronoVa=False))
        elif self.v["cronoVa"]:
            self.antes += ahora - self.t0; self.poner(dict(cronoVa=False))
        else:
            self.t0 = ahora; self.poner(dict(cronoVa=True))
        self.segundo()

    @pyqtSlot(str)
    def accion(self, a):
        pista.quitar()
        lanzar(*{"menu": [GUIONES + "menu-apps"], "tablero": [GUIONES + "panel", "tablero"], "ajustes": [GUIONES + "panel", "ajustes"],
                 "noche": [GUIONES + "panel", "noche"], "nota": [CASA + "/.local/bin/bloc-de-notas"], "captura": [GUIONES + "captura"],
                 "pantallas": [GUIONES + "pantallas", "menu"], "apagar": [GUIONES + "sesion"], "nuevas": ["mintupdate"],
                 "equipo": ["gnome-system-monitor"], "bitwarden": ["flatpak", "run", "com.bitwarden.desktop"],
                 "docker": TERMINAL + ["--", "bash", "-c", "docker ps; exec bash"]}[a])


class Vista(QQuickView):
    """Una isla = una ventana: así el cristal y las esquinas de picom siguen su forma."""

    def __init__(self, archivo_qml, pantalla, s, mini, radio, toca=True):
        super().__init__()
        f = QSurfaceFormat(); f.setAlphaBufferSize(8); f.setDepthBufferSize(24); f.setStencilBufferSize(8)      # sin setSamples: con Intel la ventana sale vacía
        self.setFormat(f); self.setColor(QColor(0, 0, 0, 0))
        fl = Qt.Tool | Qt.FramelessWindowHint | Qt.BypassWindowManagerHint
        self.setFlags(fl if toca else fl | Qt.WindowTransparentForInput)
        self.setTitle(f"barra-{radio}")                    # picom elige las esquinas por este nombre
        self.setScreen(pantalla)
        self.iconos = Iconos()                             # sin guardarla, Python la borra
        self.engine().addImageProvider("icono", self.iconos)
        self.setResizeMode(QQuickView.SizeViewToRootObject)
        for k, x in dict(b=barra, d=barra.d, s=s, mini=mini, monitor=pantalla.name(), pista=pista, ventana=self).items():
            self.rootContext().setContextProperty(k, x)
        self.setSource(QUrl.fromLocalFile(f"{AQUI}/{archivo_qml}.qml"))
        for e in self.errors():
            print(e.toString(), file=sys.stderr)


class Pista(QObject):
    """Letrero al dejar el cursor encima."""

    def __init__(self):
        super().__init__()
        self.v, self.pide = None, None
        self.t = QTimer(self); self.t.setSingleShot(True); self.t.setInterval(500); self.t.timeout.connect(self.salir)

    @pyqtSlot(str, QObject, float, float, bool)
    def poner(self, texto, ventana, x, y, lado):
        self.pide = (texto, ventana, x, y, lado); self.t.start()

    @pyqtSlot()
    def quitar(self):
        self.t.stop()
        if self.v:
            self.v.hide()

    def salir(self):
        texto, w, x, y, lado = self.pide
        if not self.v:
            self.v = Vista("Letrero", app.primaryScreen(), 1.0, False, 8, False)
        self.v.rootObject().setProperty("texto", texto)
        g, p = w.screen().geometry(), w.mapToGlobal(QPoint(round(x), round(y)))
        an, al = self.v.width(), self.v.height()
        q = QPoint(p.x(), p.y() - al // 2) if lado else QPoint(p.x() - an // 2, p.y())
        q.setX(max(g.x() + 8, min(q.x(), g.right() - an - 8)))
        self.v.setPosition(q); self.v.show(); self.v.raise_()


LATERAL_OCULTA = CASA + "/.config/bspwm/barra/lateral-oculta"


class Barras(QObject):
    def __init__(self):
        super().__init__()
        self.vistas, self.puestas = [], []
        self.t = QTimer(self); self.t.setSingleShot(True); self.t.setInterval(700); self.t.timeout.connect(self.armar)
        for se in (app.screenAdded, app.screenRemoved, app.primaryScreenChanged):
            se.connect(lambda *_: self.t.start())
        app.screenAdded.connect(lambda p: p.geometryChanged.connect(lambda *_: self.t.start()))
        for p in app.screens():
            p.geometryChanged.connect(lambda *_: self.t.start())
        self.armar()

    def armar(self):
        pista.quitar()
        for v in self.vistas:
            v.close(); v.deleteLater()
        self.vistas, self.puestas, vistas = [], [], set()
        principal = app.primaryScreen()
        for p in sorted(app.screens(), key=lambda p: p is not principal):
            g = p.geometry()
            if (g.x(), g.y()) in vistas or g.width() < 300:
                continue                                   # duplicada
            vistas.add((g.x(), g.y()))
            mini = p is not principal
            lateral = not mini and g.height() >= 700 and g.width() >= 1200
            s = 0.9 if mini else 1.0 if g.width() >= 1600 and g.height() >= 1000 else max(0.8, min(1.0, g.width() / 1666, g.height() / 930))
            islas = [("Puntos", 21, "izq0" if mini else "izq"), ("Centro", 16, "centro"), ("Estado", 21 if mini else 16, "der")]
            if not mini:
                islas += [("Menu", 16, "menu"), ("Crono", 21, "crono")]
            if lateral:
                islas.append(("Lateral", 16, "lateral"))
            grupo = {}
            for q, r, sitio in islas:
                v = Vista(q, p, s, mini, r); grupo[sitio] = v; self.vistas.append(v)
                v.lateral, v.pantalla, v.sangria = sitio == "lateral", p.name(), round(72 * s)
            for v in grupo.values():
                v.widthChanged.connect(lambda *_, a=(grupo, g, s): self.colocar(*a))
            if lateral:
                grupo["lateral"].rootObject().setProperty("height", g.height() - round(76 * s))
            self.colocar(grupo, g, s)
            oculta = os.path.exists(LATERAL_OCULTA)
            for k, v in grupo.items():
                if k != "lateral" or not oculta:
                    v.show()
            if not PRUEBA:
                arriba, izq = round(64 * s) - 12, round(72 * s) if lateral and not oculta else 0
                for k, n in (("top_padding", arriba), ("left_padding", izq)):
                    subprocess.run(["bspc", "config", "-m", p.name(), k, str(n)], stderr=subprocess.DEVNULL)
        QTimer.singleShot(100, self.abajo); QTimer.singleShot(1500, self.abajo)

    def lateral(self):
        """Muestra u oculta la barra de la izquierda (scripts/barra lateral)."""
        oculta = os.path.exists(LATERAL_OCULTA)
        for v in self.vistas:
            if v.lateral:
                pista.quitar(); v.setVisible(not oculta)
                if not PRUEBA:
                    subprocess.run(["bspc", "config", "-m", v.pantalla, "left_padding", "0" if oculta else str(v.sangria)], stderr=subprocess.DEVNULL)
        QTimer.singleShot(50, self.abajo); QTimer.singleShot(600, self.abajo)

    @staticmethod
    def colocar(gr, g, s):
        c = lambda v: g.y() + round(33.5 * s - v.height() / 2)     # todas centradas en la misma línea
        m = round(12 * s)
        for k, v in gr.items():
            if k in ("menu", "izq0"):
                v.setPosition(g.x() + m, c(v))
            elif k == "izq":
                v.setPosition(g.x() + m + round(68 * s), c(v))
            elif k == "centro":
                v.setPosition(g.x() + (g.width() - v.width()) // 2, c(v))
            elif k == "der":
                v.setPosition(g.x() + g.width() - m - v.width(), c(v))
            elif k == "crono":
                v.setPosition(g.x() + g.width() - m - gr["der"].width() - round(10 * s) - v.width(), c(v))
            elif k == "lateral":
                v.setPosition(g.x() + m, g.y() + round(64 * s))

    def abajo(self):
        """Justo encima del fondo: las ventanas a pantalla completa las tapan."""
        d = barra_x; base = None
        for w in d.screen().root.query_tree().children:
            try:
                c = w.get_wm_class()
            except Exception:
                continue
            if c and (c[0] in ("fondo-animado", "barras-musica") or c[1] == "Bspwm"):
                base = w
        for v in self.vistas:
            w = d.create_resource_object("window", int(v.winId()))
            w.configure(sibling=base, stack_mode=X.Above) if base else w.configure(stack_mode=X.Below)
        d.sync()


def salir(*_):
    for p in barra.procs:
        p.blockSignals(True); p.kill()
    os._exit(0)


locale.setlocale(locale.LC_TIME, "es_SV.UTF-8")
app = QGuiApplication(["barra-morada"]); app.setQuitOnLastWindowClosed(False)
QIcon.setThemeSearchPaths([CASA + "/.local/share/icons", CASA + "/.icons", CASA + "/.local/share/flatpak/exports/share/icons",
                           "/var/lib/flatpak/exports/share/icons", "/usr/share/icons", "/usr/share/pixmaps"])
QIcon.setThemeName(TEMA_ICONOS)
barra_x = xd.Display(); barra_x.set_error_handler(lambda *_: None)
barra = Barra(); pista = Pista(); barras = Barras()
# la señal despierta a Qt por un socket, así responde al momento
aviso_a, aviso_b = socket.socketpair(); aviso_a.setblocking(False); aviso_b.setblocking(False)
signal.set_wakeup_fd(aviso_b.fileno(), warn_on_full_buffer=False)
aviso = QSocketNotifier(aviso_a.fileno(), QSocketNotifier.Read); aviso.activated.connect(lambda *_: aviso_a.recv(64))
signal.signal(signal.SIGUSR1, lambda *_: barras.lateral())
signal.signal(signal.SIGTERM, salir); signal.signal(signal.SIGINT, salir)
app.exec_()
