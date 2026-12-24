"""Figuras grandes del capítulo 18: el bucle rápido, el miter formal, el integrador 18a y los resultados del
experimento (traducción, mutantes y bancos escritos por la IA).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra de 7 pt. Datos de calculos/cap18.py y de la traza de la simulación
de 18a (evidencia/trazas/18a-integrador-saturacion.json).
Salida: png/18-<nombre>.png.   Uso: python figuras/18_figuras.py [nombre ...]
"""
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
from matplotlib.patches import FancyArrowPatch, FancyBboxPatch  # noqa: E402
import numpy as np  # noqa: E402

from calculos import cap18 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.9})
PNG = Path(__file__).resolve().parent / "png"
FIGURAS = {}
G1, G2, G3 = "0.45", "0.7", "0.88"


def figura(f):
    FIGURAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre, ejes=True):
    if ejes:
        for a in fig.axes:
            a.spines[["top", "right"]].set_visible(False)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"18-{nombre}.png", dpi=300, bbox_inches="tight", pad_inches=0.03)
    plt.close(fig)


def caja(ax, x, y, w, h, texto, gris="white", lw=0.8, ls="-"):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08", fc=gris, ec="k",
                                lw=lw, ls=ls))
    ax.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=7, linespacing=1.25)


def flecha(ax, a, b, texto=None, desp=(0, 0.12), estilo="-|>", ls="-", rad=0.0):
    ax.add_patch(FancyArrowPatch(a, b, arrowstyle=estilo, mutation_scale=7, lw=0.7, color="k", ls=ls,
                                 connectionstyle=f"arc3,rad={rad}"))
    if texto:
        ax.text((a[0] + b[0]) / 2 + desp[0], (a[1] + b[1]) / 2 + desp[1], texto, ha="center", va="center",
                fontsize=7)


def linea(ax, puntos):
    for a, b in zip(puntos, puntos[1:]):
        ax.add_patch(FancyArrowPatch(a, b, arrowstyle="-", lw=0.7, color="k"))


# ---------------------------------------------------------------- el bucle rápido
@figura
def bucle():
    fig, ax = plt.subplots(figsize=(5.4, 2.7))
    ax.set_xlim(0, 10.8)
    ax.set_ylim(0.2, 5.4)
    ax.axis("off")
    xs = (0.1, 2.9, 5.7, 8.5)
    w = 1.9
    for x, t, g in zip(xs, ("1. especificar:\nmodelo.py\n(a mano)", "2. el banco:\nbit a bit,\ndirigido y azar",
                            "3. mutantes:\n¿los detecta\nel banco?", "4. el RTL:\na mano,\ngenerado o\ntraducido"),
                       (G3, G3, "white", "white")):
        caja(ax, x, 3.8, w, 1.3, t, g)
    for x, t, g in zip(xs, ("8. en la placa:\nlo que queda\npor medir", "7. síntesis:\nyosys, nextpnr\ny Vivado",
                            "6. formal:\nbmc e\ninducción", "5. simulador:\nIcarus o GHDL\n(segundos)"),
                       (G3, "white", "white", "white")):
        caja(ax, x, 1.6, w, 1.2, t, g)
    for i in range(3):
        flecha(ax, (xs[i] + w, 4.45), (xs[i + 1], 4.45))
    flecha(ax, (xs[3] + w / 2, 3.8), (xs[3] + w / 2, 2.8))
    for i in range(3):
        flecha(ax, (xs[i + 1], 2.2), (xs[i] + w, 2.2))
    flecha(ax, (6.65, 3.8), (6.65, 2.8), estilo="<|-", ls="--")
    ax.text(6.8, 3.3, "vivos:\n¿equivalentes?", ha="left", va="center", fontsize=7)
    linea(ax, [(9.45, 1.6), (9.45, 0.85), (10.65, 0.85), (10.65, 5.25), (9.45, 5.25)])
    flecha(ax, (9.45, 5.25), (9.45, 5.1))
    ax.text(10.55, 0.6, "falla: el error exacto vuelve al paso 4", ha="right", fontsize=7)
    linea(ax, [(3.85, 1.6), (3.85, 1.15), (6.9, 1.15)])
    ax.text(5.4, 0.93, "no cumple: otra arquitectura (paso 4)", ha="center", fontsize=7)
    guardar(fig, "bucle", ejes=False)


# ---------------------------------------------------------------- el miter
@figura
def miter():
    fig, ax = plt.subplots(figsize=(5.0, 2.0))
    ax.set_xlim(0, 10)
    ax.set_ylim(0, 4)
    ax.axis("off")
    caja(ax, 0.1, 1.5, 1.6, 1.0, "entradas\nlibres (las\nelige z3)", G3)
    caja(ax, 3.0, 2.5, 2.0, 1.1, "gold:\nel diseño\ndel libro")
    caja(ax, 3.0, 0.4, 2.0, 1.1, "gate:\nel mutante o\nla traducción")
    caja(ax, 6.2, 1.45, 1.3, 1.1, "¿iguales?\n(=)")
    caja(ax, 8.4, 1.45, 1.5, 1.1, "assert\nen cada\nciclo", G3)
    linea(ax, [(1.7, 2.0), (2.4, 2.0), (2.4, 3.05)])
    flecha(ax, (2.4, 3.05), (3.0, 3.05))
    linea(ax, [(2.4, 2.0), (2.4, 0.95)])
    flecha(ax, (2.4, 0.95), (3.0, 0.95))
    flecha(ax, (5.0, 3.05), (6.4, 2.55), "salidas", desp=(0.3, 0.45))
    flecha(ax, (5.0, 0.95), (6.4, 1.45), "salidas", desp=(0.3, -0.45))
    flecha(ax, (7.5, 2.0), (8.4, 2.0))
    ax.text(4.0, 3.82, "biestables a cero al arrancar, mismo reloj", ha="center", fontsize=7, color="0.3")
    guardar(fig, "miter", ejes=False)


# ---------------------------------------------------------------- 18a-integrador
@figura
def arquitectura():
    fig, ax = plt.subplots(figsize=(5.2, 2.1))
    ax.set_xlim(0, 10.4)
    ax.set_ylim(0, 4.0)
    ax.axis("off")
    caja(ax, 0.1, 2.2, 1.7, 0.9, "extensión\na W+1 bits")
    caja(ax, 2.3, 2.2, 1.5, 0.9, "± (resta)\nW+1 bits")
    caja(ax, 4.3, 2.2, 1.6, 0.9, "sumador\nA+2 bits: s")
    caja(ax, 6.4, 2.2, 1.8, 0.9, "comparadores\ns > LIM\ns < −LIM")
    caja(ax, 6.4, 0.5, 1.8, 0.9, "multiplexor:\nLIM, −LIM o s")
    caja(ax, 8.8, 0.5, 1.4, 0.9, "y (reg)\nA bits", G3)
    caja(ax, 8.8, 2.2, 1.4, 0.9, "sat (reg)", G3)
    flecha(ax, (1.8, 2.65), (2.3, 2.65))
    flecha(ax, (3.8, 2.65), (4.3, 2.65))
    ax.text(4.05, 3.0, "xs", ha="center", fontsize=7)
    flecha(ax, (5.9, 2.65), (6.4, 2.65))
    flecha(ax, (7.3, 2.2), (7.3, 1.4))
    flecha(ax, (8.2, 2.65), (8.8, 2.65))
    flecha(ax, (8.2, 0.95), (8.8, 0.95))
    linea(ax, [(6.15, 2.65), (6.15, 1.2)])
    flecha(ax, (6.15, 1.2), (6.4, 1.2))
    linea(ax, [(10.2, 0.95), (10.35, 0.95), (10.35, 0.2), (5.1, 0.2)])
    flecha(ax, (5.1, 0.2), (5.1, 2.2))
    ax.text(7.6, 0.02, "y de antes del flanco", ha="center", fontsize=7, color="0.3")
    ax.text(0.95, 3.5, "x (W bits, con signo)", ha="center", fontsize=7)
    flecha(ax, (0.95, 3.35), (0.95, 3.1))
    ax.text(3.05, 3.5, "resta", ha="center", fontsize=7)
    flecha(ax, (3.05, 3.35), (3.05, 3.1))
    ax.text(9.5, 3.5, "habilita: x_val; rst borra", ha="center", fontsize=7)
    guardar(fig, "arquitectura", ejes=False)


@figura
def ondas_sat():
    ondas.dibujar("18a-integrador-saturacion", str(PNG / "18-ondas-sat.png"),
                  [("clk", "reloj"), ("x_val", "bit"), ("resta", "bit"), ("x", "bus"), ("y", "analogica"),
                   ("sat", "bit")], desde=0, hasta=62, formato="d")


# ---------------------------------------------------------------- resultados
@figura
def mutantes():
    rm = C.resumen_mutantes()
    ds = list(rm)
    capas = [("muertos", "muertos", "0.15"), ("huecos", "vivos: distintos (hueco)", "0.45"),
             ("iguales", "vivos: iguales en 40 ciclos", "0.7"), ("equivalentes", "vivos: equivalentes", "0.88"),
             ("sin_decidir", "vivos: sin decidir", "white"), ("no_compila", "no compilan", "white"),
             ("memoria", "memoria agotada", "white")]
    tramas = {"no_compila": "////", "memoria": "xxxx", "sin_decidir": "...."}
    fig, ax = plt.subplots(figsize=(5.2, 2.4))
    y = np.arange(len(ds))
    izq = np.zeros(len(ds))
    for clave, nombre, gris in capas:
        v = np.array([rm[d][clave] for d in ds], dtype=float)
        if not v.any():
            continue
        ax.barh(y, v, left=izq, color=gris, ec="k", lw=0.4, hatch=tramas.get(clave), label=nombre, height=0.7)
        izq += v
    for i, d in enumerate(ds):
        v = rm[d]
        neta = C.puntuacion(v["muertos"], v["validos"], v["equivalentes"] + v["iguales"])
        ax.text(izq[i] + 0.5, i, f"{coma(round(100 * neta))} %", va="center", fontsize=7)
    ax.set_yticks(y, ds, fontsize=7)
    ax.invert_yaxis()
    ax.set_xlabel("mutantes (la cifra: puntuación sin los equivalentes ni los iguales)")
    ax.set_xlim(0, 34)
    ax.legend(fontsize=7, loc="upper center", bbox_to_anchor=(0.45, -0.22), ncol=3, handlelength=1.4)
    guardar(fig, "mutantes")


@figura
def traduccion():
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.0, 3.3), gridspec_kw={"height_ratios": [1, 1]})
    grupos = [(m, d) for m in C.MODELOS for d in ("verilog", "vhdl")]
    nombres = [f"{C.NOMBRE[m]} → {'Verilog' if d == 'verilog' else 'VHDL'}" for m, d in grupos]
    comp = [C.compila_alguno(C.traducciones(m, d)) for m, d in grupos]
    n = [len(C.traducciones(m, d)) for m, d in grupos]
    y = np.arange(len(grupos))
    a.barh(y, n, color="white", ec="k", lw=0.5, height=0.65, label="traducciones")
    a.barh(y, comp, color=G1, ec="k", lw=0.5, height=0.65, label="compilan en algún intento")
    for i, c in enumerate(comp):
        a.text(c + 0.6, i, str(c), va="center", fontsize=7)
    a.set_yticks(y, nombres, fontsize=7)
    a.invert_yaxis()
    a.set_xlim(0, 50)
    a.set_xlabel("traducciones (ninguna pasa el banco)")
    a.legend(fontsize=7, loc="upper center", bbox_to_anchor=(0.5, 1.25), ncol=2)
    tipos = [t for t in C.TIPOS if any(C.tipos_intentos(C.traducciones(m, d))[t] for m, d in grupos)]
    grises = ["white", "0.85", "0.6", "0.35", "0.1"]
    izq = np.zeros(len(grupos))
    for t, g in zip(tipos, grises):
        v = np.array([C.tipos_intentos(C.traducciones(m, d))[t] for m, d in grupos], dtype=float)
        tot = np.array([sum(C.tipos_intentos(C.traducciones(m, d)).values()) for m, d in grupos], dtype=float)
        b.barh(y, 100 * v / tot, left=izq, color=g, ec="k", lw=0.4, label=t, height=0.65)
        izq += 100 * v / tot
    b.set_yticks(y, nombres, fontsize=7)
    b.invert_yaxis()
    b.set_xlabel("tipo de fallo de cada intento (%)")
    b.set_xlim(0, 100)
    b.legend(fontsize=7, loc="upper center", bbox_to_anchor=(0.4, -0.35), ncol=5, handlelength=1.2)
    fig.subplots_adjust(hspace=0.75)
    guardar(fig, "traduccion")


@figura
def bancos():
    causas = [c for c, _ in C.CAUSAS_BANCO] + ["nombres y módulos", "no termina"]
    fig, ax = plt.subplots(figsize=(4.8, 1.9))
    y = np.arange(len(causas))
    for j, (m, g) in enumerate(zip(C.MODELOS, ("k", G2))):
        c = Counter(C.causa_banco(b) for b in C.EXP["bancos_ia"] if b["modelo"] == m)
        ax.barh(y + (j - 0.5) * 0.38, [c[k] for k in causas], 0.38, color=g, ec="k", lw=0.4, label=C.NOMBRE[m])
    ax.set_yticks(y, causas, fontsize=7)
    ax.invert_yaxis()
    ax.set_xlabel("bancos (de 21 por modelo) que fallan ya con el diseño correcto")
    ax.legend(fontsize=7, loc="lower right")
    guardar(fig, "bancos")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or FIGURAS):
        FIGURAS[nombre.replace("-", "_")]()
        print("ok", nombre)
