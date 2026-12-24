"""Gráficas pequeñas del capítulo 7: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap07.py, de las trazas del banco (evidencia/trazas/07b-*.json) y del barrido de 07a.
Salida: png/07-g-<nombre>.png.   Uso: python figuras/07_graficas.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap07 as C  # noqa: E402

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
    fig.savefig(PNG / f"07-g-{nombre}.png", dpi=300)
    plt.close(fig)


def _xy(nombre, n=14):
    """x[n] e y[n] alineadas (y retrasada un ciclo de muestreo, como en tb/comun.py)."""
    d = C.traza(nombre)["datos"]
    x = d["x"][:n]
    y = ([0] + d["y"])[:n]
    return np.arange(n), np.array(x), np.array(y)


@grafica
def retardos():
    fig, (a, b) = panel()
    casos = ((a, (("07b-desplaza", "o", "<= : x[n−3]"), ("07b-desplaza-bloq", "s", "= : x[n−1]")),
              "un solo bloque"),
             (b, (("07b-carrera", "o", "carrera (Icarus)"), ("07b-carrera-red", "s", "red sintetizada")),
              "dos bloques con ="))
    for ax, series, tit in casos:
        n, x, _ = _xy("07b-desplaza", 12)
        ax.plot(n, x, color="0.75", lw=2.2, label="x[n]")
        for (nom, mk, eti), mfc in zip(series, ("black", "white")):
            _, _, y = _xy(nom, 12)
            ax.plot(n, y, "k" + mk, ms=3.5, mfc=mfc, lw=0.6, ls="-", label=eti)
        ax.set_xlabel("ciclo n")
        ax.set_xticks(range(0, 12, 2))
        ax.set_yticks(range(0, 13, 4))
        ax.legend(loc="upper left", handlelength=1.6)
        ax.set_title(tit, fontsize=7)
    a.set_ylabel("valor (x sube 1 por ciclo)")
    guardar(fig, "retardos")


@grafica
def crecimiento():
    fig, (a, b) = panel()
    N = np.arange(1, 65)
    W = 12
    a.plot(N, [C.bits_salida(W, int(k)) for k in N], "k-", drawstyle="steps-pre", label="W + ⌈log₂N⌉")
    a.plot(N, W + np.log2(N), color=G1, ls="--", label="W + log₂N")
    a.set_xlabel("N (muestras)")
    a.set_ylabel("bits de la suma")
    a.legend(loc="lower right")
    for W_ in (8, 12, 16):
        b.plot(N, [C.bits_salida(W_, int(k)) - W_ for k in N], "k-", drawstyle="steps-pre", lw=0.8)
    pot = 2 ** np.arange(0, 7)
    b.plot(pot, np.log2(pot), "ko", ms=3, label="N = 2ᴸ: la cota se alcanza")
    b.set_xlabel("N")
    b.set_ylabel("bits de crecimiento")
    b.legend(loc="lower right")
    guardar(fig, "crecimiento")


@grafica
def profundidad():
    fig, (a, b) = panel()
    N = np.arange(2, 33)
    a.plot(N, N - 1, "k-", label="cadena: N − 1")
    a.plot(N, [C.niveles(int(k)) for k in N], "k-", drawstyle="steps-pre", lw=1.3, label="árbol: ⌈log₂N⌉")
    a.axhline(1, color=G2, ls=":", label="árbol segmentado: 1")
    a.set_xlabel("N")
    a.set_ylabel("sumadores en el camino")
    a.legend(loc="upper left")
    for arq, est, eti in ((1, "k-", "árbol"), (2, "k--", "segmentado")):
        b.plot(N, [2 + (C.niveles(int(k)) if arq == 2 else 0) for k in N], est, drawstyle="steps-pre",
               label=eti)
    b.set_xlabel("N")
    b.set_ylabel("latencia (ciclos)")
    b.legend(loc="center right")
    guardar(fig, "profundidad")


@grafica
def bits():
    fig, (a, b) = panel()
    N = 2 ** np.arange(1, 7)
    a.plot(N, [C.bits_sumador(12, int(k), 0) for k in N], "k--^", ms=3, mfc="white", label="cadena")
    a.plot(N, [C.bits_sumador(12, int(k), 1) for k in N], "k-o", ms=3, mfc="white", label="árbol")
    a.set_xscale("log", base=2)
    a.set_xticks(N, [str(int(k)) for k in N])
    a.set_xlabel("N = 2ᴸ (W = 12)")
    a.set_ylabel("bits de sumador")
    a.legend(loc="upper left")
    # medido: CCU2C de la ECP5 (2 bits cada uno) en el árbol segmentado
    bar = C.barrido()
    Ns = [n for n in (4, 8, 16, 32) if f"N{n}-ARQ2" in bar]
    teo = [C.bits_sumador(12, n, 2) for n in Ns]
    med = [2 * bar[f"N{n}-ARQ2"]["ecp5"]["recursos"]["acarreo"] for n in Ns]
    b.plot(Ns, teo, "k-", label="ecuación")
    b.plot(Ns, med, "ko", ms=3.5, mfc="white", label="2 × CCU2C (ECP5)")
    b.set_xscale("log", base=2)
    b.set_xticks(Ns, [str(n) for n in Ns])
    b.set_xlabel("N, árbol segmentado")
    b.legend(loc="upper left")
    guardar(fig, "bits")


@grafica
def biestables():
    fig, (a, b) = panel()
    N = 2 ** np.arange(1, 7)
    for arq, est, eti in ((1, "k--s", "árbol (ARQ = 1)"), (2, "k-o", "segmentado (ARQ = 2)")):
        a.plot(N, [C.biestables(12, int(k), arq) for k in N], est, ms=3, mfc="white", label=eti)
    a.set_xscale("log", base=2)
    a.set_xticks(N, [str(int(k)) for k in N])
    a.set_xlabel("N = 2ᴸ (W = 12)")
    a.set_ylabel("biestables")
    a.legend(loc="upper left")
    bar = C.barrido()
    for arq, mk in ((1, "s"), (2, "o")):
        Ns = [n for n in (4, 8, 16, 32) if f"N{n}-ARQ{arq}" in bar]
        b.plot(Ns, [C.biestables(12, n, arq) for n in Ns], "k-", lw=0.6)
        b.plot(Ns, [bar[f"N{n}-ARQ{arq}"]["ecp5"]["recursos"]["ff"] for n in Ns], "k" + mk, ms=3.5,
               mfc="white", label=f"ECP5, ARQ = {arq}")
    b.set_xscale("log", base=2)
    b.set_xticks([4, 8, 16, 32], ["4", "8", "16", "32"])
    b.set_xlabel("N")
    b.legend(loc="upper left")
    guardar(fig, "biestables")


@grafica
def tiempo():
    fig, (a, b) = panel()
    bar = C.barrido()
    for fam, ax, tit in (("ecp5", a, "ECP5 (nextpnr)"), ("kria", b, "K26 (Vivado)")):
        for arq, mk, eti in ((0, "^", "cadena"), (1, "s", "árbol"), (2, "o", "segmentado")):
            Ns = [n for n in (4, 8, 16, 32) if bar.get(f"N{n}-ARQ{arq}", {}).get(fam, {}).get("fmax_mhz")]
            ax.plot(Ns, [1000 / bar[f"N{n}-ARQ{arq}"][fam]["fmax_mhz"] for n in Ns], "k-" + mk, ms=3.5,
                    mfc="white", lw=0.7, label=eti)
        ax.set_xscale("log", base=2)
        ax.set_xticks([4, 8, 16, 32], ["4", "8", "16", "32"])
        ax.set_xlabel("N")
        ax.set_title(tit, fontsize=7)
        ax.set_ylim(bottom=0)
    a.set_ylabel("periodo mínimo (ns)")
    a.legend(loc="upper left")
    guardar(fig, "tiempo")


@grafica
def respuesta():
    fig, (a, b) = panel()
    f = np.linspace(0, 0.5, 2001)
    N = 8
    a.plot(f, C.respuesta(f, N), "k-")
    ceros = np.arange(1, N // 2 + 1) / N
    a.plot(ceros, 0 * ceros, "ko", ms=3, mfc="white", label="ceros en k/N")
    a.plot([0], [N], "k^", ms=3.5, label="continua: N")
    a.set_xlabel("f / f_s".replace("_", ""))
    a.set_ylabel("|H(f)|, N = 8")
    a.legend(loc="upper right")
    n = np.arange(0, 16)
    esc = np.array(C.SUMA.suma_ventana([1] * 16, N))
    b.step(n, esc, "k-", where="post", label="escalón de 1")
    b.axhline(N, color=G2, ls=":")
    b.set_xlabel("muestra n")
    b.set_ylabel("y[n]")
    b.legend(loc="lower right")
    guardar(fig, "respuesta")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre]()
        print("ok", nombre)
