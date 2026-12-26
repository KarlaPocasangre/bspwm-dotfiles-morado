/* Barras que siguen la música, dibujadas justo encima del fondo.
 * Compilar:  gcc -O2 -o barras-musica barras-musica.c -lX11 -lm -ldl
 * Escucha lo que suena por los altavoces (no el micrófono) con pw-record.
 * Descansa si hay ventanas en mosaico o a pantalla completa, sin cargador o en silencio. */
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <X11/Xatom.h>
#include <dlfcn.h>
#include <fcntl.h>
#include <math.h>
#include <poll.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

/* ---- Lo que se puede cambiar ---- */
#define ALTO    330                  /* altura máxima de las barras */
#define ANCHO   30                   /* ancho de cada una */
#define HUECO   14                   /* espacio entre ellas */
#define RADIO   5                    /* esquinas de arriba */
#define FPS     30
static const double ABAJO[4]  = {0xc8, 0xad, 0xff, 0.72};   /* color y opacidad abajo */
static const double ARRIBA[4] = {0x9d, 0xbc, 0xff, 0.95};   /* color y opacidad arriba */
#define CORRIENTE "/sys/class/power_supply/ADP1/online"
/* --------------------------------- */

#define N 4096
#define TASA 44100
#define MAXB 200

static Display *d; static Window raiz, v; static GC gc; static XImage *img; static uint32_t *px;
static int alto = ALTO, mx, my, mw, mh, nb, x0; static float alt[MAXB], vel[MAXB]; static int pint[MAXB];
static int lat = -1; static char marca[512];
static pid_t hijo; static int fa = -1; static volatile sig_atomic_t fin;

static double ahora(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }
static void salir(int s) { (void)s; fin = 1; }
static int xerr(Display *a, XErrorEvent *e) { (void)a; (void)e; return 0; }

static int lanzar(char *const a[], pid_t *p) {
    int t[2]; if (pipe(t)) return -1;
    if (!(*p = fork())) {
        prctl(PR_SET_PDEATHSIG, SIGTERM);
        dup2(t[1], 1); close(t[0]); close(t[1]); int n = open("/dev/null", O_RDWR); dup2(n, 0); dup2(n, 2);
        execvp(a[0], a); _exit(127);
    }
    close(t[1]); fcntl(t[0], F_SETFL, O_NONBLOCK); fcntl(t[0], F_SETFD, FD_CLOEXEC); return t[0];
}

static int pantalla(void) {                       /* la principal; 1 si cambió */
    int a = 0, b = 0, w = DisplayWidth(d, 0), h = DisplayHeight(d, 0); char l[256];
    FILE *f = popen("xrandr --listactivemonitors", "r");
    while (f && fgets(l, sizeof l, f)) {
        int w1, h1, a1, b1; char *s = strstr(l, ": ");
        if (s && sscanf(s, ": %*s %d/%*dx%d/%*d+%d+%d", &w1, &h1, &a1, &b1) == 4 && (strchr(l, '*') || strstr(l, " 0: ")))
            { w = w1; h = h1; a = a1; b = b1; if (strchr(l, '*')) break; }
    }
    if (f) pclose(f);
    int c = a != mx || b != my || w != mw || h != mh; mx = a; my = b; mw = w; mh = h; return c;
}

static void apilar(void) {                        /* encima del fondo y debajo de todo lo demás */
    Window r, p, *h = 0, base = 0; unsigned n; if (!XQueryTree(d, raiz, &r, &p, &h, &n)) return;
    for (unsigned i = 0; i < n; i++) {
        XClassHint c = {0, 0}; if (h[i] == v || !XGetClassHint(d, h[i], &c)) continue;
        if ((c.res_name && !strcmp(c.res_name, "fondo-animado")) || (c.res_class && !strcmp(c.res_class, "Bspwm"))) base = h[i];
        if (c.res_name) XFree(c.res_name);
        if (c.res_class) XFree(c.res_class);
    }
    if (h) XFree(h);
    XWindowChanges w = {.sibling = base, .stack_mode = base ? Above : Below};
    XConfigureWindow(d, v, (base ? CWSibling : 0) | CWStackMode, &w);
}

/* Cada barra está ya dibujada entera en px; solo se cambia el trozo que sube o baja. */
static uint32_t color(int y, double k) {
    double t = 1 - (double)y / alto, c[4]; for (int i = 0; i < 4; i++) c[i] = ABAJO[i] + (ARRIBA[i] - ABAJO[i]) * t;
    double a = c[3] * k;
    return (uint32_t)(a * 255 + .5) << 24 | (uint32_t)(c[0] * a + .5) << 16 | (uint32_t)(c[1] * a + .5) << 8 | (uint32_t)(c[2] * a + .5);
}
static void barra(int i, int h) {
    int a = pint[i], y0 = alto - (a > h ? a : h), y1 = alto - (a < h ? a : h) + RADIO, x = x0 + i * (ANCHO + HUECO), sup = alto - h;
    if (a == h) return;
    if (y1 > alto) y1 = alto;
    for (int y = y0; y < y1; y++) for (int c = 0; c < ANCHO; c++) {
        double k = y >= sup;
        if (k && y < sup + RADIO && (c < RADIO || c >= ANCHO - RADIO)) {
            double dx = c < RADIO ? RADIO - c - .5 : c - (ANCHO - RADIO) + .5, dy = sup + RADIO - y - .5;
            k = RADIO - sqrt(dx * dx + dy * dy) + .5; k = k < 0 ? 0 : k > 1 ? 1 : k;
        }
        px[y * mw + x + c] = k > 0 ? color(y, k) : 0;
    }
    XPutImage(d, v, gc, img, x, y0, x, y0, ANCHO, y1 - y0); pint[i] = h;
}

static void colocar(void) {
    double e = mw >= 1600 && mh >= 1000 ? 1 : fmax(.8, fmin(1, fmin(mw / 1666., mh / 930.)));
    alto = ALTO * fmin(1, mh / 1080.);
    int izq = lat && mh >= 700 && mw >= 1200 ? 84 * e : 14, util = mw - izq - 14;
    nb = (util + HUECO) / (ANCHO + HUECO); if (nb > MAXB) nb = MAXB;
    x0 = izq + (util - (nb * (ANCHO + HUECO) - HUECO)) / 2;
    if (img) XDestroyImage(img);
    px = calloc(mw * alto, 4); img = XCreateImage(d, 0, 32, ZPixmap, 0, (char *)px, mw, alto, 32, mw * 4);
    memset(alt, 0, sizeof alt); memset(vel, 0, sizeof vel); memset(pint, 0, sizeof pint);
    XMoveResizeWindow(d, v, mx, my + mh - alto, mw, alto); XClearWindow(d, v);
}

static int16_t anillo[N]; static int pos; static float re[N], im[N], hann[N], cs[N / 2], sn[N / 2];
static void fft(void) {
    for (int i = 1, j = 0; i < N; i++) { int b = N >> 1; for (; j & b; b >>= 1) j ^= b; j ^= b;
        if (i < j) { float t = re[i]; re[i] = re[j]; re[j] = t; } }
    memset(im, 0, sizeof im);
    for (int l = 2; l <= N; l <<= 1) for (int i = 0, m = l / 2, s = N / l; i < N; i += l) for (int k = 0; k < m; k++) {
        float c = cs[k * s], q = sn[k * s], a = re[i + k + m] * c - im[i + k + m] * q, b = re[i + k + m] * q + im[i + k + m] * c;
        re[i + k + m] = re[i + k] - a; im[i + k + m] = im[i + k] - b; re[i + k] += a; im[i + k] += b; }
}

static float sens = 1;
static int cuadro(int suena) {                    /* 1 si queda algo en pantalla */
    float o[MAXB] = {0}; int vivo = 0;
    if (suena) {
        for (int i = 0; i < N; i++) re[i] = anillo[(pos + i) % N] / 32768.f * hann[i];
        fft(); float mayor = 0;
        for (int i = 0; i < nb; i++) {
            double f0 = 45 * pow(12000 / 45., (double)i / nb), f1 = 45 * pow(12000 / 45., (i + 1.) / nb), b0 = f0 * N / TASA, b1 = f1 * N / TASA;
            float p = 0;
            if (b1 - b0 < 1.5) {                  /* graves: entre dos muestras */
                double c = (b0 + b1) / 2; int k = c; float t = c - k;
                p = hypotf(re[k], im[k]) * (1 - t) + hypotf(re[k + 1], im[k + 1]) * t;
            } else for (int k = b0; k < b1; k++) { float q = hypotf(re[k], im[k]); if (q > p) p = q; }
            o[i] = p * powf(f0 / 100, .42f); if (o[i] > mayor) mayor = o[i];
        }
        if (mayor > .05f) { if (mayor * sens > 1) sens *= .94f; else sens *= mayor * sens < .6f ? 1.03f : 1.004f; if (sens > 20) sens = 20; }
        for (int i = 0; i < nb; i++) { o[i] = powf(o[i] * sens, .75f); if (o[i] > 1) o[i] = 1; }
    }
    for (int i = 0; i < nb; i++) {
        if (o[i] > alt[i]) { alt[i] += (o[i] - alt[i]) * .6f; vel[i] = 0; }
        else { vel[i] += .006f; alt[i] -= vel[i]; if (alt[i] < o[i]) alt[i] = o[i]; }
        int h = alt[i] * (alto - 6); if (h < 2) h = 0;
        barra(i, h); vivo |= h;
    }
    XFlush(d); return vivo;
}

static int libre(void) {                          /* ¿se ve el escritorio de la pantalla principal? */
    char c = '1'; int f = open(CORRIENTE, O_RDONLY); if (f >= 0) { if (read(f, &c, 1) < 1) c = '1'; close(f); }
    if (c == '0') return 0;
    FILE *p = popen("bspc query -N -m primary -d .active -n '.window.!floating.!hidden' 2>/dev/null", "r");
    char l[64]; int hay = p && fgets(l, sizeof l, p); if (p) pclose(p); return !hay;
}

int main(void) {
    if (!(d = XOpenDisplay(0))) return 1;
    raiz = DefaultRootWindow(d); XSetErrorHandler(xerr); fcntl(ConnectionNumber(d), F_SETFD, FD_CLOEXEC);
    struct sigaction s = {.sa_handler = salir}; sigaction(SIGTERM, &s, 0); sigaction(SIGINT, &s, 0);
    snprintf(marca, sizeof marca, "%s/.config/bspwm/barra/lateral-oculta", getenv("HOME"));
    for (int i = 0; i < N; i++) hann[i] = (.5 - .5 * cos(2 * M_PI * i / N)) * 4 / N;
    for (int i = 0; i < N / 2; i++) { cs[i] = cos(2 * M_PI * i / N); sn[i] = -sin(2 * M_PI * i / N); }
    XVisualInfo vi; if (!XMatchVisualInfo(d, 0, 32, TrueColor, &vi)) return 1;
    XSetWindowAttributes a = {.override_redirect = True, .background_pixel = 0, .border_pixel = 0, .colormap = XCreateColormap(d, raiz, vi.visual, AllocNone)};
    v = XCreateWindow(d, raiz, 0, 0, 10, 10, 0, 32, InputOutput, vi.visual, CWOverrideRedirect | CWBackPixel | CWBorderPixel | CWColormap, &a);
    XClassHint ch = {"barras-musica", "barras-musica"}; XSetClassHint(d, v, &ch); XStoreName(d, v, "barras-musica");
    Atom t = XInternAtom(d, "_NET_WM_WINDOW_TYPE_DESKTOP", 0);       /* picom: sin sombra ni desenfoque */
    XChangeProperty(d, v, XInternAtom(d, "_NET_WM_WINDOW_TYPE", 0), XA_ATOM, 32, PropModeReplace, (void *)&t, 1);
    void *ext = dlopen("libXext.so.6", RTLD_LAZY);                   /* el ratón la atraviesa */
    void (*forma)(Display *, Window, int, int, int, XRectangle *, int, int, int) = ext ? dlsym(ext, "XShapeCombineRectangles") : 0;
    if (forma) forma(d, v, 2, 0, 0, 0, 0, 0, 0);
    gc = XCreateGC(d, v, 0, 0); XSelectInput(d, raiz, StructureNotifyMask); XSelectInput(d, v, ExposureMask);

    pid_t pb; char *sub[] = {"bspc", "subscribe", "desktop_focus", "monitor_focus", "node_add", "node_remove", "node_transfer", "node_swap", "node_state", "node_flag", 0};
    int fb = lanzar(sub, &pb), mapa = 0, activo = 0, mirar = 1, pant = 1, vivo = 0; double sig = 0, seg = 0, ruido = 0, reintento = 0;
    char *grab[] = {"pw-record", "-P", "{ stream.capture.sink=true node.passive=true node.name=barras-musica }", "--rate", "44100",
                    "--channels", "1", "--format", "s16", "--latency", "20ms", "-", 0};
    while (!fin) {
        double T = ahora();
        if (T >= seg) {                           /* cada 2 s: cargador, barra lateral, fondo reiniciado */
            seg = T + 2; mirar = 1; int l = access(marca, F_OK) != 0; if (l != lat) { lat = l; pant = 2; }
            while (waitpid(-1, 0, WNOHANG) > 0);
        }
        if (pant) { if (pantalla() || pant == 2) colocar(); pant = 0; }
        if (mirar) {
            mirar = 0; int l = libre();
            if (l != activo) {
                activo = l;
                if (!l) { if (hijo > 0) kill(hijo, SIGTERM); if (fa >= 0) close(fa); fa = -1; hijo = 0; ruido = 0; memset(anillo, 0, sizeof anillo);
                          if (mapa) { XUnmapWindow(d, v); mapa = 0; } colocar(); vivo = 0; }
            }
            if (mapa) apilar();
            XFlush(d);
        }
        if (activo && fa < 0 && T >= reintento) { reintento = T + 2; fa = lanzar(grab, &hijo); }
        struct pollfd p[3] = {{fb, POLLIN, 0}, {ConnectionNumber(d), POLLIN, 0}, {fa, POLLIN, 0}};
        double esp = seg - T; if (vivo || ruido > T) esp = sig - T; if (esp < 0) esp = 0;
        poll(p, 3, (int)ceil(esp * 1000)); T = ahora();
        if (p[0].revents) { char b[4096]; int n = read(fb, b, sizeof b); if (n > 0) mirar = 1; else if (!n) break; }   /* bspwm se cerró */
        while (XPending(d)) { XEvent e; XNextEvent(d, &e); if (e.type == ConfigureNotify && e.xconfigure.window == raiz) pant = 1;
            if (e.type == Expose) XPutImage(d, v, gc, img, 0, 0, 0, 0, mw, alto); }
        if (fa >= 0 && p[2].revents) {
            int16_t b[4096]; int n;
            while ((n = read(fa, b, sizeof b)) > 0) for (int i = 0; i < n / 2; i++) { anillo[pos] = b[i]; pos = (pos + 1) % N; if (abs(b[i]) > 8) ruido = T + .3; }
            if (!n) { close(fa); fa = -1; hijo = 0; }
        }
        if (activo && T >= sig && (vivo || ruido > T)) {
            sig = (T - sig > .2 ? T : sig) + 1. / FPS;
            if (!mapa) { XMapWindow(d, v); mapa = 1; apilar(); }
            vivo = cuadro(ruido > T);
        }
    }
    if (hijo > 0) kill(hijo, SIGTERM);
    kill(pb, SIGTERM); XCloseDisplay(d); return 0;
}
