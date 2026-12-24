"""Figuras grandes del capítulo 10: flujo de los generadores, redes de ordenación,
comparadores frente a N, arquitectura de 10a, diagrama de tiempos (traza del banco),
recursos y frecuencia del barrido, y líneas de código de cada lenguaje.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/10-<nombre>.png.
Uso: python figuras/10_figuras.py [nombre ...]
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

from calculos import cap10 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"
MARCA = {"transposicion": "^", "bitonica": "s", "par_impar": "o"}
ETQ = {"transposicion": "transposición", "bitonica": "bitónica", "par_impar": "par-impar"}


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
    fig.savefig(PNG / f"10-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


@figura
def flujo():
    fig, a = plt.subplots(figsize=(5.4, 3.0))
    a.set_xlim(0, 13)
    a.set_ylim(0, 6.6)
    a.axis("off")
    filas = [("Amaranth 0.5\n(Python)", "RTLIL", "yosys\nwrite_verilog", "Verilog"),
             ("MyHDL 0.11\n(Python)", None, "convertidor\nde MyHDL", "Verilog\ny VHDL"),
             ("SpinalHDL 1.15\n(Scala)", None, "generador\nde SpinalHDL", "Verilog\ny VHDL"),
             ("Chisel 7.17\n(Scala)", "FIRRTL", "firtool\n(CIRCT)", "SystemVerilog"),
             ("Clash\n(Haskell)", "GHC Core", "compilador\nde Clash", "Verilog, VHDL\no SV")]
    for k, (fuente, ir, herr, sal) in enumerate(filas):
        y = 5.6 - 1.2 * k
        gris = "0.92" if k < 4 else "white"
        caja(a, 0.1, y - 0.4, 2.3, 0.8, fuente, gris)
        if ir:
            caja(a, 3.0, y - 0.3, 1.5, 0.6, ir)
            flecha(a, 2.4, y, 3.0, y)
            flecha(a, 4.5, y, 5.1, y)
        else:
            flecha(a, 2.4, y, 5.1, y)
        caja(a, 5.1, y - 0.4, 2.0, 0.8, herr)
        flecha(a, 7.1, y, 7.7, y)
        caja(a, 7.7, y - 0.4, 2.0, 0.8, sal, gris)
        if k < 4:
            flecha(a, 9.7, y, 10.4, 3.2 if k < 4 else y)
    caja(a, 10.4, 2.4, 2.5, 1.6, "banco cocotb\nde 10a (Icarus,\nGHDL) y síntesis\n(yosys, Vivado)",
         "0.85")
    a.text(6.5, 0.05, "gris: ejecutado en este capítulo; blanco: presentado sin ejecutar",
           ha="center", fontsize=7)
    a.text(1.25, 6.35, "lo que escribes", ha="center", fontsize=7)
    a.text(3.75, 6.35, "forma intermedia", ha="center", fontsize=7)
    a.text(8.7, 6.35, "lo que lee la síntesis", ha="center", fontsize=7)
    guardar(fig, "flujo", comas=False)


def dibuja_red(a, red, n, titulo):
    capas = C.redes.capas(C.redes.REDES[red](n), n)
    x = 0.6
    for k, capa in enumerate(capas):
        # dentro de una capa, separa los comparadores que se solapan en vertical
        cols = []
        for (p, q) in sorted(capa, key=lambda t: min(t)):
            lo, hi = sorted((p, q))
            for c in cols:
                if all(hi < min(r) or lo > max(r) for r in c):
                    c.append((p, q))
                    break
            else:
                cols.append([(p, q)])
        ancho = 0.45 * len(cols)
        a.add_patch(plt.Rectangle((x - 0.25, -0.6), ancho + 0.05, n + 0.2,
                                  fc="0.93" if k % 2 == 0 else "white", ec="none"))
        a.text(x - 0.25 + ancho / 2, n - 0.25, f"{k + 1}", ha="center", fontsize=7)
        for c in cols:
            for (p, q) in c:
                y0, y1 = n - 1 - p, n - 1 - q
                a.plot([x, x], [y0, y1], "k", lw=0.9)
                a.plot([x], [y0], "o", ms=3.4, color="k", mfc="white", mew=0.8)  # mínimo
                a.plot([x], [y1], "o", ms=3.4, color="k")                       # máximo
            x += 0.45
        x += 0.25
    for i in range(n):
        a.plot([0.1, x - 0.1], [n - 1 - i, n - 1 - i], color=G1, lw=0.6, zorder=0)
        a.text(0.0, n - 1 - i, f"{i}", ha="right", va="center", fontsize=7)
    a.set_xlim(-0.4, 9.2)
    a.set_ylim(-0.8, n + 0.2)
    a.axis("off")
    c = len(C.redes.REDES[red](n))
    a.set_title(f"{titulo}: {c} comparadores, {len(capas)} capas", fontsize=7.5)


@figura
def redes():
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.0, 4.2))
    dibuja_red(a, "bitonica", 8, "Bitónica, N = 8")
    dibuja_red(b, "par_impar", 8, "Par-impar de Batcher, N = 8 (la de 10a)")
    fig.text(0.5, 0.01, "círculo blanco: sale el menor; negro: el mayor. Franjas: capas",
             ha="center", fontsize=7)
    fig.tight_layout(pad=0.4, rect=(0, 0.04, 1, 1))
    fig.savefig(PNG / "10-redes.png", dpi=300)
    plt.close(fig)


@figura
def comparadores():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.4))
    ns = np.array([2 ** k for k in range(1, 11)])
    for red, f in (("transposicion", C.c_transposicion), ("bitonica", C.c_bitonica),
                   ("par_impar", C.c_par_impar)):
        a.plot(ns, [f(n) for n in ns], "-" + MARCA[red], ms=3, mfc="white", color="k",
               label=ETQ[red])
        b.plot(ns, [f(n) / C.cota(n) for n in ns], "-" + MARCA[red], ms=3, mfc="white",
               color="k", label=ETQ[red])
    a.plot(ns, [C.cota(n) for n in ns], "--", color=G1, label="⌈log₂ N!⌉")
    for x in (a, b):
        x.set_xscale("log", base=2)
        x.set_xticks([2, 8, 32, 128, 512])
        x.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{int(v)}"))
        x.set_xlabel("N")
    a.set_yscale("log")
    b.set_yscale("log")
    a.set_ylabel("comparadores")
    b.set_ylabel("comparadores / cota")
    a.legend(loc="upper left", fontsize=7)
    b.axhline(1, color=G2, lw=0.6)
    guardar(fig, "comparadores")


@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.5))
    a.set_xlim(0, 13)
    a.set_ylim(-0.2, 5.4)
    a.axis("off")
    capas = C.redes.capas(C.redes.par_impar(8), 8)
    a.text(0.05, 4.6, "ent\n8 × 8 bits", fontsize=7, va="center")
    x = 1.4
    for k, capa in enumerate(capas):
        caja(a, x, 2.6, 1.05, 2.2, f"capa {k + 1}\n\n{len(capa)}\ncomp.\n\n"
             f"{8 - 2 * len(capa)}\npasan", "0.93", fs=7)
        a.add_patch(plt.Rectangle((x + 1.1, 2.6), 0.18, 2.2, fc="0.6", ec="k", lw=0.6))
        a.add_patch(plt.Rectangle((x + 1.1, 1.0), 0.18, 0.6, fc="0.6", ec="k", lw=0.6))
        flecha(a, x - 0.35, 3.7, x, 3.7)
        flecha(a, x - 0.35, 1.3, x + 1.1, 1.3)
        x += 1.75
    flecha(a, x - 0.35, 3.7, x + 0.1, 3.7)
    flecha(a, x - 0.35, 1.3, x + 0.1, 1.3)
    a.text(x + 0.15, 3.7, "sal", va="center", fontsize=7)
    a.text(x + 0.15, 1.3, "sal_val", va="center", fontsize=7)
    a.text(0.05, 1.3, "ent_val", va="center", fontsize=7)
    caja(a, 1.4, -0.1, 4.6, 0.75, "comparador = restador de W bits\n+ 2 multiplexores de W bits",
         fs=7)
    a.text(9.6, 0.25, "gris oscuro: registro (datos sin reset;\nla validez, con reset)",
           fontsize=7, ha="center", va="center")
    guardar(fig, "arquitectura", comas=False)


@figura
def ondas_ordenacion():
    """Diagrama de tiempos de la traza de 10a, con los buses abiertos en 8 números."""
    import json
    d = json.loads((ondas.TRAZAS / "10a-ordenacion.json").read_text(encoding="utf-8"))["datos"]
    n = min(16, len(d["rst"]))
    filas = [("clk", "reloj"), ("rst", "bit"), ("ent_val", "bit")] + \
            [(f"ent[{i}]", ("ent", i)) for i in range(8)] + [("sal_val", "bit")] + \
            [(f"sal[{i}]", ("sal", i)) for i in range(8)]
    fig, a = plt.subplots(figsize=(4.9, 0.3 + 0.17 * len(filas)))
    for f, (nombre, tipo) in enumerate(reversed(filas)):
        y = f
        a.text(-0.4, y + 0.35, nombre, ha="right", va="center", fontsize=7)
        if tipo == "reloj":
            for k in range(n):
                a.plot([k, k, k + .5, k + .5, k + 1], [y, y + .7, y + .7, y, y], "k", lw=0.5)
        elif tipo == "bit":
            v = [x or 0 for x in d[nombre][:n]]
            xs = [k for k in range(n) for _ in (0, 1)][1:] + [n]
            ys = [y + .7 * b for b in v for _ in (0, 1)]
            a.plot(xs, ys, "k", lw=0.8)
        else:
            bus, i = tipo
            val = d[f"{bus}_val" if bus == "sal" else "ent_val"][:n]
            for k in range(n):
                x = d[bus][k]
                if x is None or not val[k]:
                    continue
                a.add_patch(plt.Rectangle((k + .05, y + .05), .9, .62, fc="0.9", ec="none"))
                a.text(k + .5, y + .35, str((x >> (8 * i)) & 255), ha="center",
                       va="center", fontsize=7)
    a.set_xlim(-0.2, n + 0.2)
    a.set_ylim(-0.6, len(filas) + 0.2)
    a.set_yticks([])
    a.set_xticks(range(0, n + 1, 2))
    a.set_xlabel("ciclo de reloj (muestras de la traza)")
    for lado in ("left", "right", "top"):
        a.spines[lado].set_visible(False)
    fig.tight_layout(pad=0.3)
    fig.savefig(PNG / "10-ondas.png", dpi=300)
    plt.close(fig)


def _serie(red, fam, clave):
    b = C.barrido()
    pts = [(n, b[f"{red}-N{n}"][fam]) for n in (4, 8, 16, 32)
           if b.get(f"{red}-N{n}", {}).get(fam)]
    return [p[0] for p in pts], [clave(p[1]) for p in pts]


@figura
def recursos():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.4))
    for red in C.REDES:
        n, lut = _serie(red, "ecp5", lambda r: r["recursos"]["lut"] + 2 * r["recursos"]["acarreo"])
        a.plot(n, lut, "-" + MARCA[red], ms=3.5, mfc="white", color="k", label=ETQ[red])
        n, lk = _serie(red, "kria", lambda r: r["recursos"]["lut"])
        if n:
            b.plot(n, lk, "-" + MARCA[red], ms=3.5, mfc="white", color="k", label=ETQ[red])
    for x in (a, b):
        x.set_xscale("log", base=2)
        x.set_yscale("log")
        x.set_xticks([4, 8, 16, 32])
        x.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{int(v)}"))
        x.set_xlabel("N (W = 8)")
    a.set_ylabel("LUT4 + 2·CCU2C (ECP5)")
    b.set_ylabel("LUT (K26, Vivado)")
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "recursos")


@figura
def fmax():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3))
    for red in C.REDES:
        n, f = _serie(red, "ecp5", lambda r: r.get("fmax_mhz") or np.nan)
        a.plot(n, f, "-" + MARCA[red], ms=3.5, mfc="white", color="k", label=ETQ[red])
        n, f = _serie(red, "kria", lambda r: r.get("fmax_mhz") or np.nan)
        if n:
            b.plot(n, f, "-" + MARCA[red], ms=3.5, mfc="white", color="k", label=ETQ[red])
    for x in (a, b):
        x.set_xscale("log", base=2)
        x.set_xticks([4, 8, 16, 32])
        x.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{int(v)}"))
        x.set_xlabel("N (W = 8)")
        x.set_ylim(bottom=0)
    a.set_ylabel("Fmax, MHz (ECP5, nextpnr)")
    b.set_ylabel("Fmax, MHz (K26, Vivado)")
    a.legend(loc="lower left", fontsize=7)
    guardar(fig, "fmax")


@figura
def lineas():
    fig, a = plt.subplots(figsize=(5.0, 2.3))
    ks = list(C.FUENTES)
    fu = [sum(C.lineas(f) for f in C.FUENTES[k][0]) for k in ks]
    ge = [C.lineas(C.FUENTES[k][1]) for k in ks]
    x = np.arange(len(ks))
    a.bar(x - 0.2, fu, 0.38, color="0.35", label="lo que escribes")
    a.bar(x + 0.2, ge, 0.38, color="0.8", ec="k", lw=0.4, label="Verilog que sale (N = 8)")
    for i in range(len(ks)):
        a.text(x[i] - 0.2, fu[i] + 5, str(fu[i]), ha="center", fontsize=7)
        a.text(x[i] + 0.2, ge[i] + 5, str(ge[i]), ha="center", fontsize=7)
    a.set_xticks(x)
    a.set_xticklabels([C.NOMBRE[k] for k in ks])
    a.set_ylabel("líneas con código")
    a.legend(loc="upper right", fontsize=7)
    a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    guardar(fig, "lineas", comas=False)


if __name__ == "__main__":
    for nombre in sys.argv[1:] or FIG:
        FIG[nombre]()
