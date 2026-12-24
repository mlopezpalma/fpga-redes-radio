"""Figuras grandes del capítulo 2: la celda lógica, medidas de síntesis (LUT, acarreo, BRAM, DSP), el PLL,
la arquitectura del MAC y los diagramas de tiempos de las trazas del banco.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/02-<nombre>.png.
Uso: python figuras/02_figuras.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.patches import FancyBboxPatch, Polygon  # noqa: E402

from calculos import cap02 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"
MARCAS = {"ice40": "o", "ecp5": "s", "gowin": "^", "xilinx": "D", "kria": "D"}
NOMBRES = {"ice40": "iCE40 (LUT4)", "ecp5": "ECP5 (LUT4)", "gowin": "Gowin (LUT4)", "xilinx": "AMD (LUT6)"}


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
    fig.savefig(PNG / f"02-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


def mux(a, x, y, h=0.5, w=0.3):
    a.add_patch(Polygon([(x, y), (x + w, y + h * 0.2), (x + w, y + h * 0.8), (x, y + h)],
                        closed=True, fc="white", ec="k", lw=0.6))


# ---------------------------------------------------------------- la celda lógica
@figura
def celda():
    fig, a = plt.subplots(figsize=(5.4, 2.9))
    a.set_xlim(0, 12)
    a.set_ylim(-0.4, 8.6)
    a.axis("off")
    # 16 celdas de memoria
    for i in range(16):
        y = 0.3 + i * 0.5
        a.add_patch(plt.Rectangle((0.6, y), 0.5, 0.36, fc="0.88", ec="k", lw=0.5))
        a.text(0.85, y + 0.18, str(C.TABLA_EJEMPLO[i]), ha="center", va="center", fontsize=7)
        a.text(0.5, y + 0.18, f"{i}", ha="right", va="center", fontsize=7)
    a.text(0.6, 8.4, "16 bits\nde SRAM", ha="center", fontsize=7)
    # árbol de multiplexores: 8, 4, 2, 1
    niveles = [8, 4, 2, 1]
    xs = [1.6, 2.6, 3.6, 4.6]
    ys_prev = [0.48 + i * 0.5 for i in range(16)]
    for nivel, (n, x) in enumerate(zip(niveles, xs)):
        ys = []
        for j in range(n):
            y0, y1 = ys_prev[2 * j], ys_prev[2 * j + 1]
            yc = (y0 + y1) / 2
            h = max(0.45, (y1 - y0) + 0.25)
            mux(a, x, yc - h / 2, h=h, w=0.32)
            xa = (xs[nivel - 1] + 0.32) if nivel else 1.1
            for yy in (y0, y1):
                a.plot([xa, x], [yy, yy], "k", lw=0.4)
            ys.append(yc)
        a.text(x + 0.16, -0.25, f"x{'₀₁₂₃'[nivel]}", ha="center", fontsize=7)
        ys_prev = ys
    a.text(3.6, 8.4, "árbol de 15 multiplexores 2:1\n(cada xᵢ elige en un nivel)", ha="center", fontsize=7)
    yl = ys_prev[0]
    a.plot([4.92, 6.0], [yl, yl], "k", lw=0.7)
    a.text(5.4, yl + 0.15, "f(x)", ha="center", fontsize=7)
    # acarreo y biestable
    caja(a, 5.75, yl + 0.6, 2.1, 1.1, "acarreo\ncᵢ₊₁ = gᵢ + pᵢcᵢ", gris="0.93", fs=7)
    a.plot([6.8, 6.8], [yl + 1.7, yl + 2.3], "k", lw=0.7)
    a.text(6.9, yl + 2.1, "cᵢ₊₁ a la celda\nde arriba", fontsize=7, va="center")
    flecha(a, 6.8, yl - 1.3, 6.8, yl + 0.6)
    a.text(6.9, yl - 1.05, "cᵢ de la celda de abajo", fontsize=7)
    mux(a, 8.0, yl - 0.35, h=0.9)
    a.plot([6.0, 6.0, 8.0], [yl, yl - 0.2, yl - 0.2], "k", lw=0.7)
    a.plot([7.85, 7.95, 7.95, 8.0], [yl + 1.1, yl + 1.1, yl + 0.35, yl + 0.35], "k", lw=0.7)
    a.text(8.05, yl + 0.75, "sᵢ", fontsize=7)
    caja(a, 8.65, yl - 0.55, 1.4, 1.3, "D      Q\n\nbiestable", gris="0.8", fs=7)
    flecha(a, 8.32, yl + 0.1, 8.65, yl + 0.1)
    a.plot([10.05, 10.4], [yl + 0.1, yl + 0.1], "k", lw=0.7)
    mux(a, 10.4, yl - 0.65, h=1.4)
    a.plot([5.6, 5.6, 10.4], [yl, yl - 1.8, yl - 1.8], "k", lw=0.7)
    a.plot([10.4, 10.4], [yl - 1.8, yl - 0.55], "k", lw=0.7)
    flecha(a, 10.72, yl + 0.05, 11.6, yl + 0.05)
    a.text(11.0, yl + 0.25, "salida", fontsize=7)
    a.text(8.8, 1.0, "los dos multiplexores de la derecha los fija\nel bitstream: salida combinacional,\n"
           "registrada o suma", fontsize=7)
    guardar(fig, "celda", comas=False)


# ---------------------------------------------------------------- medidas de síntesis
@figura
def luts_medidas():
    m = C.MEDIDAS["luts"]
    fig, a = plt.subplots(figsize=(5.2, 2.5))
    n = np.arange(2, 11)
    for fam, k, mk in (("ice40", 4, "o"), ("xilinx", 6, "D")):
        med = [np.mean(m[fam][str(i)]) for i in n]
        a.semilogy(n, med, mk, color="k", ms=4, mfc="white" if k == 6 else "k",
                   label=f"medido, {'iCE40 (k = 4)' if k == 4 else 'AMD (k = 6)'}")
        a.semilogy(n, [C.cota_shannon(i, k) for i in n], "-", color="k" if k == 4 else G1, lw=0.8,
                   label=f"cota de Shannon, k = {k}")
        a.semilogy(n, [C.cota_inferior(i, k) for i in n], ":", color="k" if k == 4 else G1, lw=0.9,
                   label=f"cota por conteo, k = {k}")
    mx = [np.mean(m["xilinx_muxf"][str(i)]) for i in n]
    a.semilogy(n, np.maximum(mx, 0.5), "x", color=G1, ms=4, label="MUXF7/F8 de AMD (aparte)")
    a.set_xlabel("n, entradas de la función")
    a.set_ylabel("LUT")
    a.set_ylim(0.5, 2e4)
    a.legend(ncol=2, fontsize=7, loc="upper left")
    guardar(fig, "luts-medidas")


@figura
def acarreo_fmax():
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    for fam in ("ice40", "ecp5"):
        ns, f = C.suma_medida(fam)
        t0, tc = C.ajuste_acarreo(fam)
        a.loglog(ns, f, MARCAS[fam], color="k", ms=4, mfc="white" if fam == "gowin" else "k",
                 label=f"{NOMBRES[fam]}: $t_0$ = {coma(round(t0, 2))} ns, $t_c$ = {coma(round(tc * 1000))} ps/bit")
        nn = np.geomspace(4, 128, 50)
        a.loglog(nn, 1000 / (t0 + nn * tc), "-", color=G1, lw=0.7)
    a.set_xlabel("N, bits del sumador")
    a.set_ylabel("frecuencia máxima (MHz)")
    a.set_xticks([4, 8, 16, 32, 64, 128])
    a.set_xticklabels(["4", "8", "16", "32", "64", "128"])
    a.legend(fontsize=7, loc="lower left")
    guardar(fig, "acarreo-fmax", comas=False)


@figura
def bram_medida():
    m = C.MEDIDAS["mem"]
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    ws = np.arange(1, 37)
    for fam, mk in (("ice40", "o"), ("ecp5", "s"), ("gowin", "^"), ("xilinx", "D")):
        b = [m[fam][str(w)]["bram"] for w in ws]
        a.plot(ws, b, mk, color="k", ms=3, mfc="white" if fam in ("gowin", "xilinx") else "k",
               label=NOMBRES[fam].split(" (")[0])
    a.step(ws, [C.bloques(1024, w, C.CONFIG_ICE40) for w in ws], where="mid", color=G1, lw=0.7,
           label="ec. de bloques, 4 kbit")
    a.step(ws, [C.bloques(1024, w, C.CONFIG_18K) for w in ws], where="mid", color="k", lw=0.6, ls=":",
           label="ec. de bloques, 18 kbit")
    a.set_xlabel("W, bits por palabra (1024 palabras)")
    a.set_ylabel("bloques de BRAM")
    a.legend(fontsize=7, ncol=2, loc="upper left")
    guardar(fig, "bram-medida")


@figura
def dsp_medida():
    m = C.MEDIDAS["mult"]
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3))
    for fam, mk in (("ice40", "o"), ("ecp5", "s"), ("gowin", "^"), ("xilinx", "D")):
        ws = sorted(int(w) for w in m[fam])
        a.plot(ws, [m[fam][str(w)]["dsp"] for w in ws], mk, color="k", ms=3,
               mfc="white" if fam in ("gowin", "xilinx") else "k", label=NOMBRES[fam].split(" (")[0])
    ww = np.arange(8, 49)
    a.step(ww, [C.n_dsp(w, 18, 18) for w in ww], where="mid", color=G1, lw=0.7, label="ec., 18 × 18")
    a.step(ww, [C.n_dsp(w, 27, 18) for w in ww], where="mid", color="k", lw=0.6, ls=":", label="ec., 27 × 18")
    a.set_xlabel("W (multiplicador W × W)")
    a.set_ylabel("bloques DSP")
    a.legend(fontsize=7, loc="upper left")
    ws = sorted(int(w) for w in m["ecp5_sin_dsp"])
    lut = [m["ecp5_sin_dsp"][str(w)]["lut"] for w in ws]
    c = C.ajuste_cuadratico()
    b.plot(ws, lut, "s", color="k", ms=3, label="ECP5 sin DSP, medido")
    wc = np.linspace(4, 34, 60)
    b.plot(wc, c * wc ** 2, "-", color=G1, lw=0.8, label=f"{coma(round(c, 2))}·W²")
    b.set_xlabel("W")
    b.set_ylabel("LUT4")
    b.legend(fontsize=7, loc="upper left")
    guardar(fig, "dsp-medida")


@figura
def pll():
    fig, a = plt.subplots(figsize=(5.2, 2.3))
    objetivos = np.arange(10, 301)
    for nombre, mk, color in (("ecp5", "-", "k"), ("gowin", "-", G1)):
        err = [C.mejor_pll(nombre, f)[0] for f in objetivos]
        a.semilogy(objetivos, np.maximum(np.abs(err), 1e-7), mk, color=color, lw=0.6,
                   label=C.PLL[nombre]["nombre"])
    a.set_xlabel("frecuencia pedida (MHz)")
    a.set_ylabel("|error relativo|")
    a.set_ylim(1e-7, 1e-1)
    a.text(12, 2e-7, "suelo de la gráfica: error nulo (frecuencia exacta)", fontsize=7)
    a.legend(fontsize=7, loc="upper right")
    guardar(fig, "pll", comas=False)


# ---------------------------------------------------------------- el MAC de 02a
@figura
def arquitectura_mac():
    fig, a = plt.subplots(figsize=(5.4, 2.2))
    a.set_xlim(0, 12.2)
    a.set_ylim(0.2, 4.6)
    a.axis("off")
    a.text(0.0, 3.3, "a", va="center")
    a.text(0.0, 2.3, "b", va="center")
    flecha(a, 0.3, 3.3, 1.0, 3.3)
    flecha(a, 0.3, 2.3, 1.0, 2.3)
    registro(a, 1.0, 1.9, 1.8)
    caja(a, 1.6, 2.0, 1.8, 1.6, "×\nWA·WB bits", gris="0.93", fs=8)
    flecha(a, 1.18, 2.8, 1.6, 2.8)
    registro(a, 3.6, 1.9, 1.8)
    flecha(a, 3.4, 2.8, 3.6, 2.8)
    flecha(a, 3.78, 2.8, 4.6, 2.8)
    caja(a, 4.6, 2.2, 0.9, 1.2, "0\no\nacc", fs=7)
    caja(a, 5.9, 2.2, 1.3, 1.2, "+\nWACC bits", gris="0.93", fs=7.5)
    flecha(a, 5.5, 2.8, 5.9, 2.8)
    registro(a, 7.5, 1.9, 1.8)
    flecha(a, 7.2, 2.8, 7.5, 2.8)
    flecha(a, 7.68, 2.8, 8.9, 2.8)
    a.text(9.0, 2.8, "acc", va="center")
    a.plot([8.2, 8.2, 5.05, 5.05], [2.8, 1.4, 1.4, 2.2], "k", lw=0.7)
    a.text(6.4, 1.05, "realimentación: el acumulador suma sobre sí mismo", ha="center", fontsize=7)
    a.text(4.6, 3.7, "clr elige 0", fontsize=7)
    for x, tx in ((1.1, "etapa 1\nAREG, BREG"), (3.7, "etapa 2\nMREG"), (7.6, "etapa 3\nPREG")):
        a.text(x, 4.05, tx, ha="center", fontsize=7)
    a.text(10.0, 3.9, "en → en1 → en2 → val:\nla validez viaja\ncon el dato", fontsize=7, va="center")
    a.text(6.1, 0.45, "rectángulo gris = registro; los tres son los del bloque DSP48E2 de AMD", ha="center",
           fontsize=7)
    guardar(fig, "arquitectura-mac", comas=False)


@figura
def ondas_mac():
    ondas.dibujar("02a-mac-arranque", PNG / "02-ondas-mac.png",
                  [("clk", "reloj"), ("rst", "bit"), ("en", "bit"), ("clr", "bit"), ("a", "bus"), ("b", "bus"),
                   ("val", "bit"), ("acc", "bus")], desde=0, hasta=22, ancho_in=5.2, formato="d")


@figura
def ondas_ram():
    ondas.dibujar("02b-ram-arranque", PNG / "02-ondas-ram.png",
                  [("clk", "reloj"), ("we", "bit"), ("waddr", "bus"), ("wdata", "bus"), ("re", "bit"),
                   ("raddr", "bus"), ("rval", "bit"), ("rdata", "bus")], desde=0, hasta=22, ancho_in=5.2)


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in sys.argv[1:] or list(FIG):
        FIG[nombre]()
        print("png/02-" + nombre.replace("_", "-") + ".png")
