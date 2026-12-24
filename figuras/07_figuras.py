"""Figuras grandes del capítulo 7: arquitecturas de 07a, regiones del simulador, diagramas de tiempos de las trazas
del banco (07a y 07b), frecuencia y recursos del barrido de 07a y respuesta en frecuencia de la suma de ventana.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/07-<nombre>.png.
Uso: python figuras/07_figuras.py [nombre ...]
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
from matplotlib.patches import FancyBboxPatch  # noqa: E402

from calculos import cap07 as C  # noqa: E402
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
    fig.savefig(PNG / f"07-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h, w=0.16):
    a.add_patch(plt.Rectangle((x, y), w, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.6})


def sumador(a, x, y, r=0.2):
    a.add_patch(plt.Circle((x, y), r, fc="white", ec="k", lw=0.7))
    a.text(x, y, "+", ha="center", va="center", fontsize=8)


# ---------------------------------------------------------------- arquitectura de 07a
@figura
def arquitectura():
    fig, axs = plt.subplots(1, 3, figsize=(5.4, 2.7))
    ys = [3.2, 2.4, 1.6, 0.8]          # v[0..3] (N = 4 para que se lea)
    for a, tit, arq in zip(axs, ("ARQ = 0: cadena", "ARQ = 1: árbol", "ARQ = 2: árbol segmentado"), (0, 1, 2)):
        a.set_xlim(0, 4.2)
        a.set_ylim(-0.3, 4.1)
        a.axis("off")
        a.set_title(tit, fontsize=7)
        for k, y in enumerate(ys):
            registro(a, 0.2, y - 0.2, 0.4)
            a.text(0.08, y, f"v{k}", ha="right", va="center", fontsize=7)
        if arq == 0:
            pts = [(1.2, 2.8), (2.0, 2.0), (2.8, 1.2)]
            flecha(a, 0.36, ys[0], 1.0, 2.85)
            flecha(a, 0.36, ys[1], 1.0, 2.75)
            sumador(a, *pts[0])
            flecha(a, 1.4, 2.8, 1.83, 2.1)
            flecha(a, 0.36, ys[2], 1.8, 1.95)
            sumador(a, *pts[1])
            flecha(a, 2.2, 2.0, 2.63, 1.3)
            flecha(a, 0.36, ys[3], 2.6, 1.15)
            sumador(a, *pts[2])
            xo, yo = 3.0, 1.2
            a.text(2.1, 0.1, "N − 1 sumadores\nen el camino", ha="center", fontsize=7)
        else:
            sumador(a, 1.3, 2.8)
            sumador(a, 1.3, 1.2)
            for k in (0, 1):
                flecha(a, 0.36, ys[k], 1.1, 2.8 + (0.06 if k == 0 else -0.06))
            for k in (2, 3):
                flecha(a, 0.36, ys[k], 1.1, 1.2 + (0.06 if k == 2 else -0.06))
            x1 = 1.5
            if arq == 2:
                registro(a, 1.7, 2.6, 0.4)
                registro(a, 1.7, 1.0, 0.4)
                x1 = 1.86
                flecha(a, 1.5, 2.8, 1.7, 2.8)
                flecha(a, 1.5, 1.2, 1.7, 1.2)
            sumador(a, 2.6, 2.0)
            flecha(a, x1, 2.8, 2.42, 2.08)
            flecha(a, x1, 1.2, 2.42, 1.92)
            xo, yo = 2.8, 2.0
            if arq == 2:
                registro(a, 3.0, 1.8, 0.4)
                xo = 3.16
                flecha(a, 2.8, 2.0, 3.0, 2.0)
            a.text(2.1, 0.1, "⌈log₂N⌉ niveles" + ("\nun registro por nivel" if arq == 2 else "\nsin registros"),
                   ha="center", fontsize=7)
        registro(a, 3.55, yo - 0.2, 0.4)
        flecha(a, xo, yo, 3.55, yo)
        a.text(3.63, yo + 0.32, "y", ha="center", fontsize=7)
    fig.text(0.5, 0.01, "gris = registro; v0…v3 = registro de desplazamiento de las muestras (N = 4)",
             ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- regiones del simulador
@figura
def regiones():
    fig, a = plt.subplots(figsize=(5.4, 2.3))
    a.set_xlim(0, 11)
    a.set_ylim(0, 4.6)
    a.axis("off")
    caja(a, 0.2, 2.6, 2.4, 1.4, "flanco de clk\ndespierta todos\nlos always", gris="0.92")
    caja(a, 3.3, 2.6, 3.2, 1.4, "región activa\n= : calcula y escribe ya\n<= : calcula el lado derecho\ny lo apunta")
    caja(a, 7.2, 2.6, 3.5, 1.4, "región NBA\nescribe todo lo apuntado\ncon <= a la vez")
    flecha(a, 2.6, 3.3, 3.3, 3.3)
    flecha(a, 6.5, 3.3, 7.2, 3.3)
    a.annotate("", (4.9, 2.6), (8.9, 2.6),
               arrowprops={"arrowstyle": "->", "lw": 0.6, "connectionstyle": "arc3,rad=-0.35"})
    a.text(6.9, 1.75, "si algo cambia, vuelve a la región activa (otro delta)", ha="center", fontsize=7)
    a.text(5.5, 0.95, "q1 = x; q2 = q1;   → q2 lee el q1 ya escrito: los dos valen x",
           ha="center", fontsize=7, family="DejaVu Sans Mono")
    a.text(5.5, 0.4, "q1 <= x; q2 <= q1; → los dos leen antes de escribir: q2 recibe el q1 viejo",
           ha="center", fontsize=7, family="DejaVu Sans Mono")
    guardar(fig, "regiones", comas=False)


# ---------------------------------------------------------------- diagramas de tiempos
@figura
def ondas_suma():
    ondas.dibujar("07a-suma-ventana-arranque", PNG / "07-ondas-suma.png",
                  [("clk", "reloj"), ("rst", "bit"), ("ent_val", "bit"), ("x", "bus"), ("sal_val", "bit"),
                   ("y", "bus")], desde=0, hasta=34, ancho_in=5.4, formato="d")


@figura
def ondas_carrera():
    """Las cuatro trazas de 07b en un diagrama: la misma x y las cuatro salidas."""
    filas = [("x", "07b-desplaza", "x"), ("y: <=", "07b-desplaza", "y"), ("y: = en un bloque", "07b-desplaza-bloq", "y"),
             ("y: carrera (Icarus)", "07b-carrera", "y"), ("y: red sintetizada", "07b-carrera-red", "y")]
    n0, n1 = 0, 13
    fig, a = plt.subplots(figsize=(5.4, 0.35 + 0.36 * (len(filas) + 1)))
    base = len(filas) * 1.0
    xs, ys = [], []
    for k in range(n0, n1 + 1):
        xs += [k, k, k + 0.5, k + 0.5]
        ys += [0, 0.8, 0.8, 0]
    a.plot(xs, [base + v for v in ys], "k", lw=0.6)
    a.text(n0 - 0.6, base + 0.4, "clk", ha="right", va="center")
    for i, (eti, nom, sen) in enumerate(filas):
        b = (len(filas) - 1 - i) * 1.0
        v = C.traza(nom)["datos"][sen][n0:n1]
        for k, val in enumerate(v):
            # la muestra k se toma tras el flanco k + 1: y cambia en ese flanco; x se puso un ciclo antes
            x0 = n0 + k + (0.05 if sen == "x" and i == 0 else 1.05)
            x1 = x0 + 1
            a.fill([x0 + .1, x0 + .25, x1 - .1, x1 + .05, x1 - .1, x0 + .25],
                   [b + .4, b + .8, b + .8, b + .4, b, b], facecolor="0.92", edgecolor="k", lw=0.5)
            a.text((x0 + x1) / 2, b + .4, f"{val}", ha="center", va="center", fontsize=7)
        a.text(n0 - 0.6, b + 0.4, eti, ha="right", va="center")
    a.set_xlim(n0 - 0.5, n1 + 1.3)
    a.set_ylim(-0.3, base + 1.0)
    a.set_yticks([])
    for s in ("left", "right", "top"):
        a.spines[s].set_visible(False)
    a.set_xlabel("ciclo de reloj")
    guardar(fig, "ondas-carrera", comas=False)


# ---------------------------------------------------------------- barrido de 07a
@figura
def fmax():
    bar = C.barrido()
    fig, axs = plt.subplots(1, 2, figsize=(5.4, 2.3), sharey=False)
    for fam, a, tit in (("ecp5", axs[0], "ECP5 25K, nextpnr (rutado)"), ("kria", axs[1], "K26, Vivado 2024.2 (rutado)")):
        for arq, mk, eti in ((0, "^", "cadena (ARQ 0)"), (1, "s", "árbol (ARQ 1)"), (2, "o", "segmentado (ARQ 2)")):
            Ns = [n for n in (4, 8, 16, 32) if bar.get(f"N{n}-ARQ{arq}", {}).get(fam, {}).get("fmax_mhz")]
            a.plot(Ns, [bar[f"N{n}-ARQ{arq}"][fam]["fmax_mhz"] for n in Ns], "k-" + mk, ms=4, mfc="white",
                   lw=0.7, label=eti)
        a.set_xscale("log", base=2)
        a.set_xticks([4, 8, 16, 32], ["4", "8", "16", "32"])
        a.set_xlabel("N (W = 12)")
        a.set_title(tit, fontsize=7)
        a.set_ylim(bottom=0)
    axs[0].set_ylabel("frecuencia máxima (MHz)")
    axs[1].legend(loc="lower left")
    guardar(fig, "fmax")


@figura
def recursos():
    bar = C.barrido()
    fig, axs = plt.subplots(1, 2, figsize=(5.4, 2.3))
    Ns = [4, 8, 16, 32]
    for arq, mk, eti in ((0, "^", "cadena"), (1, "s", "árbol"), (2, "o", "segmentado")):
        n_ok = [n for n in Ns if f"N{n}-ARQ{arq}" in bar]
        e = [bar[f"N{n}-ARQ{arq}"]["ecp5"]["recursos"] for n in n_ok]
        axs[0].plot(n_ok, [r["lut"] + 2 * r["acarreo"] for r in e], "k-" + mk, ms=4, mfc="white", lw=0.7,
                    label=eti)
        k = [bar[f"N{n}-ARQ{arq}"].get("kria", {}).get("recursos") for n in n_ok]
        nk = [n for n, r in zip(n_ok, k) if r]
        axs[1].plot(nk, [r["lut"] for r in k if r], "k-" + mk, ms=4, mfc="white", lw=0.7, label=eti)
    nn = np.array([4, 8, 16, 32])
    axs[0].plot(nn, [C.bits_sumador(12, int(n), 1) for n in nn], color=G1, ls="--", lw=0.8,
                label="bits de sumador del árbol")
    axs[0].set_ylabel("LUT4 + 2 × CCU2C (ECP5)")
    axs[1].set_ylabel("LUT6 (K26, Vivado)")
    for a in axs:
        a.set_xscale("log", base=2)
        a.set_xticks(Ns, [str(n) for n in Ns])
        a.set_xlabel("N (W = 12)")
    axs[0].legend(loc="upper left")
    guardar(fig, "recursos")


@figura
def respuesta():
    fig, a = plt.subplots(figsize=(5.0, 2.3))
    f = np.linspace(1e-6, 0.5, 4001)
    for N, est in ((4, ":"), (8, "--"), (16, "-")):
        a.plot(f, 20 * np.log10(C.respuesta(f, N) / N + 1e-9), "k" + est, label=f"N = {N}")
    a.axhline(C.lobulo_lateral(16), color=G2, lw=0.6)
    a.text(0.5, C.lobulo_lateral(16) + 1.5, "lóbulo lateral, N = 16: " + coma(round(C.lobulo_lateral(16), 1)) + " dB", ha="right", fontsize=7)
    a.set_ylim(-50, 3)
    a.set_xlim(0, 0.5)
    a.set_xlabel("frecuencia / frecuencia de muestreo")
    a.set_ylabel("|H(f)| / N (dB)")
    a.legend(loc="upper right", ncol=3)
    guardar(fig, "respuesta")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
