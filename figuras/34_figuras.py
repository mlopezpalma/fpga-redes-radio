"""Figuras grandes del capítulo 34: arquitecturas de la UART y del CRC, tolerancia medida en el banco, LUT del
CRC frente a D, subida de una línea I2C y los diagramas de tiempos de las trazas del banco
(evidencia/trazas/34a-uart-trama.json, 34b-spi-modos.json y 34c-crc-tramas.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/29-<nombre>.png.
Uso: python figuras/34_figuras.py [nombre ...]
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.patches import FancyBboxPatch  # noqa: E402

from calculos import cap34 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"


def figura(f):
    FIG[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre, comas=True):
    for a in fig.axes:
        if a.axison:
            a.spines[["top", "right"]].set_visible(False)
            if comas and a.get_xscale() == "linear":
                a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
            if comas and a.get_yscale() == "linear":
                a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.4)
    fig.savefig(PNG / f"34-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.12):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, y0 + dy, texto, ha="center", fontsize=7)


# ---------------------------------------------------------------- arquitecturas
@figura
def arquitectura_uart():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.set_xlim(0, 12.6)
    a.set_ylim(0, 5.4)
    a.axis("off")
    # generador de ticks
    caja(a, 0.3, 2.3, 1.0, 0.8, "+ INC", fs=7.5)
    registro(a, 1.5, 2.3, 0.8)
    flecha(a, 1.3, 2.7, 1.5, 2.7)
    a.plot([1.68, 1.9, 1.9, 0.8], [2.7, 2.7, 2.0, 2.0], "k", lw=0.7)
    flecha(a, 0.8, 2.0, 0.8, 2.3)
    a.text(0.3, 1.55, "acumulador de\nACC bits", fontsize=7)
    flecha(a, 1.9, 2.95, 3.1, 2.95)
    a.text(2.5, 3.25, "tick\n(acarreo)", ha="center", fontsize=7)
    a.plot([3.1, 3.1], [1.2, 4.3], "k", lw=0.7)
    flecha(a, 3.1, 4.3, 3.6, 4.3)
    flecha(a, 3.1, 1.2, 3.6, 1.2)
    # emisor
    caja(a, 3.6, 3.7, 2.4, 1.2, "contador de\nOS ticks por bit", fs=7)
    caja(a, 6.4, 3.7, 2.6, 1.2, "registro de 10 bits\n1 · dato · 0\n(sale el bit 0)", gris="0.92", fs=7)
    flecha(a, 6.0, 4.3, 6.4, 4.3)
    registro(a, 9.3, 4.0, 0.6)
    flecha(a, 9.0, 4.3, 9.3, 4.3)
    flecha(a, 9.48, 4.3, 10.3, 4.3)
    a.text(10.4, 4.3, "txd", va="center", fontsize=7.5)
    a.text(7.7, 5.15, "tx_dato, tx_val → tx_listo", ha="center", fontsize=7)
    flecha(a, 7.7, 5.05, 7.7, 4.9)
    # receptor
    a.text(10.4, 1.2, "rxd", va="center", fontsize=7.5)
    registro(a, 9.6, 0.9, 0.6)
    registro(a, 9.2, 0.9, 0.6)
    flecha(a, 10.3, 1.2, 9.78, 1.2)
    flecha(a, 9.6, 1.2, 9.38, 1.2)
    a.text(9.5, 0.45, "sincronizador", ha="center", fontsize=7)
    flecha(a, 9.2, 1.2, 8.9, 1.2)
    caja(a, 6.4, 0.6, 2.5, 1.2, "máquina de estados\nreposo, arranque,\ndatos, parada", gris="0.92", fs=7)
    caja(a, 3.6, 0.6, 2.4, 1.2, "cuenta OS/2 y\nluego OS ticks:\ncentro del bit", fs=7)
    flecha(a, 6.0, 1.2, 6.4, 1.2)
    flecha(a, 7.65, 1.8, 7.65, 2.6)
    a.text(7.65, 2.75, "rx_dato, rx_val, rx_err", ha="center", fontsize=7)
    a.text(11.9, 2.8, "gris oscuro:\nregistro", ha="center", fontsize=7)
    guardar(fig, "arquitectura-uart", comas=False)


@figura
def arquitectura_crc():
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.4, 3.0), gridspec_kw={"height_ratios": [0.8, 1.1]})
    for ax in (a, b):
        ax.axis("off")
    # serie: LFSR de 8 bits con G = x^8 + x^2 + x + 1 (0x07)
    a.set_xlim(-0.6, 11)
    a.set_ylim(0.3, 2.6)
    a.text(-0.6, 2.35, "en serie: un bit por ciclo (CRC-8, G = x⁸ + x² + x + 1)", fontsize=7.5)
    xs = [1.0 + 1.1 * i for i in range(8)]
    for i, x in enumerate(xs):
        registro(a, x, 0.9, 0.6)
        a.text(x + 0.09, 0.55, f"s{i}".translate(str.maketrans("0123456789", "₀₁₂₃₄₅₆₇₈₉")), ha="center",
               fontsize=7)
    for i in range(7):
        x0 = xs[i] + 0.18
        x1 = xs[i + 1]
        if i in (0, 1):   # XOR en la entrada de s1 y s2
            xm = (x0 + x1) / 2
            a.add_patch(plt.Circle((xm, 1.2), 0.17, fc="white", ec="k", lw=0.7))
            a.text(xm, 1.2, "+", ha="center", va="center", fontsize=8)
            flecha(a, x0, 1.2, xm - 0.17, 1.2)
            flecha(a, xm + 0.17, 1.2, x1, 1.2)
            a.plot([xm, xm], [1.37, 1.95], "k", lw=0.7)
        else:
            flecha(a, x0, 1.2, x1, 1.2)
    # realimentación: s7 ⊕ d → s0, s1, s2
    xf = xs[7] + 0.9
    a.add_patch(plt.Circle((xf, 1.2), 0.17, fc="white", ec="k", lw=0.7))
    a.text(xf, 1.2, "+", ha="center", va="center", fontsize=8)
    flecha(a, xs[7] + 0.18, 1.2, xf - 0.17, 1.2)
    a.text(xf + 0.35, 0.55, "d[n]", fontsize=7)
    flecha(a, xf + 0.35, 0.75, xf + 0.08, 1.05)
    a.plot([xf, xf, 0.5, 0.5], [1.37, 1.95, 1.95, 1.2], "k", lw=0.7)
    flecha(a, 0.5, 1.2, xs[0], 1.2)
    a.text(5, 2.05, "realimentación: los términos x², x¹ y x⁰ de G", ha="center", fontsize=7)
    # paralelo
    b.set_xlim(-0.6, 11)
    b.set_ylim(0, 3.2)
    b.text(-0.6, 2.95, r"en paralelo: D bits por ciclo, $s\prime = A^D s \oplus B_D d$", fontsize=7.5)
    b.text(-0.5, 1.95, "dato\nD bits", fontsize=7)
    flecha(b, 0.7, 2.05, 2.0, 2.05)
    caja(b, 2.0, 0.7, 3.6, 1.9, "red de XOR\n(una por bit de estado;\nsus entradas: una fila\n" + r"de $[A^D \,|\, B_D]$)", gris="0.92",
         fs=7)
    registro(b, 6.2, 0.7, 1.9)
    flecha(b, 5.6, 1.65, 6.2, 1.65)
    b.text(6.6, 2.75, "W bits", ha="center", fontsize=7)
    b.plot([6.38, 7.0, 7.0, 1.4, 1.4], [1.65, 1.65, 0.3, 0.3, 1.2], "k", lw=0.7)
    flecha(b, 1.4, 1.2, 2.0, 1.2)
    b.text(4.2, 0.05, "estado s (W bits), con INIT al empezar", ha="center", fontsize=7)
    caja(b, 7.6, 1.25, 1.8, 0.8, "⊕ XOROUT", fs=7)
    flecha(b, 7.0, 1.65, 7.6, 1.65)
    flecha(b, 9.4, 1.65, 10.0, 1.65)
    b.text(10.05, 1.65, "crc", va="center", fontsize=7.5)
    caja(b, 7.6, 2.25, 1.8, 0.6, "= RESIDUO", fs=7)
    b.plot([7.0, 7.0, 7.6], [1.65, 2.55, 2.55], "k", lw=0.7)
    flecha(b, 9.4, 2.55, 10.0, 2.55)
    b.text(10.05, 2.55, "residuo_ok", va="center", fontsize=7)
    fig.tight_layout(pad=0.3)
    fig.savefig(PNG / "34-arquitectura-crc.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- tolerancia medida
@figura
def tolerancia():
    fig, a = plt.subplots(figsize=(5.2, 2.5))
    _, _, por_eps, _ = C.tolerancia_medida()
    eps = sorted(por_eps)
    frac = [sum(por_eps[e]) / len(por_eps[e]) for e in eps]
    a.plot([100 * e for e in eps], frac, "o", ms=3, color="k", label="34a en el banco, OS = 16")
    fino = np.arange(-0.07, 0.0701, 0.001)
    for o, ls, g in ((4, ":", "k"), (8, "--", "k"), (16, "-", G1)):
        a.step(100 * fino, C.barrido_modelo(o, fino), color=g, ls=ls, lw=0.8, where="mid",
               label=f"modelo, OS = {o}")
        t = 100 * C.UART.tolerancia(o)
        a.plot([-t, t], [1.08, 1.08], "|", color="k", ms=6)
        a.text(t + 0.1, 1.08, str(o), fontsize=7, va="center")
    a.text(0, 1.14, "±ε máx. de la ecuación, por OS", ha="center", fontsize=7)
    a.set_xlabel("desajuste de reloj ε (%): + = el emisor va más rápido")
    a.set_ylabel("fracción de fases sin error")
    a.set_ylim(0, 1.22)
    a.set_xlim(-7.2, 7.2)
    a.legend(loc="center left", bbox_to_anchor=(1.0, 0.5), fontsize=7)
    guardar(fig, "tolerancia")


# ---------------------------------------------------------------- LUT del CRC frente a D
@figura
def luts_crc():
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    b = C.barrido()
    Ds = [1, 2, 4, 8, 16, 32, 64]
    for fam, k, m in (("ecp5", 4, "o"), ("xilinx", 6, "s")):
        med = [b[fam][str(d)]["lut"] for d in Ds]
        fijo = med[0] - C.estima_luts(1, k)
        est = [C.estima_luts(d, k) + fijo for d in Ds]
        a.plot(Ds, med, m, ms=3.5, color="k", label=f"yosys, {'ECP5 (LUT4)' if k == 4 else 'AMD (LUT6)'}")
        a.plot(Ds, est, color="k" if k == 4 else G1, ls="-" if k == 4 else "--", lw=0.8,
               label=f"estimación con k = {k} + parte fija")
    a.set_xscale("log", base=2)
    a.set_xticks(Ds)
    a.set_xticklabels([str(d) for d in Ds])
    a.set_xlabel("bits de dato por ciclo, D")
    a.set_ylabel("LUT")
    a.legend(fontsize=7)
    guardar(fig, "luts-crc", comas=False)


# ---------------------------------------------------------------- subida I2C
@figura
def subida_i2c():
    fig, a = plt.subplots(figsize=(5.2, 2.3))
    cb = 200e-12
    t = np.linspace(0, 3e-6, 600)
    for R, ls in ((1e3, ":"), (2.2e3, "--"), (4.7e3, "-"), (10e3, "-.")):
        v = 3.3 * (1 - np.exp(-t / (R * cb)))
        tr = math.log(7 / 3) * R * cb
        a.plot(t * 1e6, v, "k", ls=ls, label=f"{R / 1e3:g} kΩ: $t_r$ = {tr * 1e9:.0f} ns".replace(".", ","))
    for f in (0.3, 0.7):
        a.axhline(3.3 * f, color=G2, lw=0.6)
    a.axvline(0.3, color=G1, lw=0.6, ls="--")
    a.axvline(1.0, color=G1, lw=0.6, ls="--")
    a.text(0.32, 0.25, "300 ns (Fm)", fontsize=7)
    a.text(1.02, 0.25, "1 000 ns (Sm)", fontsize=7)
    a.set_xlabel("t (µs) desde que el transistor suelta la línea, $C_b$ = 200 pF")
    a.set_ylabel("SDA (V)")
    a.legend(loc="lower right", fontsize=7)
    guardar(fig, "subida-i2c")


# ---------------------------------------------------------------- diagramas de tiempos
@figura
def ondas_uart():
    ondas.dibujar("34a-uart-trama", PNG / "34-ondas-uart.png",
                  [("txd", "bit"), ("rx", "bit"), ("estado", "bus"), ("nbit", "bus"), ("rx_val", "bit"),
                   ("rx_dato", "bus")], desde=0, hasta=2300)


@figura
def ondas_arranque():
    ondas.dibujar("34a-uart-trama", PNG / "34-ondas-arranque.png",
                  [("tick", "bit"), ("txd", "bit"), ("rx", "bit"), ("estado", "bus"), ("crx", "bus")],
                  desde=0, hasta=260)


@figura
def ondas_spi():
    ondas.dibujar("34b-spi-modos", PNG / "34-ondas-spi.png",
                  [("clk", "reloj"), ("cs_n", "bit"), ("sck", "bit"), ("mosi", "bit"), ("miso", "bit"),
                   ("rx_val", "bit"), ("rx_dato", "bus")], desde=0, hasta=46)


if __name__ == "__main__":
    for n in (sys.argv[1:] or FIG):
        FIG[n]()
