#!/usr/bin/python3
"""Paneles Morado: tablero del reloj, Inicio (con sus pestañas), atajos, pantallas e indicador.

Queda en segundo plano y se maneja con  ~/.config/bspwm/scripts/panel ORDEN
"""
import html, importlib.machinery, importlib.util, json, os, re, signal, socket, subprocess, sys, threading, time, urllib.parse, urllib.request
os.environ["QT_QPA_PLATFORM"] = "xcb"
os.environ["QT_AUTO_SCREEN_SCALE_FACTOR"] = "0"
import psutil
from Xlib import X, XK, display as xd
from PyQt5.QtCore import QObject, QProcess, QRect, QSocketNotifier, Qt, QTimer, QUrl, pyqtProperty, pyqtSignal, pyqtSlot
from PyQt5.QtDBus import QDBusConnection, QDBusMessage
from PyQt5.QtGui import QColor, QCursor, QGuiApplication, QSurfaceFormat
from PyQt5.QtQuick import QQuickView

AQUI = os.path.dirname(os.path.realpath(__file__))
import iconos
GUIONES = os.path.expanduser("~/.config/bspwm/scripts/")
LOCAL = os.path.expanduser("~/.config/bspwm/panel")   # lo propio de cada equipo; AQUI puede ser el repositorio (stow)
RUN = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
ENCHUFE, CUENTA = RUN + "/panel.sock", RUN + "/panel-avisos"
CIUDAD, FIJO, NOCHE = LOCAL + "/ciudad.json", LOCAL + "/fondo-fijo", LOCAL + "/noche"
MODO = os.path.expanduser("~/.config/bspwm/modo-pantallas")
TAM_INICIO = 0.9                          # tamaño del panel Inicio (1 = el original)
QUITADO = LOCAL + "/quitado"               # lo crea la X: Inicio no vuelve hasta que lo abras tú
SIN_FIJO = LOCAL + "/sin-fijo"             # si existe, Inicio solo sale al pedirlo
SIN_BARRAS = os.path.expanduser("~/.config/bspwm/musica/quitada")
FOTO = next(f for f in (os.path.expanduser("~/.face"), AQUI + "/perfil.jpg") if os.path.exists(f) or f.endswith(".jpg"))
SINK, MIC = "@DEFAULT_AUDIO_SINK@", "@DEFAULT_AUDIO_SOURCE@"
MODOS = (0, X.LockMask, X.Mod2Mask, X.LockMask | X.Mod2Mask)   # con o sin Bloq Mayús / Bloq Núm
PRUEBA = "--prueba" in sys.argv          # no cambia nada del equipo
# Atajos que se enseñan en el menú (los de verdad están en sxhkdrc)
ATAJOS = {"brave-origin": "Super + B", "org.gnome.Terminal": "Super + T", "nemo": "Super + E", "com.anthropic.Claude": "Super + C",
          "spotify": "Super + Shift + S", "org.x.editor": "Super + N"}
CLASES = {"org.gnome.Terminal": {"gnome-terminal-server", "gnome-terminal"}, "com.microsoft.VSCode": {"code"},
          "com.anthropic.Claude": {"claude-desktop"}, "brave-origin": {"brave-browser", "brave"}}


def cargar(nombre, ruta):
    c = importlib.machinery.SourceFileLoader(nombre, ruta)
    m = importlib.util.module_from_spec(importlib.util.spec_from_loader(nombre, c)); c.exec_module(m)
    return m


def leer(*c, espera=3):
    try:
        return subprocess.run(c, capture_output=True, text=True, timeout=espera, stdin=subprocess.DEVNULL).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""


def lanzar(*c):
    if PRUEBA:
        print("orden:", *c, flush=True)
        return
    try:
        subprocess.Popen(c, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True,
                         cwd=os.path.expanduser("~"))
    except OSError:
        pass


def sonido(cual):
    t = leer("wpctl", "get-volume", cual)
    n = re.search(r"([\d.]+)", t)
    return {"nivel": round(float(n.group(1)) * 100) if n else 0, "mudo": "MUTED" in t}


CIELO = [((0,), "Despejado", "󰖙"), ((1,), "Casi despejado", "󰖕"), ((2,), "Algo nublado", "󰖕"), ((3,), "Nublado", "󰖐"), ((45, 48), "Niebla", "󰖑"),
         ((51, 53, 55, 56, 57), "Llovizna", "󰖗"), ((61, 63, 65, 66, 67, 80, 81, 82), "Lluvia", "󰖖"),
         ((71, 73, 75, 77, 85, 86), "Nieve", "󰖘"), ((95, 96, 99), "Tormenta", "󰖓")]


class Estado(QObject):
    cambio = pyqtSignal()
    _llega = pyqtSignal(dict)
    _hecho = pyqtSignal(object, object)
    onda = pyqtSignal()

    def __init__(self):
        super().__init__()
        self.v = dict(vol=0, mudo=False, bri=0, wifi=False, red="", bt=False, dnd=False, noche=os.path.exists(NOCHE),
                      fondo=not os.path.exists(FIJO), mic=True, avisos=[], cuantos=0, suena=False, titulo="", artista="",
                      caratula="", avance=0.0, cpu=0, ram=0, disco=0, calor=0, clima=None, tipo="vol",
                      micn=0, cafe=False, barras=not os.path.exists(SIN_BARRAS), va="", largo="", ramt="", discot="", bat=0, batt="",
                      perfil="file://" + FOTO, usuario=os.environ.get("USER", ""), encendido="", sistema=self.nombre_sistema(),
                      gestor="bspwm " + leer("bspwm", "-v"))
        self._llega.connect(self.poner)
        self._hecho.connect(lambda f, r: f(r))
        self.pend, self.freno = {}, QTimer(self)
        self.freno.setSingleShot(True); self.freno.setInterval(50); self.freno.timeout.connect(self.aplicar)

    @staticmethod
    def nombre_sistema():
        for l in open("/etc/os-release"):
            if l.startswith("PRETTY_NAME="):
                return l.split("=", 1)[1].strip().strip('"')
        return "Linux"

    def poner(self, d):
        d = {k: x for k, x in d.items() if self.v.get(k) != x}
        if d:
            self.v.update(d)
            self.cambio.emit()

    def aparte(self, f, luego=None):
        def tarea():
            try:
                r = f()
            except Exception as e:
                print("panel:", e, file=sys.stderr)
                return
            if luego:
                self._hecho.emit(luego, r)
            elif r:
                self._llega.emit(r)
        threading.Thread(target=tarea, daemon=True).start()

    d = pyqtProperty("QVariantMap", lambda s: s.v, notify=cambio)

    # --- La música para la esfera: 40 niveles de graves a agudos, solo con el tablero abierto
    niveles, escucha = [0] * 40, None
    ondas = pyqtProperty("QVariantList", lambda s: s.niveles, notify=onda)

    def oir(self, si):
        if self.escucha:
            self.escucha.readyReadStandardOutput.disconnect(); self.escucha.kill(); self.escucha.waitForFinished(300); self.escucha = None
        self.niveles = [0] * 40; self.onda.emit()
        if si and os.path.exists(AQUI + "/ondas"):
            self.escucha = QProcess(self); self.escucha.readyReadStandardOutput.connect(self.oido); self.escucha.start(AQUI + "/ondas", [])

    def oido(self):
        b = bytes(self.escucha.readAllStandardOutput()); n = len(b) // 40
        if n:
            self.niveles = [x / 255 for x in b[(n - 1) * 40:n * 40]]; self.onda.emit()

    # --- Lecturas
    def leer_sonido(self):
        a, m = sonido(SINK), sonido(MIC)
        return dict(vol=a["nivel"], mudo=a["mudo"], mic=not m["mudo"], micn=min(100, m["nivel"]))

    def leer_brillo(self):
        p = leer("brightnessctl", "-m").split(",")
        return dict(bri=int(p[3].rstrip("%"))) if len(p) > 3 else {}

    def leer_red(self):
        red = ""
        for l in leer("nmcli", "-t", "-f", "TYPE,NAME", "con", "show", "--active").splitlines():
            t, _, n = l.partition(":")
            if "wireless" in t:
                red = n.replace("\\:", ":")
        return dict(wifi=leer("nmcli", "radio", "wifi") == "enabled", red=red)

    def leer_bt(self):
        return dict(bt="Powered: yes" in leer("bluetoothctl", "show"))

    def leer_varios(self):
        m = int(time.clock_gettime(time.CLOCK_BOOTTIME) // 60)
        d, h = m // 1440, m // 60 % 24
        enc = (f"{d} d {h} h" if d else f"{h} h {m % 60} min" if h else f"{m} min")
        t = re.search(r"timeout:\s+(\d+)", leer("xset", "q"))
        return dict(encendido=enc, cafe=bool(t) and t.group(1) == "0", barras=not os.path.exists(SIN_BARRAS), fondo=not os.path.exists(FIJO))

    def leer_avisos(self):
        try:
            h = json.loads(leer("dunstctl", "history") or "{}").get("data", [[]])[0]
        except ValueError:
            h = []
        ahora, lista = time.time() - time.clock_gettime(time.CLOCK_BOOTTIME), []
        limpio = lambda t: html.unescape(re.sub(r"<[^>]+>", "", t)).strip()
        for n in h:
            g = lambda k: n.get(k, {}).get("data", "")
            f = time.localtime(ahora + int(g("timestamp") or 0) / 1e6)
            hoy = f[:3] == time.localtime()[:3]
            lista.append(dict(id=int(g("id")), t=limpio(g("summary")) or g("appname"), m=limpio(g("body")),
                              h=time.strftime("%H:%M" if hoy else "%d/%m", f), urgente=g("urgency") == "CRITICAL"))
        return dict(avisos=lista, cuantos=len(lista), dnd=leer("dunstctl", "is-paused") == "true")

    def leer_musica(self):
        t = leer("playerctl", "metadata", "--format", "{{status}}\x1f{{title}}\x1f{{artist}}\x1f{{mpris:artUrl}}\x1f{{mpris:length}}\x1f{{position}}")
        if "\x1f" not in t:
            return dict(titulo="", artista="", caratula="", suena=False, avance=0.0, va="", largo="")
        est, tit, art, img, largo, pos = (t.split("\x1f") + [""] * 6)[:6]
        av, va, lar = 0.0, "", ""
        mmss = lambda x: f"{int(x) // 60}:{int(x) % 60:02d}"
        try:
            pos = float(pos) / 1e6
            va, lar = mmss(pos), mmss(float(largo) / 1e6)
            av = min(1.0, pos * 1e6 / float(largo))
        except (ValueError, ZeroDivisionError):
            pass
        return dict(titulo=tit, artista=art, suena=est == "Playing", avance=av, va=va, largo=lar, caratula=img if img.startswith(("file:", "https:")) else "")

    cpu_antes, toco = (0, 0), 0

    def leer_equipo(self):
        c = psutil.cpu_times(); total = sum(c[:8]); libre = c.idle + c.iowait
        dt, dl = total - self.cpu_antes[0], libre - self.cpu_antes[1]
        self.cpu_antes = (total, libre)
        t = psutil.sensors_temperatures().get("coretemp") or [None]
        m, k, b = psutil.virtual_memory(), psutil.disk_usage("/"), psutil.sensors_battery()
        gb = lambda x, n: f"{x / 2**30:.{n}f}".replace(".", ",")
        return dict(ramt=f"{gb(m.total - m.available, 1)} de {gb(m.total, 1)} GB", discot=f"{gb(k.used, 0)} de {gb(k.total, 0)} GB",
                    bat=round(b.percent) if b else 0, batt=(f"{round(b.percent)}%" + (", con cargador" if b.power_plugged else "")) if b else "No hay",
                    cpu=round(100 * (1 - dl / dt)) if dt > 0 else self.v["cpu"], ram=round(psutil.virtual_memory().percent),
                    disco=round(psutil.disk_usage("/").percent), calor=round(t[0].current) if t[0] else 0)

    clima_hora = 0

    def leer_clima(self):
        if time.time() - self.clima_hora < 1800 or not os.path.exists(CIUDAD):
            return {}
        c = json.load(open(CIUDAD))
        u = "https://api.open-meteo.com/v1/forecast?" + urllib.parse.urlencode(dict(
            latitude=c["lat"], longitude=c["lon"], current="temperature_2m,weather_code,apparent_temperature,relative_humidity_2m,wind_speed_10m,is_day",
            daily="temperature_2m_max,temperature_2m_min,weather_code,sunrise,sunset,uv_index_max,precipitation_probability_max,wind_speed_10m_max,relative_humidity_2m_mean",
            timezone="auto", forecast_days=5))
        r = json.load(urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "panel-escritorio"}), timeout=8))
        cod = r["current"]["weather_code"]
        nom, ico = next(((b, i) for a, b, i in CIELO if cod in a), ("", "󰖐"))
        y, dias = r["daily"], []
        for f, g, m, k in list(zip(y["time"], y["temperature_2m_max"], y["temperature_2m_min"], y["weather_code"]))[1:]:
            n = ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"][time.strptime(f, "%Y-%m-%d").tm_wday]
            dias.append(dict(d=n[:3].lower(), n=n, g=f"{round(g)}°", m=f"{round(m)}°", sol=k == 0, i=next((i for a, _, i in CIELO if k in a), "󰖐")))
        a, lo, hi, cinco = r["current"], min(y["temperature_2m_min"]), max(y["temperature_2m_max"]), []
        gr, num = lambda x: f"{round(x)}°", lambda x, u="": "–" if x is None else f"{round(x)}{u}"
        noche = {"󰖙": "󰖔", "󰖕": "󰼱"}.get(ico, ico) if not a["is_day"] else ico
        for i, f in enumerate(y["time"]):
            mx, mn, k = y["temperature_2m_max"][i], y["temperature_2m_min"][i], y["weather_code"][i]
            tx, ic = next(((b, x) for c_, b, x in CIELO if k in c_), ("", "󰖐"))
            cinco.append(dict(d="hoy" if not i else ["lun", "mar", "mié", "jue", "vie", "sáb", "dom"][time.strptime(f, "%Y-%m-%d").tm_wday], i=ic, mx=gr(mx), mn=gr(mn),
                              izq=(mn - lo) / max(1, hi - lo), anc=(mx - mn) / max(1, hi - lo), grande=gr(mx if i else a["temperature_2m"]), gi=ic if i else noche,
                              cielo=tx if i else nom, sub=f"Mínima de {gr(mn)}" if i else f"Sensación de {gr(a['apparent_temperature'])}",
                              lluvia=num(y["precipitation_probability_max"][i], " %"), uv=num(y["uv_index_max"][i]),
                              viento=num(y["wind_speed_10m_max"][i] if i else a["wind_speed_10m"], " km/h"),
                              hum=num(y["relative_humidity_2m_mean"][i] if i else a["relative_humidity_2m"], " %"),
                              sale=y["sunrise"][i][-5:].lstrip("0"), pone=y["sunset"][i][-5:]))
        self.clima_hora = time.time()
        return dict(clima=dict(cinco=cinco, ciudad=c["nombre"], grados=f"{round(r['current']['temperature_2m'])}°", cielo=nom, icono=ico, dias=dias))

    # --- Órdenes desde los paneles
    @pyqtSlot(str, int)
    def mover(self, que, n):
        self.toco = time.time()
        n = max(0, min(100, n))
        if que == "bri":
            n = max(5, n)                 # nunca del todo a oscuras
        self.pend[que] = n
        self.poner({"vol": n, "mudo": False} if que == "vol" else {"micn": n, "mic": True} if que == "micn" else {"bri": n})
        if not self.freno.isActive():
            self.freno.start()

    def aplicar(self):
        p, self.pend = self.pend, {}
        if "vol" in p:
            lanzar("sh", "-c", f"wpctl set-volume {SINK} {p['vol']}%; wpctl set-mute {SINK} 0")
        if "micn" in p:
            lanzar("sh", "-c", f"wpctl set-volume {MIC} {p['micn']}%; wpctl set-mute {MIC} 0")
        if "bri" in p:
            lanzar("brightnessctl", "-q", "set", f"{p['bri']}%")

    @pyqtSlot(str)
    def pulsar(self, k):
        if k == "mudo":
            lanzar("wpctl", "set-mute", SINK, "toggle"); self.poner({"mudo": not self.v["mudo"]})
            return
        on = not self.v[k]
        self.poner({k: on})
        if k == "wifi":
            lanzar("nmcli", "radio", "wifi", "on" if on else "off")
            QTimer.singleShot(5000, lambda: self.aparte(self.leer_red))
        elif k == "bt":
            lanzar("sh", "-c", "rfkill unblock bluetooth; sleep 0.5; bluetoothctl power on" if on else "bluetoothctl power off")
            QTimer.singleShot(4000, lambda: self.aparte(self.leer_bt))
        elif k == "dnd":
            lanzar("dunstctl", "set-paused", "true" if on else "false")
        elif k == "mic":
            lanzar("wpctl", "set-mute", MIC, "0" if on else "1")
        elif k == "noche":
            self.marca(NOCHE, on); self.gama()
        elif k == "fondo":
            self.marca(FIJO, not on)
        elif k == "barras":
            lanzar(GUIONES + "musica", "poner" if on else "quitar")
        elif k == "cafe":                 # sin protector no hay apagado de pantalla ni bloqueo por inactividad
            lanzar("xset", "s", "off", "-dpms") if on else lanzar("xset", "s", "600", "600", "+dpms")

    @staticmethod
    def marca(ruta, si):
        if PRUEBA:
            return
        if si:
            open(ruta, "w").close()
        elif os.path.exists(ruta):
            os.remove(ruta)

    def gama(self):
        g = "1:0.84:0.64" if self.v["noche"] else "1:1:1"
        for l in leer("xrandr").splitlines():
            if " connected" in l and re.search(r"\d+x\d+\+", l):
                lanzar("xrandr", "--output", l.split()[0], "--gamma", g)

    @pyqtSlot(str)
    def musica(self, o):
        lanzar("sh", "-c", 'playerctl -p "$(playerctl metadata --format "{{playerInstance}}")" "$0"', o)   # el que se enseña, no el primero de la lista
        QTimer.singleShot(400, lambda: self.aparte(self.leer_musica))

    @pyqtSlot(int)
    def quitar(self, i):
        lanzar("dunstctl", "history-rm", str(i))
        l = [a for a in self.v["avisos"] if a["id"] != i]
        self.poner(dict(avisos=l, cuantos=len(l)))

    @pyqtSlot()
    def vaciar(self):
        lanzar("dunstctl", "history-clear")
        self.poner(dict(avisos=[], cuantos=0))

    @pyqtSlot(str)
    def accion(self, a):
        if a == "cerrar" and ventanas.fijo:
            return ventanas.desfijar()
        ventanas.cerrar()
        if a == "cerrar":
            return
        c = {"config": ["cinnamon-settings"], "captura": [GUIONES + "captura"], "bloquear": [GUIONES + "bloquear"], "suspender": ["systemctl", "suspend"],
             "apagar": [GUIONES + "sesion"]}[a]
        QTimer.singleShot(350, lambda: lanzar(*c))

    @pyqtSlot(str)
    def pantalla(self, modo):
        ventanas.cerrar()
        QTimer.singleShot(200, lambda: lanzar(GUIONES + "pantallas", modo))

    @pyqtSlot(str)
    def sesion(self, que):
        ventanas.cerrar()
        c = {"bloquear": [GUIONES + "bloquear"], "suspender": ["systemctl", "suspend"], "salir": ["bspc", "quit"],
             "reiniciar": ["systemctl", "reboot"], "apagar": ["systemctl", "poweroff"]}[que]
        QTimer.singleShot(300, lambda: lanzar(*c))

    @pyqtSlot(QDBusMessage)
    def dunst(self, _m):
        self.aparte(self.leer_avisos)


class Vista(QQuickView):
    def __init__(self, archivo, toca=True):
        super().__init__()
        f = QSurfaceFormat(); f.setAlphaBufferSize(8); f.setDepthBufferSize(24); f.setStencilBufferSize(8);          # sin setSamples: con Intel la ventana sale vacía
        self.setFormat(f); self.setColor(QColor(0, 0, 0, 0))
        fl = Qt.Tool | Qt.FramelessWindowHint | Qt.BypassWindowManagerHint | Qt.WindowStaysOnTopHint
        self.setFlags(fl if toca else fl | Qt.WindowTransparentForInput)
        self.setTitle("Panel " + archivo)
        self.setResizeMode(QQuickView.SizeViewToRootObject)
        self.rootContext().setContextProperty("est", estado)
        self.iconos = iconos.Iconos(); self.engine().addImageProvider("icono", self.iconos)
        self.rootContext().setContextProperty("s", 1.0)
        self.setSource(QUrl.fromLocalFile(f"{AQUI}/{archivo}.qml"))
        for e in self.errors():
            print(e.toString(), file=sys.stderr)

    def escala(self, g):
        s = max(0.82, min(1.0, g.width() / 1920, g.height() / 1080))
        self.base = s
        if self.title() == "Panel Inicio":
            s = max(0.78, s * TAM_INICIO)
        self.rootContext().setContextProperty("s", s)
        return s


class Ventanas(QObject):
    """Abre y cierra. Un clic fuera o Esc cierran."""

    def __init__(self):
        super().__init__()
        self.abierto, self.fijo, self.vacio, self.quitado, self.escritorio, self.vueltas = "", False, False, os.path.exists(QUITADO), None, 0
        self.tab, self.ini, self.osd = Vista("Tablero"), Vista("Inicio"), Vista("Indicador", False)
        self.ata, self.pan, self.men = Vista("Atajos"), Vista("Pantallas"), Vista("Menu")
        self.ses, self.velo = Vista("Sesion"), Vista("Velo", False)
        self.velo.setResizeMode(QQuickView.SizeRootObjectToView)
        self.vistas = dict(tablero=self.tab, inicio=self.ini, atajos=self.ata, pantallas=self.pan, menu=self.men, sesion=self.ses)
        self.apps, self.antes = [], None
        o = self.men.rootObject(); o.abrir.connect(self.lanzar_app); o.boton.connect(estado.accion)
        self.men.activeChanged.connect(lambda: QTimer.singleShot(80, self.sin_foco))
        estado.aparte(self.leer_menu, self.menu_listo)
        self.d = xd.Display(); self.raiz = self.d.screen().root
        self.menus = set()                           # rofi abiertos: bspwm no los ve, así que se miran aquí
        self.raiz.change_attributes(event_mask=X.SubstructureNotifyMask)
        self.esc = self.d.keysym_to_keycode(XK.XK_Escape)
        self.teclas = {self.d.keysym_to_keycode(XK.string_to_keysym(k)): f for k, f in
                       dict(Left=-1, Right=1, Return=0, KP_Enter=0).items()}      # solo en pantallas y sesión
        self.red = None
        self.aviso = QSocketNotifier(self.d.fileno(), QSocketNotifier.Read); self.aviso.activated.connect(self.eventos)
        self.tic = QTimer(self); self.tic.setInterval(1000); self.tic.timeout.connect(self.refrescar)
        self.recolocar = QTimer(self); self.recolocar.setSingleShot(True); self.recolocar.setInterval(1500); self.recolocar.timeout.connect(self.reponer)
        self.fuera = QTimer(self); self.fuera.setSingleShot(True); self.fuera.setInterval(1600); self.fuera.timeout.connect(self.osd.hide)

    def eventos(self, *_):
        while self.d.pending_events():
            e = self.d.next_event()
            if e.type == X.ButtonPress or (e.type == X.KeyPress and e.detail == self.esc):
                self.cerrar()
            elif e.type == X.KeyPress and e.detail in self.teclas and self.abierto in ("pantallas", "sesion"):
                f = self.teclas[e.detail]
                if f:
                    self.pasar(f)
                elif self.abierto == "sesion":
                    estado.sesion(self.ses.rootObject().clave())
                else:
                    estado.pantalla(self.pan.rootObject().clave())
            elif e.type == X.MapNotify:
                try:
                    c = e.window.get_wm_class()
                except Exception:
                    c = None
                if c and c[1] == "Rofi":
                    self.menus.add(e.window.id); self.evaluar()
            elif e.type in (X.UnmapNotify, X.DestroyNotify) and e.window.id in self.menus:
                self.menus.discard(e.window.id); self.evaluar()

    def refrescar(self):
        # Con la pantalla bloqueada: cerrar lo abierto y no gastar en lo fijo
        if subprocess.run(["pgrep", "-x", "xsecurelock|i3lock"], stdout=subprocess.DEVNULL).returncode == 0:
            return self.cerrar()
        self.vueltas += 1; self.eventos()
        if self.abierto in ("tablero", "inicio") or self.fijo:
            estado.aparte(estado.leer_equipo); estado.aparte(estado.leer_musica)
        if self.fijo and self.vueltas % 15 == 0:
            for f in (estado.leer_varios, estado.leer_red, estado.leer_bt, estado.leer_brillo, estado.leer_clima):
                estado.aparte(f)

    # --- Inicio fijo: parte del fondo mientras no haya nada abierto
    def mirar(self):
        def ver():
            return leer("bspc", "query", "-D", "-m", "primary", "-d", ".active"), leer("bspc", "query", "-N", "-m", "primary", "-d", ".active", "-n", ".window.!hidden")
        def listo(x):
            self.escritorio, self.vacio = x[0], bool(x[0]) and not x[1]
            self.evaluar()
        estado.aparte(ver, listo)

    def evaluar(self):
        si = self.vacio and not self.quitado and not self.abierto and not self.menus and not os.path.exists(SIN_FIJO)
        if si and not self.fijo:
            self.fijo = True
            self.preparar(app.primaryScreen().geometry())
            self.abajo(); QTimer.singleShot(40, self.abajo); QTimer.singleShot(500, self.abajo)
            self.tic.start(1000 if self.abierto else 2000)
        elif not si and self.fijo:
            self.fijo = False
            self.ini.hide()
            if not self.abierto:
                self.tic.stop()

    def reponer(self):
        if self.fijo:
            self.fijo = False; self.ini.hide()
        self.mirar()

    def quitar(self, si):
        self.quitado = si; estado.marca(QUITADO, si)

    def desfijar(self):
        self.quitar(True); self.evaluar()

    def preparar(self, g):
        for f in (estado.leer_sonido, estado.leer_brillo, estado.leer_red, estado.leer_bt, estado.leer_avisos,
                  estado.leer_varios, estado.leer_equipo, estado.leer_musica, estado.leer_clima):
            estado.aparte(f)
        self.ini.escala(g)
        self.situar(self.ini, g)
        self.ini.show()
        QTimer.singleShot(60, lambda: self.situar(self.ini, g))

    def situar(self, v, g):
        s = v.base
        an, al = round(v.rootObject().property("width")), round(v.rootObject().property("height"))
        v.resize(an, al)
        x = g.x() + g.width() - round(12 * s) - an if v is self.ini else g.x() + (g.width() - an) // 2
        y = g.y() + (g.height() - al) // 2 + round(14 * s) if v in (self.ata, self.pan, self.men, self.ses) else g.y() + round(64 * s)
        v.setPosition(max(g.x(), x), y)

    def abajo(self):
        """Encima del fondo y de las barras de música, debajo de cualquier ventana."""
        if not self.fijo:
            return
        base = None
        for w in self.raiz.query_tree().children:
            try:
                c = w.get_wm_class()
            except Exception:
                continue
            if c and (c[0] in ("fondo-animado", "barras-musica") or c[1] == "Bspwm"):
                base = w
        w = self.d.create_resource_object("window", int(self.ini.winId()))
        w.configure(sibling=base, stack_mode=X.Above) if base else w.configure(stack_mode=X.Below)
        self.d.sync(); QTimer.singleShot(0, self.eventos)

    # --- Menú de aplicaciones
    @staticmethod
    def leer_menu():
        """Las apps de scripts/menu-apps, con sus ventanas abiertas."""
        abiertas = []

        def baja(n, i):
            if n:
                if n.get("client"):
                    abiertas.append((n["id"], i, bool(n["hidden"]), {n["client"]["className"].lower(), n["client"]["instanceName"].lower()}))
                baja(n["firstChild"], i); baja(n["secondChild"], i)
        try:
            i = 0
            for m in json.loads(leer("bspc", "wm", "-d"))["monitors"]:
                for e in m["desktops"]:
                    i += 1; baja(e["root"], i)
        except (ValueError, KeyError):
            pass
        apps = MENU.datos()
        for a in apps:
            v = [x for x in abiertas if x[3] & (a["clases"] | CLASES.get(a["id"], set()))]
            v.sort(key=lambda x: x[2])                 # antes las que se ven que las ocultas
            a.update(ventanas=[x[0] for x in v], abierta=v[0][1] if v else 0, oculta=bool(v) and v[0][2], atajo=ATAJOS.get(a["id"], ""))
            a["clases"] = []
        return apps

    def menu_listo(self, apps):
        if apps != self.apps:
            self.apps = apps
            o = self.men.rootObject(); o.setProperty("apps", apps)
            if self.abierto == "menu":
                o.hacer(False)

    def lanzar_app(self, ident, otra):
        a = next(x for x in self.apps if x["id"] == ident)
        self.cerrar()
        if not PRUEBA:
            MENU.apuntar(ident)
        v = a["ventanas"]
        if v and not otra:
            foco = leer("bspc", "query", "-N", "-n", "focused")
            v = [str(x) for x in v]
            k = v.index(str(int(foco, 16))) if foco and str(int(foco, 16)) in v else -1
            w = v[(k + 1) % len(v)]                   # si ya estás en una, pasa a la siguiente
            lanzar("bspc", "node", w, "-g", "hidden=off", "-f")
        elif ident == "org.gnome.Terminal":
            lanzar(*MENU.TERMINAL.split())
        else:
            lanzar(GUIONES + "abrir-app", a["ruta"])

    def sin_foco(self):
        if self.abierto == "menu" and self.men.isExposed() and not self.men.isActive():
            self.cerrar()                             # otra ventana se puso delante

    def pasar(self, n):
        o = self.vistas[self.abierto].rootObject(); o.setProperty("cual", (o.property("cual") + n) % (5 if self.abierto == "sesion" else 4))

    def abrir(self, cual, ver="Inicio"):
        if self.abierto == cual:
            return self.cerrar()
        if cual == "inicio":
            if self.vacio and not os.path.exists(SIN_FIJO) and app.screenAt(QCursor.pos()) in (app.primaryScreen(), None):
                if self.fijo and ver == "Inicio":
                    return self.desfijar()
                self.cerrar(); self.ini.rootObject().setProperty("ver", ver); self.quitar(False)
                return self.evaluar()
        self.cerrar(); self.osd.hide()
        g = (app.screenAt(QCursor.pos()) or app.primaryScreen()).geometry()
        if cual == "menu":                            # en la pantalla donde estás trabajando
            m = leer("bspc", "query", "-M", "-m", "focused", "--names")
            g = next((p.geometry() for p in app.screens() if p.name() == m), g)
            self.antes = self.d.get_input_focus().focus
        t = self.raiz.get_geometry()
        self.red = self.raiz.create_window(0, 0, t.width, t.height, 0, 0, X.InputOnly, X.CopyFromParent,
                                           override_redirect=True, event_mask=X.ButtonPressMask)
        self.red.map()
        for m in MODOS:
            for k in (self.esc, *(self.teclas if cual in ("pantallas", "sesion") else ())):
                self.raiz.grab_key(k, m, False, X.GrabModeAsync, X.GrabModeAsync)
        self.d.sync()
        self.abierto = cual; self.evaluar()
        if cual == "tablero":
            for f in (estado.leer_equipo, estado.leer_musica, estado.leer_clima):
                estado.aparte(f)
            self.tab.escala(g); self.tab.rootObject().setProperty("salto", 0)
            self.situar(self.tab, g)
            self.tab.rootObject().setProperty("sel", 0); self.tab.show(); self.tab.raise_(); estado.oir(True)
        elif cual in ("atajos", "pantallas", "menu", "sesion"):
            v = self.vistas[cual]; v.escala(g)
            if cual == "pantallas":
                try:
                    a = open(MODO).read().strip()
                except OSError:
                    a = "extender"
                o = v.rootObject(); o.setProperty("actual", a)
                o.setProperty("cual", max(0, ["extender", "monitor", "laptop", "duplicar"].index(a) if a in ("monitor", "laptop", "duplicar") else 0))
            if cual == "sesion":
                o = v.rootObject(); o.setProperty("cual", 0)            # siempre Bloquear: un Enter sin querer no apaga nada
                o.setProperty("ventanas", len(leer("bspc", "query", "-N", "-n", ".window").split()))
                estado.aparte(estado.leer_varios)
                self.velo.setGeometry(app.primaryScreen().virtualGeometry()); self.velo.show(); self.velo.raise_()
            self.situar(v, g)
            if cual == "menu":
                v.rootObject().empezar(); v.show(); v.raise_(); v.requestActivate()
                estado.aparte(self.leer_menu, self.menu_listo); estado.aparte(estado.leer_red)
            else:
                v.show(); v.raise_()
        else:
            self.ini.rootObject().setProperty("ver", ver)
            self.preparar(g); self.ini.raise_()
        self.tic.start(1000)

    def cerrar(self):
        if not self.abierto:
            return
        if self.abierto == "menu" and self.men.isActive() and hasattr(self.antes, "id"):
            try:
                self.antes.set_input_focus(X.RevertToPointerRoot, X.CurrentTime); self.d.sync()
            except Exception:
                pass
        self.vistas[self.abierto].hide(); self.velo.hide()
        if self.abierto == "tablero":
            estado.oir(False)
        self.abierto = ""
        self.tic.start(2000) if self.fijo else self.tic.stop()
        for m in MODOS:
            for k in (self.esc, *self.teclas):
                self.raiz.ungrab_key(k, m)
        self.red.destroy(); self.d.sync()
        self.evaluar()

    def indicador(self, tipo):
        if self.abierto == "inicio" or (self.fijo and time.time() - estado.toco < 1.5):
            return
        estado.poner({"tipo": tipo})
        g = app.primaryScreen().geometry(); self.osd.escala(g)
        self.osd.setPosition(g.x() + (g.width() - self.osd.width()) // 2, g.y() + g.height() - 72 - self.osd.height())
        self.osd.show(); self.osd.raise_(); self.fuera.start()


def orden(o):
    if o == "pantallas" and ventanas.abierto == o:
        ventanas.pasar(1)                 # Super+P otra vez: la siguiente
    elif o in ("tablero", "atajos", "pantallas", "menu", "sesion"):
        ventanas.abrir(o)
    elif o in ("inicio", "ajustes", "avisos"):
        ventanas.abrir("inicio", "Avisos" if o == "avisos" else "Inicio")
    elif o == "brillo":
        estado.aparte(estado.leer_brillo, lambda r: (estado.poner(r), ventanas.indicador("bri")))
    elif o == "noche":
        estado.pulsar("noche")
    elif o == "fijo":                     # Inicio siempre a la vista en los escritorios vacíos: sí o no
        estado.marca(SIN_FIJO, not os.path.exists(SIN_FIJO)); ventanas.quitar(False); ventanas.evaluar()
    elif o == "cerrar":
        ventanas.cerrar()


def hay_orden():
    try:
        while True:
            orden(srv.recv(64).decode().strip())
    except BlockingIOError:
        pass


def cambia_sonido():
    def listo(r):
        antes = (estado.v["vol"], estado.v["mudo"])
        estado.poner(r)
        if listo.ya and antes != (r["vol"], r["mudo"]):
            ventanas.indicador("vol")
        listo.ya = True
    listo.ya = cambia_sonido.ya; cambia_sonido.ya = True
    estado.aparte(estado.leer_sonido, listo)


cambia_sonido.ya = False


def escucha_sonido():
    if re.search(r" on (sink|source|server) ", bytes(pa.readAllStandardOutput()).decode(errors="ignore")):
        rebote.start()


def contar():
    n = str(estado.v["cuantos"])
    if n != contar.antes:
        contar.antes = n
        with open(CUENTA, "w") as f:
            f.write(n)
        if not PRUEBA:
            lanzar("polybar-msg", "action", "#avisos.hook.0")


contar.antes = None

# Una sola copia
with socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as c:
    try:
        c.connect(ENCHUFE); sys.exit("El panel ya está en marcha")
    except OSError:
        pass
if os.path.exists(ENCHUFE):
    os.remove(ENCHUFE)
srv = socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM); srv.bind(ENCHUFE); srv.setblocking(False)

signal.signal(signal.SIGTERM, signal.SIG_DFL)
signal.signal(signal.SIGINT, signal.SIG_DFL)
app = QGuiApplication(["panel-morado"]); app.setQuitOnLastWindowClosed(False)
iconos.empezar()
MENU = cargar("menu_apps", GUIONES + "menu-apps")
estado = Estado(); ventanas = Ventanas()
estado.cambio.connect(contar); contar()
oye = QSocketNotifier(srv.fileno(), QSocketNotifier.Read); oye.activated.connect(lambda *_: hay_orden())
bus = QDBusConnection.sessionBus()
bus.connect("org.freedesktop.Notifications", "/org/freedesktop/Notifications", "org.freedesktop.DBus.Properties", "PropertiesChanged", estado.dunst)
estado.aparte(estado.leer_avisos); estado.aparte(estado.leer_brillo)
rebote = QTimer(); rebote.setSingleShot(True); rebote.setInterval(40); rebote.timeout.connect(cambia_sonido)
pa = QProcess(); pa.readyReadStandardOutput.connect(escucha_sonido)
pa.finished.connect(lambda *_: QTimer.singleShot(3000, lambda: pa.start("env", ["LC_ALL=C", "pactl", "subscribe"])))
pa.start("env", ["LC_ALL=C", "pactl", "subscribe"]); cambia_sonido()
espera = QTimer(); espera.setSingleShot(True); espera.setInterval(2500); espera.timeout.connect(lambda: estado.v["noche"] and estado.gama())
def cambian_pantallas(*_):
    ventanas.cerrar(); espera.start(); ventanas.recolocar.start()


for se in (app.screenAdded, app.screenRemoved, app.primaryScreenChanged):
    se.connect(cambian_pantallas)
app.screenAdded.connect(lambda p: p.geometryChanged.connect(cambian_pantallas))
for p in app.screens():
    p.geometryChanged.connect(cambian_pantallas)
espera.start()
mira = QTimer(); mira.setSingleShot(True); mira.setInterval(60); mira.timeout.connect(ventanas.mirar)
bs = QProcess(); bs.readyReadStandardOutput.connect(lambda: (bs.readAllStandardOutput(), mira.start()))
SUSCRIBE = ["subscribe", "desktop_focus", "node_add", "node_remove", "node_transfer", "node_swap", "node_state", "node_flag"]
bs.finished.connect(lambda *_: QTimer.singleShot(3000, lambda: bs.start("bspc", SUSCRIBE)))
bs.start("bspc", SUSCRIBE); QTimer.singleShot(1500, ventanas.mirar)
estado.leer_equipo()
app.exec_()
