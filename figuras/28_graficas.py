"""Gráficas pequeñas del capítulo 28: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen del
modelo bit a bit de hdl/28a-fft a través de calculos/cap28.py.
Salida: png/28-g-<nombre>.png.   Uso: python figuras/28_graficas.py [nombre ...]
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap28 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"


def grafica(f):
    GRAFICAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def panel(n=2, **kw):
    return plt.subplots(1, n, figsize=(4.6, 1.8), **kw)


def guardar(fig, nombre):
    for a in fig.axes:
        if not a.axison:
            continue
        a.spines[["top", "right"]].set_visible(False)
        if a.get_xscale() == "linear":
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"28-g-{nombre}.png", dpi=300)
    plt.close(fig)


def flecha(a, z0, z1, color="k", texto=None, dx=0.0, dy=0.0, lw=0.9):
    a.annotate("", (z1.real, z1.imag), (z0.real, z0.imag),
               arrowprops={"arrowstyle": "->", "lw": lw, "color": color})
    if texto:
        a.text(z1.real + dx, z1.imag + dy, texto, fontsize=7, color=color)


# ---------------------------------------------------------------- la DFT
@grafica
def dft():
    N = 8
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1, 1.7]})
    t = np.linspace(0, 2 * np.pi, 200)
    a.plot(np.cos(t), np.sin(t), color=G2, lw=0.6)
    for n in range(N):
        w = np.exp(-2j * np.pi * n / N)
        a.plot(w.real, w.imag, "o", color="k", ms=3)
        a.text(1.2 * w.real, 1.2 * w.imag, f"$W_8^{n}$", ha="center", va="center", fontsize=7)
    a.annotate("", (np.cos(-np.pi / 4), np.sin(-np.pi / 4)), (1, 0),
               arrowprops={"arrowstyle": "->", "lw": 0.6, "connectionstyle": "arc3,rad=-0.3"})
    a.set_aspect("equal")
    a.set_xlim(-1.5, 1.5)
    a.set_ylim(-1.5, 1.5)
    a.axis("off")
    N = 16
    n = np.arange(N)
    x = np.exp(2j * np.pi * 3 * n / N) + 0.5 * np.exp(-2j * np.pi * 5 * n / N)
    X = np.abs(np.fft.fft(x)) / N
    b.stem(np.arange(N), X, linefmt="k-", markerfmt="ko", basefmt=" ")
    b.set_xlabel("bin k")
    b.set_ylabel("|X[k]|/N")
    b.set_xticks([0, 3, 8, 11, 15])
    b.text(3.4, 0.95, "tono en +3", fontsize=7)
    b.text(11.4, 0.5, "tono en −5 = 11", fontsize=7)
    guardar(fig, "dft")


@grafica
def coste():
    N = 2.0 ** np.arange(3, 13)
    fig, a = panel(1)
    a.loglog(N, N ** 2, "k-", label="DFT directa: N²")
    a.loglog(N, N / 2 * np.log2(N), "k--", label="FFT radix-2: (N/2)·log₂N")
    for k in (256,):
        a.plot([k, k], [k / 2 * math.log2(k), k * k], color=G1, lw=0.6)
        a.text(k * 1.15, 4000, f"×{C.cifras_cache()['ahorro_256']}", fontsize=7)
    a.set_xlabel("puntos N")
    a.set_ylabel("productos complejos")
    a.legend(loc="upper left")
    guardar(fig, "coste")


@grafica
def dif():
    N = 16
    n = np.arange(N)
    x = np.exp(2j * np.pi * 3 * n / N) + 0.6 * np.exp(2j * np.pi * 6 * n / N) + 0.3 * np.exp(2j * np.pi * 9 * n / N)
    X = np.fft.fft(x) / N
    g = x[:8] + x[8:]
    h = (x[:8] - x[8:]) * np.exp(-2j * np.pi * np.arange(8) / N)
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1, 1.5]})
    a.plot(n[:8], x.real[:8], "ko-", ms=3, lw=0.6, label="n < N/2: a")
    a.plot(n[8:], x.real[8:], "s-", ms=3, lw=0.6, color=G1, mfc="white", label="n ≥ N/2: b")
    a.set_xlabel("n")
    a.set_ylabel("Re x[n]")
    a.set_ylim(-1.3, 2.9)
    a.legend(loc="upper center", fontsize=7, ncol=2)
    b.stem(n, np.abs(X), linefmt=G2, markerfmt=" ", basefmt=" ")
    G = np.fft.fft(g) / N
    H = np.fft.fft(h) / N
    b.plot(n[::2], np.abs(G), "s", ms=4, mfc="white", mec="k", label="DFT₈(g) → X[2r]")
    b.plot(n[1::2], np.abs(H), "^", ms=4, color=G1, label="DFT₈(h) → X[2r+1]")
    b.set_xlabel("bin k")
    b.set_ylabel("|X[k]|/N")
    b.legend(loc="upper right", fontsize=7)
    b.set_ylim(0, 1.25)
    guardar(fig, "dif")


@grafica
def mariposa():
    a0, b0 = 0.8 + 0.5j, 0.2 - 0.6j
    w = np.exp(-2j * np.pi * 1 / 8)
    fig, (a, b) = panel(2)
    for ax in (a, b):
        ax.axhline(0, color=G2, lw=0.5)
        ax.axvline(0, color=G2, lw=0.5)
        ax.set_aspect("equal")
        ax.set_xlim(-0.4, 1.3)
        ax.set_ylim(-0.8, 0.9)
    flecha(a, 0, a0, texto="a", dx=0.03)
    flecha(a, 0, b0, texto="b", dx=0.03)
    flecha(a, 0, (a0 + b0) / 2, color=G1, texto="(a+b)/2", dx=0.03, dy=-0.17)
    flecha(b, 0, (a0 - b0) / 2, color=G1, texto="(a−b)/2", dx=0.03, dy=0.02)
    flecha(b, 0, (a0 - b0) / 2 * w, texto="(a−b)·W/2", dx=0.0, dy=-0.2)
    b.text(0.62, 0.3, "giro de −45°", fontsize=7)
    a.set_title("suma", fontsize=7)
    b.set_title("diferencia y giro", fontsize=7)
    guardar(fig, "mariposa")


@grafica
def bitrev():
    N = 16
    fig, a = panel(1)
    for n in range(N):
        r = int(f"{n:04b}"[::-1], 2)
        a.plot([0, 1], [n, r], color="k" if n in (1, 6) else G2, lw=0.9 if n in (1, 6) else 0.5)
        a.text(-0.03, n, f"{n:04b}", ha="right", va="center", fontsize=7)
        a.text(1.03, n, f"{n:04b}", ha="left", va="center", fontsize=7)
    a.text(0, 16.3, "posición de salida p", ha="center", fontsize=7)
    a.text(1, 16.3, "bin k = rev(p)", ha="center", fontsize=7)
    a.set_xlim(-0.35, 1.35)
    a.set_ylim(-0.8, 17.2)
    a.axis("off")
    guardar(fig, "bitrev")


@grafica
def retardo():
    N = 256
    S = 8
    D = [N >> (s + 1) for s in range(S)]
    fig, (a, b) = panel(2)
    a.bar(range(S), D, color=G2, edgecolor="k", lw=0.5)
    for s, d in enumerate(D):
        a.text(s, d + 3, str(d), ha="center", fontsize=7)
    a.set_xlabel("etapa s")
    a.set_ylabel("retardo D (muestras)")
    a.set_ylim(0, 145)
    Ns = 2 ** np.arange(3, 13)
    b.loglog(Ns, Ns - 1, "k-", label="retardos SDF: N − 1")
    b.loglog(Ns, 2 * Ns - 1, "k--", label="con reordenación: 2N − 1")
    b.loglog(Ns, [C.FFT.latencia(int(n)) for n in Ns], ":", color=G1, label="latencia (muestras)")
    b.set_xlabel("puntos N")
    b.set_ylabel("palabras")
    b.legend(loc="lower right", fontsize=7)
    guardar(fig, "retardo")


@grafica
def multiplicadores():
    Ns = 2 ** np.arange(4, 13)
    fig, a = panel(1)
    a.semilogx(Ns, [C.multiplicadores(int(n))[0] for n in Ns], "ko-", ms=3, label="radix-2 SDF (28a): 4·(log₂N − 2)")
    a.semilogx(Ns, [C.multiplicadores(int(n))[1] for n in Ns], "s--", color=G1, ms=3, mfc="white",
               label="radix-2² SDF: 4·(log₄N − 1)")
    a.set_xscale("log", base=2)
    a.set_xlabel("puntos N")
    a.set_ylabel("multiplicadores reales")
    a.axhline(28, color=G2, lw=0.6)
    a.text(16, 29, "DSP de la ECP5 25K", fontsize=7)
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "multiplicadores")


@grafica
def crecimiento():
    N = 256
    fig, a = panel(1)
    s = np.arange(9)
    a.semilogy(s, 2.0 ** s, color=G2, lw=2.5, label="cota 2ˢ")
    a.semilogy(s, C.crecimiento(N, "continua"), "ko-", ms=3, label="continua: crece ×2")
    a.semilogy(s, C.crecimiento(N, "tono"), "s--", ms=3, color=G1, mfc="white", label="tono en un bin")
    a.semilogy(s, C.crecimiento(N, "blanco"), "^:", ms=3, color="k", label="ruido blanco: ≈ √2ˢ")
    a.set_xlabel("etapas recorridas (N = 256, sin escalar)")
    a.set_ylabel("máx. componente / entrada")
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "crecimiento")


@grafica
def componente():
    fig, (a, b) = panel(2)
    a0, b0 = 1 + 1j, -1 - 1j
    w = np.exp(-1j * np.pi / 4)
    for ax in (a, b):
        ax.axhline(0, color=G2, lw=0.5)
        ax.axvline(0, color=G2, lw=0.5)
        ax.set_aspect("equal")
    sq = np.array([1 + 1j, -1 + 1j, -1 - 1j, 1 - 1j, 1 + 1j])
    a.plot(sq.real, sq.imag, color=G1, lw=0.6, ls="--")
    flecha(a, 0, a0, texto="a", dx=0.05)
    flecha(a, 0, b0, texto="b", dx=-0.25, dy=-0.2)
    flecha(a, 0, (a0 - b0) * w, texto="(a−b)·W₈¹", dx=-0.75, dy=0.12)
    a.set_xlim(-1.5, 3.1)
    a.set_ylim(-1.5, 1.5)
    a.set_yticks([-1, 0, 1])
    b.set_yticks([-1, 0, 1])
    a.text(1.4, -0.4, "2√2 = {:.2f}".format(2 * math.sqrt(2)).replace(".", ","), fontsize=7)
    a.set_title("componentes ≤ 1: sale 2√2", fontsize=7)
    t = np.linspace(0, 2 * np.pi, 200)
    b.plot(np.cos(t), np.sin(t), "k", lw=0.8)
    b.plot(sq.real, sq.imag, color=G1, lw=0.6, ls="--")
    z = (1 + 1j) * np.exp(-1j * np.pi / 4)
    flecha(b, 0, 1 + 1j, color=G1)
    flecha(b, 0, z, texto="√2 > 1", dx=-0.5, dy=0.12)
    b.set_xlim(-1.6, 1.6)
    b.set_ylim(-1.5, 1.5)
    b.set_title("con |x| ≤ 1, componentes ≤ 1", fontsize=7)
    guardar(fig, "componente")


@grafica
def redondeo():
    v = np.arange(-8, 9)
    par = C.FFT.mitad(v) - v / 2
    arr = ((v + 1) >> 1) - v / 2
    fig, (a, b) = panel(2)
    a.plot(v - 0.15, arr, "s", ms=3, mfc="white", mec="k", label="suma ½ y trunca")
    a.plot(v + 0.15, par, "ko", ms=2.5, label="al par")
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlabel("v (entero)")
    a.set_ylabel("error de v/2 (LSB)")
    a.set_ylim(-0.8, 0.9)
    a.legend(loc="upper left", fontsize=7, ncol=2)
    s = C.sesgo_redondeo()
    b.bar([0, 1], [s["arriba"], s["par"]], color=[G2, "k"], width=0.5)
    b.axhline(8 / 4, color=G1, ls="--", lw=0.6)
    b.text(0.55, 2.03, "S/4 = 2", fontsize=7)
    b.set_xticks([])
    b.text(0, -0.25, "suma ½", ha="center", va="top", fontsize=7)
    b.text(1, -0.25, "al par", ha="center", va="top", fontsize=7)
    b.set_ylabel("sesgo del bin 0 (LSB)")
    b.set_ylim(-0.3, 2.5)
    b.set_xlim(-0.6, 1.6)
    guardar(fig, "redondeo")


@grafica
def ruido():
    N, S = 256, 8
    inj = C.inyectado(N)
    peso = 2.0 ** -(S - 1 - np.arange(S))
    fig, (a, b) = panel(2)
    a.bar(np.arange(S) - 0.2, inj, width=0.4, color=G2, edgecolor="k", lw=0.4, label="σₛ² medido")
    a.bar(np.arange(S) + 0.2, [C.sigma_etapa(N, s) for s in range(S)], width=0.4, color="white",
          edgecolor="k", lw=0.4, label="estimación")
    a.set_xlabel("etapa s")
    a.set_ylabel("ruido añadido (LSB²)")
    a.legend(loc="upper center", fontsize=7, ncol=2)
    a.set_ylim(0, 0.52)
    b.bar(np.arange(S), inj * peso, color="k", width=0.6)
    b.set_xlabel("etapa s")
    b.set_ylabel("aporte a la salida (LSB²)")
    b.text(0.2, 0.18, f"suma medida {C.cifras_cache()['ruido_256']}\nestimada {C.cifras_cache()['ruido_teo_256']}",
           fontsize=7)
    guardar(fig, "ruido")


def _snr_n(previa):
    Ns = [16, 32, 64, 128, 256, 512, 1024]
    return Ns, [C.snr(n, previa=previa) for n in Ns]


@grafica
def snr_escalada():
    Ns, s = _snr_n(False)
    fig, a = panel(1)
    a.semilogx(Ns, s, "ko", ms=3.5, label="medida en el modelo de 28a")
    th = [10 * math.log10((C.A16 ** 2 / 2 / n) / C.ruido_teorico(n)) for n in Ns]
    a.semilogx(Ns, th, "k-", lw=0.7, label="estimación: −3 dB al doblar N")
    a.set_xscale("log", base=2)
    a.set_xlabel("puntos N")
    a.set_ylabel("SNR (dB)")
    a.legend(loc="upper right")
    guardar(fig, "snr-escalada")


@grafica
def snr_sin_escala():
    Ns, s = _snr_n(True)
    Ne, se = _snr_n(False)
    fig, a = panel(1)
    a.semilogx(Ns, s, "s", ms=3.5, mfc="white", mec="k", label="entrada /N, sin escalar")
    th = [10 * math.log10((C.A16 ** 2 / 2 / n) / C.ruido_teorico(n, escala=False)) for n in Ns]
    a.semilogx(Ns, th, "k--", lw=0.7, label="teoría: −6 dB al doblar N")
    a.semilogx(Ne, se, "o", ms=3, color=G1, label="escalada (la de arriba)")
    a.set_xscale("log", base=2)
    a.set_xlabel("puntos N")
    a.set_ylabel("SNR (dB)")
    a.legend(loc="lower left")
    guardar(fig, "snr-sin-escala")


@grafica
def giros():
    Ts = list(range(8, 21))
    fig, a = panel(1)
    a.plot(Ts, [C.snr(256, T=t) for t in Ts], "ko-", ms=3, label="SNR medida, N = 256, W = 16")
    a.axhline(C.snr(256, T=24), color=G1, ls="--", lw=0.6)
    a.text(8.2, C.snr(256, T=24) + 1, "límite de los datos de 16 bits", fontsize=7)
    a.axvline(18, color=G2, lw=0.6)
    a.text(18.2, 45, "T = 18\n(28a)", fontsize=7)
    a.set_xlabel("bits de los factores de giro T")
    a.set_ylabel("SNR (dB)")
    a.legend(loc="lower right")
    guardar(fig, "giros")


@grafica
def dirichlet():
    N = 256
    d = np.linspace(-4, 4, 2001)
    th = 2 * np.pi * d / N
    th[np.abs(th) < 1e-12] = 1e-12
    rect = C.dirichlet(th, N)
    n = np.arange(N)
    w = 0.5 - 0.5 * np.cos(2 * np.pi * n / N)
    hann = np.abs([np.sum(w * np.exp(-1j * t * n)) for t in th]) / np.sum(w)
    fig, (a, b) = panel(2)
    a.plot(d, 20 * np.log10(np.maximum(rect, 1e-6)), "k-", label="rectangular")
    a.plot(d, 20 * np.log10(np.maximum(hann, 1e-6)), "--", color=G1, label="Hann")
    a.set_ylim(-60, 3)
    a.set_xlabel("desviación del bin (bins)")
    a.set_ylabel("ganancia (dB)")
    a.axhline(C.lobulo_lateral(False), color=G2, lw=0.5)
    a.text(-4, C.lobulo_lateral(False) + 1.5, "−13 dB", fontsize=7)
    m = np.linspace(-0.5, 0.5, 101)
    b.plot(m, [20 * math.log10(C.dirichlet(max(abs(2 * math.pi * x / N), 1e-12), N)) for x in m], "k-",
           label="rectangular")
    hm = [20 * math.log10(abs(np.sum(w * np.exp(2j * np.pi * x * n / N))) / np.sum(w)) for x in m]
    b.plot(m, hm, "--", color=G1, label="Hann")
    b.set_xlabel("tono entre dos bins (bins)")
    b.set_ylabel("pérdida (dB)")
    b.legend(loc="lower center", fontsize=7)
    guardar(fig, "dirichlet")


@grafica
def rango():
    Ns = [16, 32, 64, 128, 256, 512, 1024]
    fig, a = panel(1)
    a.semilogx(Ns, [C.rango_tono(n) for n in Ns], "ko", ms=3.5, label="tono a plena escala: peor bin de error")
    a.semilogx(Ns, [10 * math.log10(C.A16 ** 2 / C.ruido_teorico(n)) for n in Ns], "k-", lw=0.7,
               label="10·log₁₀(A²/σ²ₛₐₗ) con σ² estimada")
    a.semilogx(Ns, [10 * math.log10((C.A16 ** 2 / 2 / n) / C.ruido(n)[1]) for n in Ns], "^", ms=3,
               color=G1, label="ruido blanco: SNR por bin (cae)")
    a.set_xscale("log", base=2)
    a.set_xlabel("puntos N")
    a.set_ylabel("dB")
    a.set_ylim(38, 100)
    a.legend(loc="lower left", fontsize=7)
    guardar(fig, "rango")


_CACHE = {}


def _cifras():
    if not _CACHE:
        _CACHE.update(C.cifras())
    return _CACHE


C.cifras_cache = _cifras

if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
