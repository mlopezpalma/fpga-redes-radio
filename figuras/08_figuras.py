"""Figuras grandes del capítulo 8: estructura de un fichero VHDL frente a un módulo SystemVerilog, ciclo de
simulación con deltas, tabla de resolución de std_logic (leída del std_logic_1164 que trae GHDL), líneas de
código, diagramas de tiempos de las trazas del banco (Icarus y GHDL), coste por ciclo de la simulación y sesgo
de los redondeos.  Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/08-<nombre>.png.
Uso: python figuras/08_figuras.py [nombre ...]
"""
import json
import re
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

from calculos import cap08 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
REPO = Path(__file__).resolve().parents[1]
FIG = {}
G1, G2 = "0.45", "0.75"
STD1164 = Path("/usr/lib/ghdl/src/ieee2008/std_logic_1164-body.vhdl")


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
    fig.savefig(PNG / f"08-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5, mono=False):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs,
           family="DejaVu Sans Mono" if mono else "DejaVu Sans")


def flecha(a, x0, y0, x1, y1, ls="-"):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7, "ls": ls})


@figura
def estructura():
    fig, a = plt.subplots(figsize=(5.2, 3.0))
    a.set_xlim(0, 10.4)
    a.set_ylim(0, 6)
    a.axis("off")
    a.text(2.4, 5.75, "SystemVerilog (07a)", ha="center", weight="bold")
    a.text(7.8, 5.75, "VHDL-2008 (08a)", ha="center", weight="bold")
    izq = [(4.6, 0.7, "$clog2 incorporada"), (3.5, 0.9, "module suma_ventana\n#(parameter …) (puertos);"),
           (2.2, 1.0, "always_ff @(posedge clk)\nregistro de desplazamiento"),
           (0.9, 1.0, "generate … nivel[l-1].s\nárbol con anchura W + l")]
    der = [(4.6, 0.7, "package suma_ventana_pkg\nfunction clog2"),
           (3.5, 0.9, "entity suma_ventana\ngeneric (…); port (…);"),
           (2.2, 1.0, "architecture rtl: process (clk)\nv <= x & v(0 to N-2);"),
           (0.9, 1.0, "if … generate / else generate\narray de WS bits y cortes")]
    for (y, h, t), (y2, h2, t2) in zip(izq, der):
        caja(a, 0.2, y, 4.4, h, t, fs=7, mono=True)
        caja(a, 5.6, y2, 4.6, h2, t2, "0.92", fs=7, mono=True)
        flecha(a, 4.65, y + h / 2, 5.55, y2 + h2 / 2, ls=":")
    a.text(5.1, 0.35, "library ieee; use ieee.numeric_std.all;  →  tipos signed y unsigned con su aritmética",
           ha="center", fontsize=7)
    guardar(fig, "estructura", comas=False)


@figura
def delta():
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    a.set_xlim(0, 10.4)
    a.set_ylim(0, 4.4)
    a.axis("off")
    caja(a, 0.2, 2.9, 2.6, 1.0, "tiempo T\n(flanco de clk)", "0.92")
    caja(a, 3.6, 2.9, 2.8, 1.0, "δ: se ejecutan los\nprocesos despertados")
    caja(a, 7.2, 2.9, 3.0, 1.0, "las señales toman\nsu valor nuevo")
    flecha(a, 2.85, 3.4, 3.55, 3.4)
    flecha(a, 6.45, 3.4, 7.15, 3.4)
    a.annotate("", (5.0, 2.85), (8.7, 2.85), arrowprops={"arrowstyle": "->", "lw": 0.7,
                                                         "connectionstyle": "arc3,rad=-0.45"})
    a.text(6.9, 1.75, "¿algún evento? → δ + 1", ha="center")
    caja(a, 7.2, 0.25, 3.0, 0.9, "sin eventos: avanza\nel tiempo a T + Δt", "0.92")
    flecha(a, 8.7, 2.85, 8.7, 1.2)
    a.text(0.2, 1.6, "variable  :=  cambia al momento\nseñal  <=  cambia en el delta siguiente",
           family="DejaVu Sans Mono", fontsize=7, va="center")
    guardar(fig, "delta", comas=False)


def tabla_resolucion():
    t = STD1164.read_text()
    bloque = t[t.index("constant resolution_table"):]
    filas = re.findall(r"\(('.'(?:,\s*'.')+)\)", bloque)[:9]
    return [re.findall(r"'(.)'", f) for f in filas]


@figura
def resolucion():
    tab = tabla_resolucion()
    v = "UX01ZWLH-"
    fig, a = plt.subplots(figsize=(3.6, 3.4))
    gris = {"U": "0.55", "X": "0.75", "W": "0.88"}
    for i in range(9):
        for j in range(9):
            c = tab[i][j]
            a.add_patch(plt.Rectangle((j, 8 - i), 1, 1, fc=gris.get(c, "white"), ec="k", lw=0.4))
            a.text(j + 0.5, 8 - i + 0.5, c, ha="center", va="center", fontsize=8, family="DejaVu Sans Mono")
        a.text(-0.4, 8 - i + 0.5, v[i], ha="center", va="center", weight="bold", family="DejaVu Sans Mono")
        a.text(i + 0.5, 9.4, v[i], ha="center", va="center", weight="bold", family="DejaVu Sans Mono")
    a.set_xlim(-1, 9.1)
    a.set_ylim(-0.1, 9.9)
    a.set_aspect("equal")
    a.axis("off")
    guardar(fig, "resolucion", comas=False)


@figura
def lineas():
    r = C.cifras()
    fig, a = plt.subplots(figsize=(4.6, 2.0))
    et = ["suma de ventana\n(07a SV / 08a VHDL)", "producto Q1.15\n(08b Verilog / VHDL)"]
    v = [int(r["lin_sv"]), int(r["lin_pv"])]
    h = [int(r["lin_vhd"]), int(r["lin_pvhd"])]
    y = np.arange(2)
    a.barh(y + 0.2, v, 0.38, color="white", edgecolor="k", lw=0.6, label="Verilog / SystemVerilog")
    a.barh(y - 0.2, h, 0.38, color="0.7", edgecolor="k", lw=0.6, label="VHDL-2008")
    for yy, a1, a2 in zip(y, v, h):
        a.text(a1 + 1, yy + 0.2, str(a1), va="center")
        a.text(a2 + 1, yy - 0.2, str(a2), va="center")
    a.set_yticks(y)
    a.set_yticklabels(et)
    a.set_xlabel("líneas con código (sin comentarios ni vacías)")
    a.legend(loc="upper right")
    a.set_xlim(0, max(v + h) * 1.6)
    a.set_ylim(-0.6, 1.9)
    a.yaxis.set_major_formatter(plt.FixedFormatter(et))
    guardar(fig, "lineas", comas=False)


@figura
def ondas_dos():
    for sim in ("icarus", "ghdl"):
        ondas.dibujar(f"08a-arranque-{sim}", PNG / f"08-ondas-{sim}.png",
                      [("clk", "reloj"), ("rst", "bit"), ("ent_val", "bit"), ("x", "bus"), ("sal_val", "bit"),
                       ("y", "bus")], desde=0, hasta=22, formato="d")


@figura
def coste():
    v = C.evidencia("08a-velocidad")
    n = np.array(v["ciclos"], float)
    fig, a = plt.subplots(figsize=(4.6, 2.3))
    for sim, m, col, et in (("ghdl", "o-", "k", "GHDL 1.0 (mcode)"), ("icarus", "s--", G1, "Icarus 11")):
        t0, c = C.ajuste(n, v[sim])
        a.loglog(n, np.array(v[sim]) / n * 1e6, m, ms=3.5, color=col, label=f"{et}: medido")
        x = np.logspace(1.9, 6.1, 80)
        a.loglog(x, (t0 + c * 1e-6 * x) / x * 1e6, ":", color=col, lw=0.7)
        a.axhline(c, color=col, lw=0.4)
    a.set_xlabel("ciclos simulados")
    a.set_ylabel("tiempo por ciclo (µs)")
    a.legend(loc="upper right")
    guardar(fig, "coste", comas=False)


@figura
def sesgo():
    D = np.arange(1, 11)
    fig, a = plt.subplots(figsize=(4.6, 2.3))
    for nom, f, m, col in (("truncar (fixed_truncate)", C.PROD.trunca, "v:", G1),
                           ("al más cercano, empate arriba", C.arriba, "^--", G1),
                           ("al par (fixed_round)", C.PROD.redondea_par, "o-", "k")):
        a.plot(D, [C.sesgo(f, int(d), 6) for d in D], m, ms=3.5, color=col, label=nom)
    a.plot(D, -(1 - 2.0 ** -D) / 2, color=G2, lw=2.5, alpha=0.6, zorder=0, label="−(1 − 2⁻ᴰ)/2")
    a.plot(D, 2.0 ** -(D + 1), color=G2, lw=2.5, alpha=0.6, zorder=0, label="2⁻⁽ᴰ⁺¹⁾")
    a.axhline(0, color="k", lw=0.4)
    a.set_xlabel("D (bits que se quitan)")
    a.set_ylabel("error medio (LSB de salida)")
    a.legend(loc="center right", bbox_to_anchor=(1, 0.36), fontsize=7)
    guardar(fig, "sesgo")


@figura
def ondas_producto():
    ondas.dibujar("08b-producto-q-arranque", PNG / "08-ondas-producto.png",
                  [("clk", "reloj"), ("rst", "bit"), ("a", "bus"), ("b", "bus"), ("y", "bus")],
                  desde=0, hasta=15, formato="d", ancho_in=5.2)


if __name__ == "__main__":
    for nombre in sys.argv[1:] or FIG:
        FIG[nombre]()
