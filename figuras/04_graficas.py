"""Gráficas pequeñas del capítulo 4: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap04.py, que importa el modelo de hdl/04a-coma-fija y los de las soluciones.
Salida: png/04-g-<nombre>.png.   Uso: python figuras/04_graficas.py [nombre ...]
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
import matplotlib.ticker  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap04 as C  # noqa: E402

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
    fig.savefig(PNG / f"04-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def c2():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.7, 1]})
    k = np.arange(16)
    a.step(k, k, where="mid", color=G1, ls=":", label="sin signo")
    a.step(k, [C.c2(v, 4) for v in k], where="mid", color="k", label="complemento a dos")
    a.axhline(0, color=G2, lw=0.5)
    a.set_xticks([0, 4, 8, 12, 15])
    a.set_xticklabels(["0000", "0100", "1000", "1100", "1111"])
    a.set_xlabel("patrón de 4 bits")
    a.set_ylabel("valor")
    a.legend(loc="upper left")
    t = np.linspace(0, 2 * np.pi, 200)
    b.plot(np.cos(t), np.sin(t), color=G2, lw=0.6)
    for v in range(16):
        th = np.pi / 2 - 2 * np.pi * v / 16
        b.plot(np.cos(th), np.sin(th), "o", ms=2.5, color="k" if v < 8 else G1)
        b.text(1.32 * np.cos(th), 1.32 * np.sin(th), coma(C.c2(v, 4)), ha="center", va="center", fontsize=7)
    b.annotate("", xy=(0.35, 0.9), xytext=(-0.35, 0.9), arrowprops=dict(arrowstyle="->", lw=0.6))
    b.text(0, 0, "+1 en\nsentido\nhorario", ha="center", va="center", fontsize=7)
    b.set_aspect("equal")
    b.set_xlim(-1.6, 1.6)
    b.set_ylim(-1.6, 1.6)
    b.axis("off")
    guardar(fig, "c2")


@grafica
def negacion():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    x = np.arange(-8, 8)
    neg = [C.c2(((~int(v)) + 1) & 15, 4) for v in x]
    a.plot(x, -x, color=G2, lw=2.5, label="−x exacto")
    a.plot(x, neg, "o", ms=3, color="k", label="~x + 1 en 4 bits")
    a.annotate("−(−8) = −8:\nel único que no cabe", (-8, -8), xytext=(-4.5, -6.5), fontsize=7,
               arrowprops=dict(arrowstyle="->", lw=0.5))
    a.set_xlabel("x")
    a.set_ylabel("negado")
    a.legend(loc="upper right")
    guardar(fig, "negacion")


@grafica
def qmn():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for fila, (m, n) in enumerate([(4, 0), (2, 2), (1, 3)]):
        vals = [C.c2(v, 4) * 2.0 ** -n for v in range(16)]
        a.plot(vals, [fila] * 16, "|", ms=8, color="k")
        a.plot([min(vals), max(vals)], [fila] * 2, color=G2, lw=0.6)
        a.text(9.2, fila, f"Q{m}.{n}: q = {coma(2.0 ** -n)}", va="center")
    a.set_yticks([])
    a.set_xlim(-8.6, 13)
    a.set_xticks(range(-8, 9, 2))
    a.set_xlabel("valor real de los mismos 16 patrones")
    a.spines["left"].set_visible(False)
    guardar(fig, "qmn")


@grafica
def acumulador():
    fig, (a, b) = panel(2)
    K = np.arange(1, 1025)
    a.loglog(K, K * 2.0 ** 15, color="k", label="peor |suma| de K términos")
    for bits in (16, 20, 24):
        a.axhline(2.0 ** (bits - 1), color=G1, lw=0.5, ls=":")
        a.text(1.2, 2.0 ** (bits - 1) * 1.3, f"cabe en {bits} bits", fontsize=7)
    a.set_xlabel("K (términos)")
    a.set_ylabel("magnitud")
    kk = np.arange(1, 1025)
    b.step(kk, [C.bits_acumulador(16, int(k)) for k in kk], where="post", color="k")
    b.set_xscale("log", base=2)
    b.set_xlabel("K (términos)")
    b.set_ylabel("bits del acumulador (W = 16)")
    guardar(fig, "acumulador")


@grafica
def producto():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1, 1.3]})
    v = np.array([C.c2(k, 4) / 8 for k in range(16)])
    P = np.outer(v, v)
    a.imshow(P, cmap="Greys", origin="lower", extent=(-1.0625, 0.9375, -1.0625, 0.9375))
    a.plot(-1, -1, "s", ms=5, mfc="none", mec="k", mew=1)
    a.set_xlabel("a (Q1.3)")
    a.set_ylabel("b (Q1.3)")
    a.set_xticks([-1, 0, 0.875])
    a.set_yticks([-1, 0, 0.875])
    p = np.sort(P.ravel())
    b.plot(p, "k.", ms=1.5)
    b.axhline(1 - 2 ** -6, color=G1, ls=":", lw=0.6)
    b.text(5, 1.04, "máximo de Q1.6", fontsize=7)
    b.annotate("(−1)·(−1) = +1", (255, 1), xytext=(120, 0.55), fontsize=7, arrowprops=dict(arrowstyle="->", lw=0.5))
    b.set_xlabel("los 256 productos, ordenados")
    b.set_ylabel("a·b")
    guardar(fig, "producto")


@grafica
def modular():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    x = [7, 6, 5, -4, -7, -3]
    s = np.cumsum([0] + x)
    w = [C.c2(int(v) & 15, 4) for v in s]
    a.plot(s, "o-", color=G1, ms=3, label="suma exacta")
    a.plot(w, "s-", color="k", ms=3, label="registro de 4 bits (da la vuelta)")
    a.axhspan(-8, 7, color="0.93", zorder=0)
    a.text(0.1, -7.2, "lo que cabe en 4 bits", fontsize=7)
    a.set_xlabel("término sumado")
    a.set_ylabel("suma parcial")
    a.legend(loc="upper left")
    guardar(fig, "modular")


@grafica
def varianza():
    fig, (a, b) = panel(2)
    e = np.linspace(-0.5, 0.5, 200)
    a.plot(e, e ** 2, color="k")
    a.fill_between(e, e ** 2, color=G2)
    a.axhline(1 / 12, color="k", ls=":", lw=0.6)
    a.text(-0.48, 1 / 12 + 0.012, "media = 1/12", fontsize=7)
    a.set_xlabel("e (en q)")
    a.set_ylabel("e²")
    err = C.errores(1, n=40_000)
    b.hist(err, bins=40, range=(-0.5, 0.5), density=True, color=G2, ec="k", lw=0.3)
    b.axhline(1, color="k", ls=":", lw=0.6)
    b.set_xlabel("error medido (LSB)")
    b.set_ylabel("densidad")
    guardar(fig, "varianza")


@grafica
def truncar():
    fig, (a, b) = panel(2)
    k = 2
    r = np.arange(1 << k)
    a.stem(r, -r / (1 << k), linefmt="k-", markerfmt="ko", basefmt=" ")
    a.axhline(C.sesgo_truncar(k)[0], color=G1, ls=":", lw=0.8)
    a.text(0, C.sesgo_truncar(k)[0] - 0.12, f"media {coma(C.sesgo_truncar(k)[0])} q", fontsize=7)
    a.set_xticks(r)
    a.set_xlabel("parte descartada (k = 2)")
    a.set_ylabel("error (en q)")
    a.set_ylim(-1, 0.15)
    ks = np.arange(1, 17)
    b.plot(ks, [C.sesgo_truncar(int(v))[0] for v in ks], "ko-", ms=2.5)
    b.axhline(-0.5, color=G1, ls=":", lw=0.6)
    b.text(9, -0.47, "−q/2", fontsize=7)
    b.set_xlabel("bits descartados k")
    b.set_ylabel("media del error (en q)")
    guardar(fig, "truncar")


@grafica
def redondeo():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    ks = np.arange(1, 11)
    for modo, marca, nombre in [(0, "o", "truncar"), (1, "s", "empates arriba"), (2, "^", "convergente")]:
        med = []
        for k in ks:
            k = int(k)
            p = [r + (m << k) for m in (0, 1, -1, -2) for r in range(1 << k)]   # todas las partes descartadas
            med.append(np.mean([C.CF.redondea(v, k, modo) * 2 ** k - v for v in p]) / 2 ** k)
        a.plot(ks, med, marca, ms=3.5, color="k", mfc="none" if modo else "k", label=nombre)
    a.plot(ks, [C.sesgo_truncar(int(k))[0] for k in ks], color=G1, lw=0.8)
    a.plot(ks, [C.sesgo_arriba(int(k)) for k in ks], color=G1, lw=0.8, ls="--")
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlabel("bits descartados k")
    a.set_ylabel("media del error (en q)")
    a.legend(loc="center left", bbox_to_anchor=(1.0, 0.5))
    guardar(fig, "redondeo")


@grafica
def acumular():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    ks = np.array([1, 2, 4, 8, 16, 32, 64, 128])
    cada, final = C.acumular(list(ks), ensayos=200)
    a.loglog(ks, cada, "ko", ms=3, label="redondear cada producto")
    a.loglog(ks, final, "ks", ms=3, mfc="none", label="redondear una vez al final")
    a.loglog(ks, np.sqrt(ks / 12), color=G1, lw=0.8)
    a.loglog(ks, np.full(len(ks), math.sqrt(1 / 12)), color=G1, lw=0.8, ls="--")
    a.set_xlabel("K (productos sumados)")
    a.set_ylabel("σ del error (LSB)")
    a.legend(loc="upper left")
    guardar(fig, "acumular")


@grafica
def desborde():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    v = np.arange(-8, 8)
    S = np.add.outer(v, v)
    D = np.where((S > 7) | (S < -8), 1, 0)
    a.imshow(D.T, cmap="Greys", origin="lower", extent=(-8.5, 7.5, -8.5, 7.5), vmin=-0.3, vmax=1.2)
    a.text(4, 4, "a + b > 7", ha="center", fontsize=7, color="w")
    a.text(-5, -5.5, "a + b < −8", ha="center", fontsize=7, color="w")
    a.text(-3.5, 3, "cabe", ha="center", fontsize=7)
    a.set_xlabel("a (4 bits)")
    a.set_ylabel("b (4 bits)")
    a.set_aspect(0.45)
    guardar(fig, "desborde")


@grafica
def saturacion():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    x = np.arange(-20, 20)
    a.plot(x, x, color=G2, lw=2.5, label="ideal")
    a.plot(x, [C.c2(int(v) & 15, 4) for v in x], "k.", ms=3, label="da la vuelta")
    a.plot(x, np.clip(x, -8, 7), color="k", lw=0.9, label="satura")
    a.set_xlabel("resultado exacto")
    a.set_ylabel("registro de 4 bits")
    a.set_ylim(-11, 11)
    a.legend(loc="upper left")
    guardar(fig, "saturacion")


@grafica
def booth():
    fig, (a, b) = panel(2)
    W = 8
    for fila in range(W):
        a.plot(np.arange(W) + fila, [fila] * W, "k.", ms=3)
    a.set_title("base 2: 8 productos parciales", fontsize=7)
    for fila in range(W // 2):
        b.plot(np.arange(W + 1) + 2 * fila, [fila] * (W + 1), "k.", ms=3)
    b.set_title("Booth base 4: 4 productos parciales", fontsize=7)
    for ax in (a, b):
        ax.invert_xaxis()
        ax.invert_yaxis()
        ax.set_xlabel("peso del bit")
        ax.set_ylabel("producto parcial")
        ax.set_ylim(W - 0.5, -0.5)
    guardar(fig, "booth")


@grafica
def dsp():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    w = np.arange(8, 65)
    a.step(w, [C.dsp_necesarios(int(v), 18) for v in w], where="post", color="k", label="bloques de 18 × 18")
    a.step(w, [C.dsp_necesarios(int(v), 27) for v in w], where="post", color=G1, ls="--",
           label="bloques de 27 × 18")
    a.set_xlabel("W (producto W × W con signo)")
    a.set_ylabel("DSP")
    a.yaxis.set_major_locator(matplotlib.ticker.MaxNLocator(integer=True))
    a.legend(loc="upper left")
    guardar(fig, "dsp")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or GRAFICAS:
        GRAFICAS[nombre]()
