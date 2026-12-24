"""Gráficas pequeñas del capítulo 34: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap34.py y de los modelos de hdl/34a-uart, hdl/34b-spi y hdl/34c-crc.
Salida: png/34-g-<nombre>.png.   Uso: python figuras/34_graficas.py [nombre ...]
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

from calculos import cap34 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.72"


def grafica(f):
    GRAFICAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def panel(n=2, **kw):
    return plt.subplots(1, n, figsize=(4.6, 1.8), **kw)


def guardar(fig, nombre, comas=True):
    for a in fig.axes:
        if not a.axison:
            continue
        a.spines[["top", "right"]].set_visible(False)
        if comas and a.get_xscale() == "linear":
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if comas and a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"34-g-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- UART
@grafica
def tolerancia():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.6, 1]})
    eps, os_ = 0.045, 16
    for k in range(10):
        a.axvspan(k, k + 1, color="0.93" if k % 2 else "white", lw=0)
        a.text(k + 0.5, 1.12, "A" if k == 0 else ("P" if k == 9 else str(k - 1)), ha="center", fontsize=7)
    for d, m, lab in ((0, "o", "δ = 0"), (1 / os_, "s", "δ = 1/OS")):
        t = [d + (k + 0.5) * (1 + eps) for k in range(10)]
        a.plot(t, [0.55 if d == 0 else 0.3] * 10, m, ms=2.5, color="k" if d == 0 else G1, label=lab)
    a.set_xlim(0, 10.6)
    a.set_ylim(0, 1.3)
    a.set_yticks([])
    a.set_xlabel("tiempo (bits del emisor)")
    a.legend(loc="lower left", ncol=2, fontsize=7)
    a.set_title("muestras con ε = +4,5 %", fontsize=7)
    o = np.arange(2, 65)
    b.plot(o, 100 * (0.5 - 1 / o) / 9.5, "k")
    b.axhline(100 * 0.5 / 9.5, color=G1, ls="--", lw=0.7)
    for x in (4, 8, 16):
        b.plot(x, 100 * C.UART.tolerancia(x), "o", ms=3, color="k")
    b.text(2.2, 100 * 0.5 / 9.5 + 0.15, "OS → ∞: 1/19", fontsize=7, ha="left")
    b.set_ylim(0, 6)
    b.set_xscale("log", base=2)
    b.set_xticks([2, 4, 8, 16, 32, 64])
    b.set_xticklabels(["2", "4", "8", "16", "32", "64"])
    b.set_xlabel("sobremuestreo OS")
    b.set_ylabel("ε máx. (%)")
    guardar(fig, "tolerancia")


@grafica
def divisor():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    f = np.linspace(8e6, 110e6, 2000)
    e = [abs(C.error_divisor(x)[1]) * 100 for x in f]
    a.plot(f / 1e6, e, color="k", lw=0.7, label="divisor entero, OS = 16")
    ea = [abs(C.error_acumulador(x)[1]) * 100 for x in f]
    a.plot(f / 1e6, ea, color=G1, lw=0.9, label="acumulador de 16 bits")
    a.axhline(100 * C.UART.tolerancia(16) / 2, color=G2, ls="--", lw=0.7)
    a.text(105, 100 * C.UART.tolerancia(16) / 2 + 0.25, "mitad de la tolerancia", ha="right", fontsize=7)
    for k, x in (("Tang Nano 20K", 27e6), ("Colorlight i5", 25e6), ("iCEBreaker", 12e6)):
        a.plot(x / 1e6, abs(C.error_divisor(x)[1]) * 100, "o", ms=3, color="k")
        a.annotate(k, (x / 1e6, abs(C.error_divisor(x)[1]) * 100), xytext=(4, 2), textcoords="offset points",
                   fontsize=7)
    a.set_xlabel("reloj (MHz)")
    a.set_ylabel("|error| a 115 200 Bd (%)")
    a.set_ylim(0, 8)
    a.legend(loc="upper right")
    guardar(fig, "divisor")


# ---------------------------------------------------------------- SPI
@grafica
def spi():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.3, 1]})
    T = 10
    t = np.array([0, 2, 2, 7, 7, 12, 12, 17, 17, 22, 22, 24])
    a.plot(t, [0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1], "k")
    a.text(-0.5, 0.5, "SCK", ha="right", va="center")
    for x0 in (7, 17):   # MISO cambia tras el flanco de bajada
        a.fill([x0 + 2.8, x0 + 3.3, x0 + 10, x0 + 10, x0 + 3.3], [-1.0, -1.4, -1.4, -0.6, -0.6], fc="0.92", ec="k", lw=0.6)
        a.add_patch(plt.Rectangle((x0, -1.4), 2.8, 0.8, fc=G2, ec="none"))
    a.text(-0.5, -1.0, "MISO", ha="right", va="center")
    a.annotate("", xy=(9.8, -1.75), xytext=(12, -1.75), arrowprops=dict(arrowstyle="<->", lw=0.6))
    a.text(10.9, -2.15, "margen", ha="center", fontsize=7)
    a.annotate("", xy=(7, 1.35), xytext=(12, 1.35), arrowprops=dict(arrowstyle="<->", lw=0.6))
    a.text(9.5, 1.5, "T/2", ha="center", fontsize=7)
    a.text(8.4, -0.35, "retardos", ha="center", fontsize=7)
    a.axvline(12, color=G1, ls=":", lw=0.7)
    a.set_xlim(-3, 25)
    a.set_ylim(-2.4, 1.9)
    a.axis("off")
    L = np.linspace(0, 1.5, 200)
    for tv, ls, lab in ((6e-9, "-", "$t_v$ = 6 ns (W25Q128JV)"), (12e-9, "--", "$t_v$ = 12 ns")):
        b.plot(L, [C.fmax_spi(x, t_v=tv) / 1e6 for x in L], "k", ls=ls, label=lab)
    b.set_xlabel("cable (m)")
    b.set_ylabel("$f_{SCK}$ máx. (MHz)")
    b.set_ylim(0, 50)
    b.legend(loc="upper right", fontsize=7)
    guardar(fig, "spi")


# ---------------------------------------------------------------- I2C
@grafica
def subida():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    t = np.linspace(0, 3, 400)
    a.plot(t, 1 - np.exp(-t), "k")
    t1, t2 = -math.log(0.7), -math.log(0.3)
    for v in (0.3, 0.7):
        a.axhline(v, color=G2, lw=0.6, ls="--")
    a.fill_between(t, 0, 1 - np.exp(-t), where=(t >= t1) & (t <= t2), color="0.88")
    a.annotate("", xy=(t1, 0.12), xytext=(t2, 0.12), arrowprops=dict(arrowstyle="<->", lw=0.6))
    a.text((t1 + t2) / 2, 0.17, "$t_r$ = 0,8473 RC", ha="center", fontsize=7)
    a.text(3, 0.32, "0,3 $V_{DD}$", ha="right", fontsize=7)
    a.text(3, 0.72, "0,7 $V_{DD}$", ha="right", fontsize=7)
    a.set_xlabel("t / RC")
    a.set_ylabel("$V / V_{DD}$")
    a.set_ylim(0, 1.05)
    guardar(fig, "subida")


@grafica
def pullup():
    fig, (a, b) = panel(2)
    cb = np.linspace(20e-12, 400e-12, 200)
    for ax, m in ((a, "Sm"), (b, "Fm")):
        rmax = C.r_max(m, cb) / 1e3
        rmin = C.r_min(m) / 1e3
        ax.plot(cb * 1e12, rmax, "k", label="$R_{max}$")
        ax.axhline(rmin, color=G1, ls="--", lw=0.8, label="$R_{min}$ (3,3 V)")
        ax.fill_between(cb * 1e12, rmin, rmax, where=rmax > rmin, color="0.88")
        ax.set_xlabel("$C_b$ (pF)")
        ax.set_ylim(0, 20 if m == "Sm" else 8)
        ax.set_title("100 kHz (Sm)" if m == "Sm" else "400 kHz (Fm)", fontsize=7)
    a.set_ylabel("$R_p$ (kΩ)")
    a.legend(loc="upper right", fontsize=7)
    guardar(fig, "pullup")


# ---------------------------------------------------------------- CRC
@grafica
def division():
    """División larga en GF(2): 11010011101100 · x³ entre 1011 (x³ + x + 1)."""
    m, g, r = 0b11010011101100, 0b1011, 3
    v = m << r
    n = m.bit_length() + r
    lineas = [f"{v:0{n}b}"]
    for i in range(n - 1, r - 1, -1):
        if (v >> i) & 1:
            sub = g << (i - r)
            lineas.append(" " * (n - 1 - i) + f"{g:04b}")
            v ^= sub
            lineas.append(f"{v:0{n}b}")
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.axis("off")
    filas = lineas[:9]
    for k, l in enumerate(filas):
        a.text(0.02, 0.95 - k * 0.105, l, family="DejaVu Sans Mono", fontsize=7, va="top",
               color="k" if k % 2 == 0 else G1)
    a.text(0.02, 0.95 - 9 * 0.105, "…", family="DejaVu Sans Mono", fontsize=7, va="top")
    a.text(0.98, 0.5, f"M(x)·x³ = {m:b}000\nG(x) = 1011 (x³ + x + 1)\nresto R(x) = {v:03b}\n\n"
                      "cada fila gris es G desplazado;\nrestar en GF(2) es XOR, sin acarreo",
           ha="right", va="center", fontsize=7)
    guardar(fig, "division", comas=False)


def matriz_img(ax, filas, ncol, titulo):
    img = np.array([[(f >> j) & 1 for j in range(ncol)] for f in filas])
    ax.imshow(1 - img, cmap="gray", vmin=0, vmax=1, interpolation="nearest", aspect="auto")
    ax.set_title(titulo, fontsize=7)
    ax.set_xticks([])
    ax.set_yticks([])


@grafica
def lfsr():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1, 1.3]})
    p = dict(W=8, POLY=0x07, INIT=0, XOROUT=0, REFLEJADO=0)
    A, B = C.CRC.matrices(1, **p)
    matriz_img(a, C.CRC.filas(A, 8), 8, "A (8 × 8), CRC-8, G = 0x07")
    a.set_xlabel("bit j del estado")
    a.set_ylabel("bit i del estado nuevo")
    # evolución del estado al entrar «1» (0x31)
    s, est = 0, []
    for bit in [0, 0, 1, 1, 0, 0, 0, 1]:
        s = C.CRC.paso_bit(s, bit, **p)
        est.append(s)
    img = np.array([[(x >> (7 - j)) & 1 for j in range(8)] for x in est])
    b.imshow(1 - img, cmap="gray", vmin=0, vmax=1, interpolation="nearest", aspect="auto")
    b.set_yticks(range(8))
    b.set_yticklabels([str(k + 1) for k in range(8)])
    b.set_xticks(range(8))
    b.set_xticklabels([str(7 - j) for j in range(8)])
    b.set_xlabel("bit del estado (7 … 0)")
    b.set_ylabel("paso n")
    b.set_title(f"estado al entrar 0x31: final 0x{s:02X}", fontsize=7)
    guardar(fig, "lfsr", comas=False)


@grafica
def paralelo():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [32, 8]})
    fa, fb = C.matriz_crc32(8)
    matriz_img(a, fa, 32, "$A^8$ (32 × 32): estado")
    matriz_img(b, fb, 8, "$B_8$ (32 × 8): dato")
    a.set_ylabel("bit i del estado nuevo")
    guardar(fig, "paralelo", comas=False)


@grafica
def luts():
    fig, (a, b) = panel(2)
    for D, col in ((8, "k"), (32, G2)):
        w = C.pesos(D)
        a.hist(w, bins=range(0, 40), color=col, alpha=0.9 if D == 8 else 0.7, label=f"D = {D}")
    a.set_xlabel("entradas de la XOR de un bit, $w_i$")
    a.set_ylabel("bits de salida")
    a.legend()
    w = np.arange(1, 40)
    for k, ls in ((4, "-"), (6, "--")):
        b.step(w, [C.luts_xor(x, k) for x in w], "k", ls=ls, where="post", label=f"LUT{k}")
    b.set_xlabel("$w$")
    b.set_ylabel("LUT por bit")
    b.legend()
    guardar(fig, "luts")


@grafica
def deteccion():
    fig, (a, b) = panel(2)
    Ws = sorted(C.POLIS)
    med = [C.no_detectados(W, C.POLIS[W], ensayos=C.ENSAYOS[W]) for W in Ws]
    x = np.linspace(3, 17, 50)
    a.semilogy(x, 2.0 ** -x, color=G1, label="$2^{-r}$")
    a.semilogy(Ws, med, "o", ms=3, color="k", label="modelo")
    a.set_xlabel("grado r del polinomio")
    a.set_ylabel("errores no detectados")
    a.legend()
    rf = C.rafagas(8, 0x07)
    ks = sorted(rf)
    b.bar(ks, [max(rf[k], 1e-5) for k in ks], color="0.6", width=0.6)
    b.set_yscale("log")
    b.set_ylim(1e-3, 2e-2)
    b.axvline(8.5, color="k", ls=":", lw=0.7)
    b.text(8.3, 1.3e-2, "b ≤ r: 0", ha="right", fontsize=7)
    b.set_xlabel("longitud b de la ráfaga (CRC-8)")
    b.set_ylabel("fracción no detectada")
    guardar(fig, "deteccion")


if __name__ == "__main__":
    for n in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[n]()
