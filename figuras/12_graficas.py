"""Gráficas pequeñas del capítulo 12: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap12.py (placas.json, evidencia del banco, barrido de ocupación de 12a y su modelo).
Salida: png/12-g-<nombre>.png.   Uso: python figuras/12_graficas.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap12 as C  # noqa: E402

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


def guardar(fig, nombre):
    for a in fig.axes:
        a.spines[["top", "right"]].set_visible(False)
        if a.get_xscale() == "linear" and not getattr(a, "cat_x", False):
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear" and not getattr(a, "cat_y", False):
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"12-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def coste():
    """Coste por mil celdas de cada placa, ordenado; gris claro = precio sin verificar."""
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    f = sorted(C.comparables(), key=C.coste_klut)
    c = [C.coste_klut(x) for x in f]
    a.bar(range(len(f)), c, color=[G2 if x["falta_precio"] else "k" for x in f], ec="k", lw=0.3)
    a.set_yscale("log")
    a.set_xticks(range(len(f)))
    a.set_xticklabels([x["nombre"] for x in f], rotation=45, ha="right", rotation_mode="anchor", fontsize=7)
    a.cat_x = True
    a.set_ylabel("USD por\nmil celdas")
    a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    guardar(fig, "coste")


@grafica
def pareto():
    """Izquierda: la región que domina una placa. Derecha: las placas de menos de 100 USD y su frente."""
    fig, (a, b) = panel()
    p, n = 30, 20   # punto ilustrativo, sin escala: la región se dibuja, no se mide
    a.add_patch(plt.Rectangle((p, 0), 60, n, fc="0.9", ec="none"))
    a.plot([p], [n], "ko")
    a.annotate("A", (p, n), xytext=(3, 3), textcoords="offset points")
    a.text(p + 25, n / 2, "A domina\nesta región", ha="center", va="center")
    a.plot([12], [30], "o", mfc="white", mec="k")
    a.annotate("B: ni domina ni es dominada", (12, 30), xytext=(5, 0), textcoords="offset points", va="center")
    a.set_xlim(0, 80)
    a.set_ylim(0, 40)
    a.set_xlabel("precio P")
    a.set_ylabel("celdas N")
    a.set_xticks([])
    a.set_yticks([])
    f = [x for x in C.comparables() if x["precio"] < 100]
    fr = sorted(C.pareto(f), key=lambda x: x["precio"])
    for x in f:
        b.plot(x["precio"], x["celdas"] / 1000, "o", ms=3, mfc="k" if x in fr else "white", mec="k", mew=0.5)
    b.step([x["precio"] for x in fr], [x["celdas"] / 1000 for x in fr], "k", where="post", lw=0.7)
    b.set_xlabel("precio (USD)")
    b.set_ylabel("miles de celdas")
    guardar(fig, "pareto")


@grafica
def relacion():
    """Izquierda: cota de Shannon de LUT de 4 por función de k entradas. Derecha: ρ medido en los diseños del libro."""
    fig, (a, b) = plt.subplots(1, 2, figsize=(4.6, 1.8), gridspec_kw={"width_ratios": [1, 1.6]})
    k = np.arange(4, 9)
    a.bar(k, 2.0 ** (k - 3) - 1, color=G2, ec="k", lw=0.3)
    for x in k:
        a.text(x, 2.0 ** (x - 3) - 1, f"{2 ** (x - 3) - 1}", ha="center", va="bottom", fontsize=7)
    a.set_xlabel("entradas k")
    a.set_ylabel("LUT de 4 (cota)")
    a.set_ylim(0, 36)
    pares = sorted(C.relacion_lut(), key=lambda t: t[1] / t[2])
    r = [i / k_ for _, i, k_ in pares]
    b.bar(range(len(r)), r, color=G2, ec="k", lw=0.3)
    b.axhline(np.median(r), color="k", ls="--", lw=0.7)
    b.axhline(7, color=G1, ls=":", lw=0.7)
    b.text(0, 7.2, "cota k = 6", fontsize=7, va="bottom")
    b.text(0, np.median(r) + 0.2, "mediana", fontsize=7, va="bottom")
    b.set_ylim(0, 8.5)
    b.set_xticks([])
    b.set_xlabel(f"{len(r)} diseños del libro, ordenados")
    b.set_ylabel(r"$\rho$ = LUT4 / LUT6")
    guardar(fig, "relacion")


@grafica
def ocupacion():
    """Ocupación del CORDIC de 43b en cada placa de cadena abierta, con la línea de lleno."""
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    i = C.DISENOS.index("43b-cordic")
    u = C.matriz()[i]
    nombres = [dict((t[0], t[1]) for t in C.TABLA)[al] for al, _ in C.CAPACIDAD]
    a.bar(range(len(u)), [100 * min(x, 3) for x in u], color=["k" if x > 1 else G2 for x in u], ec="k", lw=0.3)
    a.axhline(100, color="k", ls="--", lw=0.7)
    a.text(len(u) - 0.5, 104, "chip lleno", ha="right", va="bottom")
    a.set_xticks(range(len(u)))
    a.set_xticklabels(nombres, fontsize=7)
    a.cat_x = True
    a.set_ylabel("u (%)")
    guardar(fig, "ocupacion")


@grafica
def fmax():
    """Fmax mediana de tres semillas relativa a la del punto menos ocupado, frente a la ocupación (12a, nextpnr)."""
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    b = C.barrido()
    for fam, m, nom in (("ice40", "o", "iCE40, vecina contigua"), ("ice40_global", "^", "iCE40, vecina a K/2"),
                        ("ecp5", "s", "ECP5, vecina contigua")):
        if not b.get(fam):
            continue
        f0 = np.median(b[fam][0][2])
        a.plot([100 * x[1] for x in b[fam]], [np.median(x[2]) / f0 for x in b[fam]], "k-", marker=m, ms=3,
               mfc="white", lw=0.6, label=nom)
    a.axhline(1, color=G2, lw=0.5)
    a.set_xlabel("ocupación u (%)")
    a.set_ylabel(r"$F_{max}(u)\,/\,F_{max}(u_0)$")
    a.set_xlim(0, 100)
    a.set_ylim(0.6, 1.4)
    a.legend(loc="lower left", fontsize=7, ncol=3)
    guardar(fig, "fmax")


@grafica
def potencia():
    """Actividad α de cada bit de los tres registros de una unidad de 12a, medida en el modelo."""
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    al = C.actividad()
    for n, m, nom in (("l", "o", "LFSR l"), ("a", "s", "acumulador a"), ("x", "^", "cadena x")):
        a.plot(range(16), al[n], "k-", marker=m, ms=3, mfc="white", lw=0.6, label=nom)
    a.set_ylim(0, 0.6)
    a.set_xlabel("bit")
    a.set_ylabel(r"actividad $\alpha$")
    a.legend(loc="lower right", ncol=3)
    guardar(fig, "potencia")


@grafica
def kit():
    """Coste de cada kit sin IVA y con IVA (precios de placas.json)."""
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for i, (nom, al) in enumerate(C.KITS):
        s, con = C.kit(al)
        a.barh(i, s, color="k")
        a.barh(i, con - s, left=s, color=G2, ec="k", lw=0.3)
    a.set_yticks(range(len(C.KITS)))
    a.set_yticklabels([n for n, _ in C.KITS])
    a.cat_y = True
    a.invert_yaxis()
    a.set_xlabel("USD (negro: precio; gris: IVA)")
    guardar(fig, "kit")


if __name__ == "__main__":
    for n in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[n]()
        print("ok", n)
