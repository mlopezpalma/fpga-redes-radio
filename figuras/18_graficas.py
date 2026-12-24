"""Gráficas pequeñas del capítulo 18: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Las fórmulas y los datos salen de
calculos/cap18.py (que lee la evidencia del experimento del capítulo).
Salida: png/18-g-<nombre>.png.   Uso: python figuras/18_graficas.py [nombre ...]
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

from calculos import cap18 as C  # noqa: E402
from calculos.cap17 import wilson  # noqa: E402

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
        if a.get_xscale() == "linear" and not getattr(a, "categorias", False):
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"18-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def puntuacion():
    """La puntuación bruta frente a la neta cuando una fracción e de los vivos es equivalente."""
    fig, (a, b) = panel()
    n = 100
    for vivos, ls in ((10, "-"), (30, "--"), (50, ":")):
        e = np.linspace(0, vivos, 200)
        a.plot(e, 100 * (n - vivos) / (n - e), color="k", ls=ls, label=f"{vivos} vivos de {n}")
    a.set_xlabel("mutantes equivalentes E")
    a.set_ylabel("puntuación neta (%)")
    a.set_ylim(40, 101)
    a.legend(fontsize=7, loc="lower right")
    rm = C.resumen_mutantes()
    ds = list(rm)
    x = np.arange(len(ds))
    bruta = [100 * C.puntuacion(v["muertos"], v["validos"]) for v in rm.values()]
    neta = [100 * C.puntuacion(v["muertos"], v["validos"], v["equivalentes"] + v["iguales"]) for v in rm.values()]
    b.bar(x - 0.2, bruta, 0.4, color="white", ec="k", lw=0.5, label="bruta")
    b.bar(x + 0.2, neta, 0.4, color=G1, ec="k", lw=0.5, label="sin equivalentes")
    b.set_xticks(x, [d.split("-")[0] for d in ds], fontsize=7)
    b.categorias = True
    b.set_ylabel("puntuación (%)")
    b.set_ylim(0, 105)
    b.legend(fontsize=7, loc="upper center", bbox_to_anchor=(0.5, 1.2), ncol=2)
    guardar(fig, "puntuacion")


@grafica
def frontera():
    """Izquierda: P(detectar) del mutante de frontera frente a los ciclos válidos, con f = 2^-16 (cota) y con la f
    media de las pruebas aleatorias de 18a. Derecha: la y de esas pruebas y la franja desde la que s = LIM es posible."""
    fig, (a, b) = panel()
    ys, fs, validos, _ = C.frontera_18a()
    f_media = sum(fs) / validos
    T = np.logspace(1, 8, 400)
    a.plot(T, 100 * C.deteccion(2.0 ** -C.W18, T), color="k", label="cota: f = 2$^{-16}$")
    a.plot(T, 100 * C.deteccion(f_media, T), color="k", ls="--", label="f media del banco")
    a.axvline(validos, color=G2, lw=0.6)
    a.text(validos * 1.3, 50, f"{validos}\nciclos", fontsize=7, color=G1)
    a.set_xscale("log")
    a.set_xlabel("ciclos válidos aleatorios T")
    a.set_ylabel("P(detectar) (%)")
    a.legend(fontsize=7, loc="upper left")
    n = len(ys)
    b.plot(range(n), np.array(ys) / 1000, color="k", lw=0.4)
    b.axhspan((C.LIM18 - 2 ** (C.W18 - 1)) / 1000, C.LIM18 / 1000, color=G2, lw=0)
    b.axhspan(-C.LIM18 / 1000, (-C.LIM18 + 2 ** (C.W18 - 1)) / 1000, color=G2, lw=0)
    b.set_xlabel("ciclo de las pruebas aleatorias")
    b.set_ylabel("y (miles)")
    b.set_ylim(-560, 560)
    guardar(fig, "frontera")


@grafica
def profundidad():
    """Izquierda: el acumulador sube a saltos de 2^(W−1) hasta LIM; derecha: el tiempo de bmc de 18a frente a la
    profundidad (evidencia/18a-formal.json)."""
    fig, (a, b) = panel()
    paso = 2 ** (C.W18 - 1)
    y = np.minimum(np.arange(0, 20) * paso, C.LIM18)
    a.step(range(20), y / 1000, where="post", color="k")
    a.axhline(C.LIM18 / 1000, color=G1, ls="--", lw=0.7)
    d = C.profundidad_minima()
    a.axvline(d, color=G2, lw=0.6)
    a.text(d + 0.3, 80, f"{d} ciclos", fontsize=7)
    a.text(0.3, C.LIM18 / 1000 + 15, "LIM", fontsize=7, color=G1)
    a.set_xlabel("ciclo desde el reset")
    a.set_ylabel("y (miles)")
    br = C.FORMAL["barrido"]
    b.plot([x["profundidad"] for x in br], [x["segundos"] for x in br], "o-", color="k", ms=2.5)
    b.set_xlabel("profundidad del bmc (ciclos)")
    b.set_ylabel("tiempo (s)")
    guardar(fig, "profundidad")


@grafica
def newcombe():
    """Fracción de intentos de reparación que compilan, con Wilson, y la diferencia con Newcombe."""
    fig, (a, b) = panel()
    for c, m, off in (("rico", "o", -0.08), ("simple", "s", 0.08)):
        rs = C.reparaciones(c)
        ks = range(1, C.R)
        p, lo, hi = [], [], []
        for k in ks:
            its = [i for r in rs for i in r["intentos"] if i["intento"] == k]
            x, n = sum(i["compila"] for i in its), len(its)
            w = wilson(x, n)
            p.append(100 * x / n)
            lo.append(100 * (x / n - w[0]))
            hi.append(100 * (w[1] - x / n))
        a.errorbar([k + off for k in ks], p, yerr=[lo, hi], fmt=m + "-", color="k" if c == "rico" else G1,
                   ms=3, capsize=1.5, lw=0.7, label=f"mensaje {c}")
    a.set_xticks(range(1, C.R))
    a.set_xlabel("intento de reparación")
    a.set_ylabel("compilan (%)")
    a.set_ylim(40, 100)
    a.legend(fontsize=7, loc="lower right")
    x1, n1 = C.compila_reparacion(C.reparaciones("rico"))
    x2, n2 = C.compila_reparacion(C.reparaciones("simple"))
    d = 100 * (x1 / n1 - x2 / n2)
    lo, hi = C.newcombe(x1, n1, x2, n2)
    b.errorbar([d], [1], xerr=[[d - 100 * lo], [100 * hi - d]], fmt="o", color="k", ms=3, capsize=2)
    b.axvline(0, color=G1, ls="--", lw=0.7)
    b.set_ylim(0.5, 1.5)
    b.set_yticks([])
    b.set_xlim(-10, 35)
    b.set_xlabel("rico − simple (puntos)")
    b.text(d, 1.2, f"{coma(round(d))} [{coma(round(100 * lo))}, {coma(round(100 * hi))}]", ha="center",
           fontsize=7)
    guardar(fig, "newcombe")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
