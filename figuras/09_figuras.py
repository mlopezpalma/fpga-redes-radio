"""Figuras grandes del capítulo 9: el banco del libro, la arquitectura de un banco cocotb, el árbitro de 09a,
la cobertura medida, la detección de mutantes, la inducción y los diagramas de tiempos (traza del banco y
contraejemplo de SymbiYosys).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/09-<nombre>.png.
Uso: python figuras/09_figuras.py [nombre ...]
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.patches import Ellipse, FancyBboxPatch  # noqa: E402

from calculos import cap09 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
TRAZAS = Path(__file__).resolve().parents[1] / "evidencia" / "trazas"
FIG = {}
G1, G2 = "0.45", "0.75"


def figura(f):
    FIG[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre, comas=True, rect=(0, 0, 1, 1)):
    for a in fig.axes:
        if a.axison:
            a.spines[["top", "right"]].set_visible(False)
            if comas and a.get_xscale() == "linear":
                a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
            if comas and a.get_yscale() == "linear":
                a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.4, rect=rect)
    fig.savefig(PNG / f"09-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.12, ls="-"):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7, "ls": ls})
    if texto:
        a.text((x0 + x1) / 2, (y0 + y1) / 2 + dy, texto, ha="center", fontsize=7)


def lienzo(w, h, xl, yl):
    fig, a = plt.subplots(figsize=(w, h))
    a.set_xlim(0, xl)
    a.set_ylim(0, yl)
    a.axis("off")
    return fig, a


@figura
def flujo_banco():
    fig, a = lienzo(5.4, 2.9, 12, 6.4)
    caja(a, 0.1, 2.6, 1.9, 1.3, "fpga.yaml\nrtl/*.v, *.vhd\ntb/test_*.py\nmodelo.py", gris="0.92", fs=7)
    caja(a, 3.0, 4.6, 2.6, 0.9, "cocotb + Icarus\n(Verilog)", fs=7)
    caja(a, 3.0, 3.4, 2.6, 0.9, "cocotb + GHDL\n(VHDL-2008)", fs=7)
    caja(a, 3.0, 2.2, 2.6, 0.9, "ghdl --synth\n(¿sintetizable?)", fs=7)
    caja(a, 3.0, 0.4, 2.6, 1.4, "yosys en 8 familias\n+ nextpnr (iCE40,\nECP5, Gowin)", fs=7)
    caja(a, 6.4, 0.4, 2.3, 1.4, "Vivado 2024.2\nK26 fuera de\ncontexto", fs=7)
    caja(a, 6.4, 3.0, 2.3, 2.1, "evidencia/\nNN-nombre.json\n(pruebas, LUT,\nFF, BRAM, DSP,\nFmax, WNS)", gris="0.92", fs=7)
    caja(a, 6.4, 5.4, 2.3, 0.8, "evidencia/trazas/", gris="0.92", fs=7)
    caja(a, 9.5, 3.0, 2.3, 2.1, "calculos/capNN.py\nfiguras/NN_*.py\n→ {=capNN.clave}\n:::sintesis", fs=7)
    for y in (5.05, 3.85, 2.65):
        flecha(a, 2.0, 3.25, 3.0, y)
    flecha(a, 2.0, 3.25, 3.0, 1.1)
    for y in (5.05, 3.85, 2.65):
        flecha(a, 5.6, y, 6.4, min(max(y, 3.3), 4.8))
    flecha(a, 5.6, 1.1, 6.4, 1.1)
    flecha(a, 7.55, 1.8, 7.55, 3.0)
    flecha(a, 4.3, 5.5, 6.4, 5.8, "Traza", dy=0.1)
    flecha(a, 8.7, 4.05, 9.5, 4.05)
    flecha(a, 8.7, 5.8, 10.6, 5.1)
    a.text(1.05, 2.3, "un diseño", ha="center", fontsize=7)
    a.text(9.5, 1.1, "«N de N diseños\ncorrectos»: todas las\npruebas pasan y\ntodo rutado", fontsize=7, va="center")
    guardar(fig, "flujo-banco", comas=False)


@figura
def capas():
    fig, a = lienzo(5.4, 2.6, 12, 5.6)
    caja(a, 0.2, 2.2, 1.9, 1.2, "estímulo\n(dirigido o\naleatorio)", fs=7)
    caja(a, 2.9, 2.2, 1.7, 1.2, "conductor\n(escribe los\npuertos)", fs=7)
    caja(a, 5.4, 2.0, 1.8, 1.6, "diseño\n(DUT) en\nel simulador", gris="0.85", fs=7)
    caja(a, 8.0, 2.2, 1.7, 1.2, "monitor\n(lee los\npuertos)", fs=7)
    caja(a, 10.2, 2.2, 1.7, 1.2, "comparador\n(bit a bit)", fs=7)
    caja(a, 5.0, 4.2, 2.6, 1.0, "modelo.py\n(la especificación)", gris="0.92", fs=7)
    caja(a, 8.0, 0.2, 1.7, 1.1, "aserciones\nde protocolo", fs=7)
    caja(a, 10.2, 0.2, 1.7, 1.1, "cobertura\nfuncional", fs=7)
    flecha(a, 2.1, 2.8, 2.9, 2.8)
    flecha(a, 4.6, 2.8, 5.4, 2.8)
    flecha(a, 7.2, 2.8, 8.0, 2.8)
    flecha(a, 9.7, 2.8, 10.2, 2.8)
    a.plot([1.15, 1.15, 5.0], [3.4, 4.7, 4.7], "k", lw=0.7)
    flecha(a, 7.6, 4.7, 11.05, 3.4)
    flecha(a, 8.85, 2.2, 8.85, 1.3)
    flecha(a, 9.5, 2.2, 10.6, 1.3)
    a.text(0.2, 5.25, "Python (cocotb)", fontsize=7, color=G1)
    a.text(5.45, 1.55, "Verilog o VHDL", fontsize=7, color=G1)
    guardar(fig, "capas", comas=False)


@figura
def arquitectura_arbitro():
    fig, a = lienzo(5.4, 2.4, 12, 5.2)
    a.text(0.1, 3.2, "req[3:0]", va="center", fontsize=7)
    flecha(a, 1.0, 3.2, 1.6, 3.2)
    caja(a, 1.6, 1.8, 3.6, 2.8, "búsqueda circular\ndesde ptr:\nk = N−1 … 0,\nj = ptr + k (− N)\nel último req[j]\nactivo gana", fs=7)
    flecha(a, 5.2, 3.6, 6.3, 3.6, "idx", dy=0.15)
    flecha(a, 5.2, 2.5, 6.3, 2.5, "hay", dy=0.15)
    caja(a, 6.3, 3.2, 1.5, 0.9, "1 ≪ idx", fs=7)
    caja(a, 6.3, 1.8, 1.5, 0.9, "idx + 1\n(mod N)", fs=7)
    a.add_patch(plt.Rectangle((8.3, 3.2), 0.25, 0.9, fc="0.6", ec="k", lw=0.6))
    a.add_patch(plt.Rectangle((8.3, 1.8), 0.25, 0.9, fc="0.6", ec="k", lw=0.6))
    flecha(a, 7.8, 3.65, 8.3, 3.65)
    flecha(a, 7.8, 2.25, 8.3, 2.25)
    flecha(a, 8.55, 3.65, 10.0, 3.65)
    a.text(10.1, 3.65, "gnt[3:0]", va="center", fontsize=7)
    a.plot([8.55, 9.2, 9.2, 3.4], [2.25, 2.25, 1.0, 1.0], "k", lw=0.7)
    flecha(a, 3.4, 1.0, 3.4, 1.8)
    a.text(9.3, 1.6, "ptr (2 bits)", fontsize=7)
    a.text(8.0, 4.5, "registros (gris)", fontsize=7)
    a.text(6.0, 0.3, "hay = 0: gnt ← 0 y ptr no cambia; rst: gnt ← 0 y ptr ← 0", ha="center", fontsize=7)
    guardar(fig, "arquitectura-arbitro", comas=False)


def a_bits(origen, destino, buses):
    """Separa los buses de una traza en bits para dibujarlos uno a uno."""
    d = json.loads((TRAZAS / f"{origen}.json").read_text(encoding="utf-8"))
    datos = {}
    for s in d["senales"]:
        v = d["datos"][s]
        if s in buses:
            for i in range(buses[s]):
                datos[f"{s}{i}"] = [None if x is None else (x >> i) & 1 for x in v]
        else:
            datos[s] = v
    (TRAZAS / f"{destino}.json").write_text(json.dumps({"senales": list(datos), "con_signo": {}, "anchos": {},
                                                        "datos": datos}) + "\n", encoding="utf-8")
    return list(datos)


@figura
def ondas_arbitro():
    a_bits("09a-arbitro-arranque", "09a-arbitro-bits", {"req": 4, "gnt": 4})
    ondas.dibujar("09a-arbitro-bits", PNG / "09-ondas-arbitro.png",
                  [("clk", "reloj"), ("rst", "bit")] + [(f"req{i}", "bit") for i in range(4)]
                  + [(f"gnt{i}", "bit") for i in range(4)], desde=0, hasta=22)


@figura
def ondas_contraejemplo():
    """Como ondas.dibujar, pero con el valor de cada ciclo escrito en los buses (cambian cada ciclo)."""
    d = json.loads((TRAZAS / "09a-m4-contraejemplo.json").read_text(encoding="utf-8"))["datos"]
    n = len(d["rst"])
    filas = [("clk", "reloj"), ("rst", None)] + [(f"req{i}", ("req", i)) for i in range(4)] + \
            [(f"gnt{i}", ("gnt", i)) for i in range(4)] + [("ptr", "bus"), ("racha", "bus")]
    fig, a = plt.subplots(figsize=(4.7, 0.25 + 0.32 * len(filas)))
    for y, (nom, tipo) in enumerate(reversed(filas)):
        if tipo == "reloj":
            xs, ys = [], []
            for k in range(n):
                xs += [k, k, k + 0.5, k + 0.5]
                ys += [0, 0.8, 0.8, 0]
            a.plot(xs, [y * 1.5 + v for v in ys], "k", lw=0.6)
        elif tipo == "bus":
            for k, v in enumerate(d[nom]):
                a.fill([k + .1, k + .25, k + .9, k + 1.05, k + .9, k + .25], [y * 1.5 + .4, y * 1.5 + .8,
                       y * 1.5 + .8, y * 1.5 + .4, y * 1.5, y * 1.5], facecolor="0.92", edgecolor="k", lw=0.5)
                a.text(k + 0.57, y * 1.5 + 0.4, "X" if v is None else str(v), ha="center", va="center", fontsize=7)
        else:
            v = d["rst"] if tipo is None else [(x >> tipo[1]) & 1 for x in d[tipo[0]]]
            xs, ys = [], []
            for k, b in enumerate(v):
                xs += [k, k + 1]
                ys += [y * 1.5 + 0.8 * b] * 2
            a.plot(xs, ys, "k", lw=0.8)
        a.text(-0.6, y * 1.5 + 0.4, nom, ha="right", va="center", fontsize=7)
    a.set_xlim(-0.5, n + 0.5)
    a.set_ylim(-0.3, len(filas) * 1.5)
    a.set_yticks([])
    for sp in ("left", "right", "top"):
        a.spines[sp].set_visible(False)
    a.set_xlabel("paso de SymbiYosys (ciclo de reloj)")
    guardar(fig, "ondas-contraejemplo")


@figura
def cobertura():
    cob = C.evidencia("09a-cobertura")
    fig, axs = plt.subplots(1, 2, figsize=(5.4, 2.9), sharey=True)
    for a, g, M in ((axs[0], "cruce", 64), (axs[1], "espera", 16)):
        for est, ls, carga, et in (("uniforme", "-", 0.5, "50 %"), ("carga_alta", "--", 0.9, "90 %")):
            s = np.array(cob[est][g])
            n = np.arange(1, len(s) + 1)
            a.plot(n, 100 * s, "k", ls=ls, lw=0.9, label=f"medida, peticiones al {et}")
            pi = C.frecuencias_casillas(carga)[g]
            a.plot(n, 100 * C.cobertura_esperada(pi, n), color=G2, ls=ls, lw=1.6, zorder=0,
                   label=f"(1.2) con π medidas, {et}")
        a.set_xscale("log")
        a.set_xlabel("ciclos de la prueba")
        a.set_title(f"{g}: {M} casillas", fontsize=7.5)
    axs[0].set_ylabel("cobertura (%)")
    h, l = axs[0].get_legend_handles_labels()
    ley = fig.legend(h, l, loc="lower center", ncol=2, fontsize=7)
    for t in ley.get_texts():
        t.set_text(t.get_text().replace("(1.2) ", "teoría "))
    guardar(fig, "cobertura", rect=(0, 0.15, 1, 1))


@figura
def deteccion():
    fo = C.evidencia("09a-formal")
    pm = C.p_mutantes()
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    n = np.logspace(0, 5.3, 300)
    estilos = {"m1": "-", "m2": "--", "m3": "-.", "m4": ":"}
    for m, (p, _) in pm.items():
        et = C.cientifico(p, 1) if p < 1e-3 else coma(round(p, 3))
        a.plot(n, 1 - (1 - p) ** n, "k", ls=estilos[m], label=f"{m}: p = {et}")
        caz = sorted(c["pruebas"] for c in fo["mutantes"][m]["caza"])
        a.plot(caz, (np.arange(1, len(caz) + 1) - 0.5) / len(caz), "o", ms=3.5, mfc="white", color="k")
    a.set_xscale("log")
    a.set_xlabel("pruebas aleatorias de 16 ciclos")
    a.set_ylabel("P(fallo encontrado)")
    a.legend(loc="lower right")
    a.text(60, 0.45, "círculos: banco cocotb con Icarus,\n5 semillas por mutante", fontsize=7)
    guardar(fig, "deteccion")


@figura
def induccion_estados():
    fig, a = lienzo(5.4, 2.6, 12, 5.6)
    a.add_patch(Ellipse((6, 2.8), 11.4, 5.2, fc="0.95", ec="k", lw=0.7))
    a.add_patch(Ellipse((4.2, 2.8), 6.6, 3.8, fc="0.85", ec="k", lw=0.7))
    a.add_patch(Ellipse((3.4, 2.8), 3.6, 2.4, fc="0.7", ec="k", lw=0.7))
    a.text(6, 5.05, "todos los estados codificables (2ᶠ)", ha="center", fontsize=7)
    a.text(5.6, 4.25, "cumplen la propiedad P", ha="center", fontsize=7)
    a.text(3.4, 3.15, "alcanzables\ndesde el reset", ha="center", fontsize=7)
    xs = [(2.4, 2.4), (3.2, 2.1), (4.1, 2.5)]
    for (x0, y0), (x1, y1) in zip(xs, xs[1:]):
        flecha(a, x0, y0, x1, y1)
    for x, y in xs:
        a.plot(x, y, "o", ms=3, color="k")
    a.text(2.2, 1.75, "base: k pasos desde el reset", fontsize=7)
    cti = [(6.0, 3.0), (6.8, 2.6), (7.5, 2.0), (10.0, 1.6)]
    for (x0, y0), (x1, y1) in zip(cti, cti[1:]):
        flecha(a, x0, y0, x1, y1)
    for x, y in cti[:-1]:
        a.plot(x, y, "s", ms=3, color="k", mfc="white")
    a.plot(*cti[-1], "x", ms=5, color="k")
    a.text(7.9, 3.0, "contraejemplo de la inducción:\nk estados con P, no alcanzables,\ny el siguiente sin P", fontsize=7)
    a.text(10.0, 1.15, "¬P", ha="center", fontsize=7)
    guardar(fig, "induccion-estados", comas=False)


if __name__ == "__main__":
    for nombre in sys.argv[1:] or FIG:
        FIG[nombre]()
