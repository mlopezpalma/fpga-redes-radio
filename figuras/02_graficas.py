"""Gráficas pequeñas del capítulo 2: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap02.py (medidas de yosys y nextpnr, modelos y NumPy).
Salida: png/02-g-<nombre>.png.   Uso: python figuras/02_graficas.py [nombre ...]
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

from calculos import cap02 as C  # noqa: E402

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
        a.spines[["top", "right"]].set_visible(False)
        if a.get_xscale() == "linear":
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"02-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def funciones():
    k = np.arange(1, 7)
    fig, (a, b) = panel(2)
    a.bar(k, [2 ** i for i in k], color=G2, ec="k", lw=0.5)
    a.set_yscale("log", base=2)
    a.set_xlabel("k, entradas de la LUT")
    a.set_ylabel("log₂ (número de funciones)")
    a.set_yticks([2, 4, 8, 16, 32, 64])
    a.set_yticklabels(["2", "4", "8", "16", "32", "64"])
    for i in k:
        a.text(i, 2 ** i * 1.15, f"2^{2 ** i}".translate(str.maketrans("^0123456789", " ⁰¹²³⁴⁵⁶⁷⁸⁹")).replace(" ", ""),
               ha="center", fontsize=7)
    a.set_ylim(1, 128)
    b.semilogy(k, 2.0 ** k, "o-", color="k", ms=3, label="bits de SRAM, 2ᵏ")
    b.semilogy(k, 2.0 ** k - 1, "s--", color=G1, ms=3, mfc="white", label="multiplexores 2:1, 2ᵏ − 1")
    b.set_xlabel("k")
    b.set_ylabel("coste de la LUT")
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "funciones")


@grafica
def shannon():
    rng = np.random.default_rng(5)
    t = rng.integers(0, 2, 32)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    x = np.arange(32)
    a.bar(x[:16], t[:16], width=0.8, color="k", label="f₀ = f(x₀…x₃, x₄ = 0): una LUT4")
    a.bar(x[16:], t[16:], width=0.8, color=G2, ec="k", lw=0.4, label="f₁ = f(x₀…x₃, x₄ = 1): otra LUT4")
    a.axvline(15.5, color="k", ls=":", lw=0.8)
    a.set_xlabel("entrada x = x₄x₃x₂x₁x₀ (decimal)")
    a.set_ylabel("f(x)")
    a.set_yticks([0, 1])
    a.set_ylim(0, 1.9)
    a.legend(loc="upper center", ncol=1, fontsize=7)
    guardar(fig, "shannon")


@grafica
def cota_shannon():
    li = C.luts_medidas("ice40")
    n = np.arange(4, 11)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogy(n, [C.cota_shannon(i, 4) for i in n], "-", color="k", label="construcción de Shannon, k = 4")
    a.semilogy(n, [li[i] for i in n], "o", color="k", ms=3.5, label="yosys en iCE40, media de 6 funciones")
    a.semilogy(n, [2.0 ** (i - 4) for i in n], ":", color=G1, label="2ⁿ⁻ᵏ cofactores (sin el árbol)")
    a.set_xlabel("n, entradas de la función")
    a.set_ylabel("LUT4")
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "cota-shannon")


@grafica
def conteo():
    n = np.arange(4, 17)
    fig, (a, b) = panel(2)
    for ax, k in ((a, 4), (b, 6)):
        sup = [C.cota_shannon(i, k) for i in n]
        inf = [C.cota_inferior(i, k) for i in n]
        ax.fill_between(n, inf, sup, color="0.88")
        ax.semilogy(n, sup, "-", color="k", label="Shannon (arriba)")
        ax.semilogy(n, inf, "--", color=G1, label="conteo (abajo)")
        ax.set_xlabel("n")
        ax.set_title(f"k = {k}", fontsize=7)
    a.set_ylabel("LUT para la peor función")
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "conteo")


@grafica
def gp():
    A, B, g, p, c, s = C.gp(0b01101011, 0b00110101)
    filas = [("a", A), ("b", B), ("g", g), ("p", p), ("c", c[:8]), ("s", s)]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for j, (nombre, bits) in enumerate(filas):
        y = len(filas) - 1 - j
        for i, v in enumerate(bits):
            x = 7 - i
            a.add_patch(plt.Rectangle((x - 0.4, y - 0.38), 0.8, 0.76, fc="k" if v else "white", ec="k", lw=0.5))
            a.text(x, y, str(v), ha="center", va="center", fontsize=7, color="white" if v else "k")
        a.text(-0.9, y, nombre, ha="right", va="center", fontsize=7)
    # la cadena: del g del bit 0 a través de los p de los bits 1-3
    a.annotate("", (7 - 4.0, 1.55), (7 - 0.0, 1.55), arrowprops={"arrowstyle": "->", "lw": 0.9})
    a.text(8.0, 1.55, "acarreo que nace en g₀\ny cruza p₁ … p₄", fontsize=7, va="center")
    a.set_xlim(-1.6, 11.5)
    a.set_ylim(-0.6, 5.6)
    a.set_xticks(range(8))
    a.set_xticklabels([str(7 - i) for i in range(8)])
    a.set_xlabel("bit i (el 0 a la derecha)")
    a.set_yticks([])
    a.spines["left"].set_visible(False)
    guardar(fig, "gp")


@grafica
def retardo():
    fig, (a, b) = panel(2)
    for fam, mk in (("ice40", "o"), ("ecp5", "s")):
        ns, f = C.suma_medida(fam)
        t0, tc = C.ajuste_acarreo(fam)
        a.plot(ns, 1000 / f, mk, color="k", ms=3, mfc="k" if fam == "ice40" else "white", label=fam.upper()
               .replace("ICE40", "iCE40"))
        nn = np.linspace(0, 130, 10)
        a.plot(nn, t0 + nn * tc, "-", color=G1, lw=0.7)
    a.set_xlabel("N, bits")
    a.set_ylabel("periodo mínimo (ns)")
    a.legend(loc="upper left", fontsize=7)
    ns, f = C.suma_medida("ice40")
    t0, tc = C.ajuste_acarreo("ice40")
    b.plot(ns, f, "o", color="k", ms=3)
    nn = np.linspace(4, 130, 100)
    b.plot(nn, 1000 / (t0 + nn * tc), "-", color=G1, lw=0.7, label="1/($t_0$ + N·$t_c$)")
    b.set_xlabel("N, bits (iCE40)")
    b.set_ylabel("Fmax (MHz)")
    b.legend(loc="upper right", fontsize=7)
    guardar(fig, "retardo")


@grafica
def cadena():
    cad = C.cadenas()
    ns = np.array(sorted(cad))
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.3, 1]})
    a.semilogx(ns, [cad[n].mean() for n in ns], "o", color="k", ms=3, label="media simulada")
    a.semilogx(ns, np.log2(ns) - 2, "-", color=G1, label="log₂ N − 2")
    a.set_ylim(0, 11)
    a.set_xscale("log", base=2)
    a.set_xlabel("N, bits")
    a.set_ylabel("cadena más larga")
    a.legend(loc="lower right", fontsize=7)
    v = cad[64]
    b.hist(v, bins=np.arange(0, v.max() + 2) - 0.5, color=G2, ec="k", lw=0.4)
    b.axvline(v.mean(), color="k", lw=0.8)
    b.set_xlabel("cadena más larga, N = 64")
    b.set_ylabel("sumas")
    guardar(fig, "cadena")


@grafica
def distribuida():
    d = np.array([16, 32, 64, 128, 256, 512, 1024])
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.loglog(d, [C.lut_distribuida(x, 16) for x in d], "-", color="k", label="16·⌈D/64⌉ (solo memoria)")
    if "dist" in C.MEDIDAS:
        m = C.MEDIDAS["dist"]
        a.loglog(d, [m[str(x)]["lut_ram"] + m[str(x)]["lut_logica"] for x in d], "D", color="k", ms=3,
                 mfc="white", label="yosys en AMD sin BRAM (memoria + lectura)")
    a.axhline(1, color=G1, ls="--", lw=0.7)
    a.text(18, 1.3, "una BRAM de 18 kbit basta hasta D = 1024", fontsize=7, color="k")
    a.set_xscale("log", base=2)
    a.set_xlabel("D, palabras de 16 bits")
    a.set_ylabel("LUT6")
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "distribuida")


@grafica
def bloques():
    ws = np.arange(1, 37)
    fig, (a, b) = panel(2)
    a.step(ws, [C.bloques(1024, w, C.CONFIG_ICE40) for w in ws], where="mid", color="k", label="4 kbit (iCE40)")
    a.step(ws, [C.bloques(1024, w, C.CONFIG_18K) for w in ws], where="mid", color=G1, label="18 kbit")
    a.set_xlabel("W (D = 1024)")
    a.set_ylabel("bloques")
    a.legend(loc="upper left", fontsize=7)
    b.plot(ws, [100 * C.eficiencia(1024, w, C.CONFIG_ICE40, 4096) for w in ws], "-", color="k")
    b.plot(ws, [100 * C.eficiencia(1024, w, C.CONFIG_18K, 18432) for w in ws], "-", color=G1)
    b.set_xlabel("W (D = 1024)")
    b.set_ylabel("bits usados (%)")
    b.set_ylim(0, 105)
    guardar(fig, "bloques")


@grafica
def dsp():
    m = C.MEDIDAS["mult"]
    fig, (a, b) = panel(2)
    for ax, fam, (x, y), tit in ((a, "ecp5", (18, 18), "ECP5, 18 × 18"), (b, "xilinx", (27, 18), "AMD, 27 × 18")):
        ws = sorted(int(w) for w in m[fam])
        ww = np.arange(8, 49)
        ax.step(ww, [C.n_dsp(w, x, y) for w in ww], where="mid", color=G1, label="ecuación")
        ax.plot(ws, [m[fam][str(w)]["dsp"] for w in ws], "o", color="k", ms=3, label="yosys")
        ax.set_xlabel("W")
        ax.set_title(tit, fontsize=7)
    a.set_ylabel("bloques DSP")
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "dsp")


@grafica
def blando():
    m = C.MEDIDAS["mult"]["ecp5_sin_dsp"]
    ws = np.array(sorted(int(w) for w in m))
    lut = np.array([m[str(w)]["lut"] for w in ws])
    c = C.ajuste_cuadratico()
    fig, (a, b) = panel(2)
    a.plot(ws, lut, "s", color="k", ms=3, label="yosys, ECP5 sin DSP")
    wc = np.linspace(4, 34, 60)
    a.plot(wc, c * wc ** 2, "-", color=G1, label=f"{coma(round(c, 2))}·W²")
    a.set_xlabel("W")
    a.set_ylabel("LUT4")
    a.legend(loc="upper left", fontsize=7)
    b.plot(ws, lut / ws ** 2, "s", color="k", ms=3)
    b.axhline(c, color=G1)
    b.set_ylim(0, max(lut / ws ** 2) * 1.3)
    b.set_xlabel("W")
    b.set_ylabel("LUT4 / W²")
    guardar(fig, "blando")


@grafica
def guarda():
    wacc = np.arange(32, 57)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for (x, y), est in (((16, 16), ("o-", "k")), ((18, 18), ("s--", G1)), ((27, 18), ("^:", "k"))):
        v = [max(C.m_max(w, x, y), 0.5) for w in wacc]
        a.semilogy(wacc, v, est[0], color=est[1], ms=2.5, mfc="white", label=f"{x} × {y}")
    a.axvline(40, color=G2, lw=0.7)
    a.axvline(48, color=G2, lw=0.7)
    a.text(40.3, 2, "02a: 40 bits", fontsize=7)
    a.text(48.3, 2, "DSP48E2: 48", fontsize=7)
    a.set_xlabel("bits del acumulador")
    a.set_ylabel("productos de peor caso")
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "guarda")


@grafica
def pll():
    fig, (a, b) = panel(2)
    p = C.PLL["ecp5"]
    for d in (1, 2, 5):
        m = np.arange(1, 81)
        f = p["fin"] * m / d
        a.plot(m, f, ".", color="k" if d == 1 else (G1 if d == 2 else G2), ms=2, label=f"D = {d}")
    a.set_ylim(0, 420)
    a.set_xlabel("M")
    a.set_ylabel("f_out = 25·M/D (MHz)")
    a.legend(loc="upper left", fontsize=7)
    obj = np.linspace(140, 160, 401)
    err = [abs(C.mejor_pll("ecp5", f)[0]) for f in obj]
    b.semilogy(obj, np.maximum(err, 1e-6), "-", color="k", lw=0.6)
    b.set_xlabel("frecuencia pedida (MHz)")
    b.set_ylabel("|error relativo|")
    b.set_ylim(1e-6, 2e-2)
    guardar(fig, "pll")


@grafica
def reflexion():
    fig, (a, b) = panel(2)
    z = np.geomspace(1, 1e4, 200)
    a.semilogx(z, C.reflexion(z, 100.0), "-", color="k")
    a.axhline(0, color=G2, lw=0.6)
    a.axvline(100, color=G2, lw=0.6)
    a.set_xlabel("Z_L (Ω), línea de 100 Ω")
    a.set_ylabel("Γ")
    for zl, est, nom in ((100.0, "-", "100 Ω: adaptada"), (1e9, "--", "abierta"), (150.0, ":", "150 Ω")):
        v = C.escalon_linea(10.0, 100.0, zl, 6)
        t = [0] + [1 + 2 * i for i in range(6)] + [13]
        y = [0] + v + [v[-1]]
        b.step(t, y, where="post", ls=est, color="k" if zl != 150 else G1, label=nom)
    b.set_xlabel("tiempo (retardos de la línea)")
    b.set_ylabel("tensión en el receptor (V)")
    b.legend(loc="lower right", fontsize=7)
    guardar(fig, "reflexion")


@grafica
def serdes():
    f = np.linspace(25, 250, 50)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for w, est in ((1, ":"), (2, "-."), (4, "--"), (10, "-")):
        a.plot(f, w * f / 1000, est, color="k" if w != 2 else G1, label=f"W = {w}")
    a.plot([25, 165], [0.25, 1.65], "o", color="k", ms=3.5)
    a.text(170, 1.6, "DVI de un enlace:\n25 a 165 MHz × 10", fontsize=7, va="center")
    a.set_xlabel("reloj paralelo f_par (MHz)")
    a.set_ylabel("velocidad de línea (Gb/s)")
    a.legend(loc="upper left", fontsize=7, ncol=2)
    guardar(fig, "serdes")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or list(GRAFICAS):
        GRAFICAS[nombre]()
        print("png/02-g-" + nombre + ".png")
