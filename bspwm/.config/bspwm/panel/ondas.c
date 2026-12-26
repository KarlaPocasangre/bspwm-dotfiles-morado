/* Escucha lo que suena por los altavoces (no el micrófono) y escribe 40 niveles (0-255) por cuadro.
 * La usa la esfera del clima, solo mientras está abierta. En silencio no escribe nada.
 * Compilar:  gcc -O2 -o ondas ondas.c -lm */
#include <math.h>
#include <signal.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <poll.h>
#include <fcntl.h>
#include <time.h>
#include <unistd.h>
#define N 4096
#define TASA 44100
#define NB 40
#define FPS 30
static float re[N], im[N], hann[N], cs[N / 2], sn[N / 2], alt[NB], vel[NB]; static int16_t anillo[N]; static int pos;
static double ahora(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }
static void fft(void) {
    for (int i = 1, j = 0; i < N; i++) { int b = N >> 1; for (; j & b; b >>= 1) j ^= b; j ^= b;
        if (i < j) { float t = re[i]; re[i] = re[j]; re[j] = t; } }
    memset(im, 0, sizeof im);
    for (int l = 2; l <= N; l <<= 1) for (int i = 0, m = l / 2, s = N / l; i < N; i += l) for (int k = 0; k < m; k++) {
        float c = cs[k * s], q = sn[k * s], a = re[i + k + m] * c - im[i + k + m] * q, b = re[i + k + m] * q + im[i + k + m] * c;
        re[i + k + m] = re[i + k] - a; im[i + k + m] = im[i + k] - b; re[i + k] += a; im[i + k] += b; }
}

static float sens = 1;

static int cuadro(int suena) {
    float o[NB] = {0}; unsigned char s[NB]; int vivo = 0;
    if (suena) {
        for (int i = 0; i < N; i++) re[i] = anillo[(pos + i) % N] / 32768.f * hann[i];
        fft(); float mayor = 0;
        for (int i = 0; i < NB; i++) {
            double f0 = 45 * pow(12000 / 45., (double)i / NB), b0 = f0 * N / TASA, b1 = 45 * pow(12000 / 45., (i + 1.) / NB) * N / TASA;
            float p = 0;
            if (b1 - b0 < 1.5) { double c = (b0 + b1) / 2; int k = c; float t = c - k; p = hypotf(re[k], im[k]) * (1 - t) + hypotf(re[k + 1], im[k + 1]) * t; }
            else for (int k = b0; k < b1; k++) { float q = hypotf(re[k], im[k]); if (q > p) p = q; }
            o[i] = p * powf(f0 / 100, .42f); if (o[i] > mayor) mayor = o[i];
        }
        if (mayor > .05f) { if (mayor * sens > 1) sens *= .94f; else sens *= mayor * sens < .6f ? 1.03f : 1.004f; if (sens > 20) sens = 20; }
    }
    for (int i = 0; i < NB; i++) {
        float x = powf(o[i] * sens, .75f); if (x > 1) x = 1;
        if (x > alt[i]) { alt[i] += (x - alt[i]) * .6f; vel[i] = 0; } else { vel[i] += .006f; alt[i] -= vel[i]; if (alt[i] < x) alt[i] = x; }
        s[i] = alt[i] * 255; vivo |= s[i];
    }
    if (write(1, s, NB) != NB) exit(0);
    return vivo;
}
int main(void) {
    for (int i = 0; i < N; i++) hann[i] = (.5 - .5 * cos(2 * M_PI * i / N)) * 4 / N;
    for (int i = 0; i < N / 2; i++) { cs[i] = cos(2 * M_PI * i / N); sn[i] = -sin(2 * M_PI * i / N); }
    prctl(PR_SET_PDEATHSIG, SIGTERM); int t[2]; if (pipe(t)) return 1;
    if (!fork()) {
        prctl(PR_SET_PDEATHSIG, SIGTERM); dup2(t[1], 1); close(t[0]); close(t[1]); int n = open("/dev/null", O_RDWR); dup2(n, 0); dup2(n, 2);
        execlp("pw-record", "pw-record", "-P", "{ stream.capture.sink=true node.passive=true node.name=esfera-musica }", "--rate", "44100",
               "--channels", "1", "--format", "s16", "--latency", "20ms", "-", (char *)0); _exit(127);
    }
    close(t[1]); double sig = 0, ruido = 0; int vivo = 0;
    for (;;) {
        double T = ahora(), esp = vivo || ruido > T ? fmax(0, sig - T) * 1000 : -1; struct pollfd p = {t[0], POLLIN, 0};
        poll(&p, 1, esp < 0 ? -1 : (int)ceil(esp)); T = ahora();
        if (p.revents) { int16_t b[2048]; int n = read(t[0], b, sizeof b); if (n <= 0) return 0;
            for (int i = 0; i < n / 2; i++) { anillo[pos] = b[i]; pos = (pos + 1) % N; if (abs(b[i]) > 8) ruido = T + .3; } }
        if (T >= sig && (vivo || ruido > T)) { sig = (T - sig > .2 ? T : sig) + 1. / FPS; vivo = cuadro(ruido > T); }
    }
}
