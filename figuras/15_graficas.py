"""Gráficas pequeñas del capítulo 15: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap15.py (evidencia del banco, medidas de las herramientas abiertas y el modelo de 15a).
Salida: png/15-g-<nombre>.png.   Uso: python figuras/15_graficas.py [nombre ...]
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

from calculos import cap15 as C  # noqa: E402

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
        if getattr(a, "categorias", False):
            continue
        if a.get_xscale() == "linear":
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"15-g-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- bits de la CRAM
@grafica
def cram():
    ice = C.MED["bitstreams"]["15a-histograma"]["ice40"]
    fig, (a, b) = panel()
    izq = 0
    for k, (nom, bits, n, w) in enumerate(C.TIPOS):
        g = str(0.25 + 0.6 * k / max(1, len(C.TIPOS) - 1))
        a.barh(0, bits / 1e3, left=izq / 1e3, color=g, ec="k", lw=0.3)
        if bits / C.BITS_MOSAICOS > 0.06:
            a.text((izq + bits / 2) / 1e3, 0.45, nom, ha="center", fontsize=7)
        izq += bits
    a.barh(-1, ice["bits_cram"] / 1e3, color="white", ec="k", lw=0.5, hatch="////")
    a.set_yticks([0, -1])
    a.set_yticklabels(["Σ mosaicos", "bancos"])
    a.set_xlabel("kbit de CRAM")
    a.set_ylim(-1.6, 1.0)
    a.categorias = b.categorias = True
    b.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    partes = [ice["bits_cram"], ice["bits_bram"], ice["bits"] - ice["bits_cram"] - ice["bits_bram"]]
    b.bar(range(3), [x / 1e3 for x in partes], color=["0.4", "0.75", "white"], ec="k", lw=0.5)
    b.set_xticks(range(3))
    b.set_xticklabels(["CRAM", "BRAM", "órdenes"])
    b.set_ylabel("kbit del .bin")
    guardar(fig, "cram")


# ---------------------------------------------------------------- entropía
@grafica
def entropia():
    fig, (a, b) = panel()
    p = np.logspace(-4, np.log10(0.5), 300)
    a.semilogx(p, C.entropia(p), "k")
    marcas = []
    for nom, clave in (("06a-barrido", "06a"), ("15a-histograma", "15a"), ("43a-nco", "43a")):
        e = C.MED["bitstreams"][nom].get("ecp5")
        if e:
            pp = e["unos"] / e["bits"]
            a.semilogx(pp, C.entropia(pp), "ko", ms=3, mfc="white")
            marcas.append((clave, e))
    a.set_xlabel("fracción de unos p")
    a.set_ylabel("H(p) (bits por bit)")
    x = np.arange(len(marcas))
    bits = [e["bits"] / 8192 for _, e in marcas]
    cota = [e["bits"] * float(C.entropia(e["unos"] / e["bits"])) / 8192 for _, e in marcas]
    comp = [e["bits_comprimido"] / 8192 for _, e in marcas]
    b.bar(x - 0.27, bits, 0.27, color="white", ec="k", lw=0.5, label="sin comprimir")
    b.bar(x, comp, 0.27, color="0.45", ec="k", lw=0.5, label="ecppack --compress")
    b.bar(x + 0.27, cota, 0.27, color="0.8", ec="k", lw=0.5, label="cota B·H(p)")
    b.set_xticks(x)
    b.set_xticklabels([c for c, _ in marcas])
    b.categorias = True
    b.set_yscale("log")
    b.set_ylabel("KiB (ECP5 25K)")
    b.legend(loc="upper right", fontsize=7, bbox_to_anchor=(1.0, 1.08))
    b.set_ylim(top=max(bits) * 8)
    guardar(fig, "entropia")


# ---------------------------------------------------------------- fuzzing
@grafica
def fuzzing():
    fig, (a, b) = panel()
    K = np.arange(1, 31)
    for N, ls, et in ((C.FUZZ["N"], "-", f"N = {C.FUZZ['N']} (un mosaico)"),
                      (C.MED["bitstreams"]["15a-histograma"]["ice40"]["bits_cram"], "--", "N = toda la CRAM")):
        a.semilogy(K, (N - 1) * 2.0 ** -K, "k" + ls, label=et)
        a.plot(math.log2(N - 1), 1, "ko", ms=3)
    a.axhline(1, color=G2, lw=0.5)
    a.set_xlabel("diseños K")
    a.set_ylabel("falsos esperados")
    a.legend(loc="upper right", fontsize=7)
    a.set_ylim(1e-4, 1e6)
    # cuántos diseños hacen falta frente al tamaño de la zona
    N = np.logspace(1, 7, 100)
    b.semilogx(N, np.log2(N - 1), "k")
    b.semilogx(N, np.log2(N - 1) + np.log2(1 / 0.01), "--", color=G1)
    b.text(2e2, 16.5, "falsos < 0,01", fontsize=7, color=G1)
    b.text(1e4, 9, "falsos < 1", fontsize=7)
    b.set_xlabel("bits candidatos N")
    b.set_ylabel("K mínimo")
    guardar(fig, "fuzzing")


# ---------------------------------------------------------------- fuga por debajo del umbral
@grafica
def fuga():
    fig, (a, b) = panel()
    vt = np.linspace(0, 0.3, 100)
    for n, ls in ((1.0, "-"), (1.3, "--"), (1.6, ":")):
        S = C.pendiente_s(n) / 1000
        a.semilogy(vt * 1000, 10 ** (-vt / S), "k" + ls, label=f"n = {coma(n)}")
    a.set_xlabel("subida del umbral ΔV$_T$ (mV)")
    a.set_ylabel("$I_{off}/I_{off}(0)$")
    a.legend(loc="lower left")
    T = np.linspace(250, 400, 50)
    for n, ls in ((1.0, "-"), (1.3, "--")):
        b.plot(T - 273.15, [C.pendiente_s(n, t) for t in T], "k" + ls)
    b.set_xlabel("temperatura (°C)")
    b.set_ylabel("S (mV por década)")
    guardar(fig, "fuga")


# ---------------------------------------------------------------- pérdida en una casilla
@grafica
def choque():
    fig, (a, b) = panel()
    p = np.linspace(0, 1, 200)
    a.plot(p, p / (1 + p), "k", label="$p/(1+p)$")
    a.plot(p, p, "--", color=G1, label="$p$")
    a.plot(1, 0.5, "ko", ms=3)
    a.text(0.62, 0.55, "constante: ½", fontsize=7)
    a.set_xlabel("probabilidad p de la casilla")
    a.set_ylabel("fracción perdida")
    a.legend(loc="upper left")
    # simulación del modelo: una casilla con probabilidad p, las demás al azar
    import random
    rng = random.Random(3)
    ps = [0.05, 0.2, 0.4, 0.6, 0.8, 1.0]
    med = []
    for q in ps:
        m = [5 if rng.random() < q else rng.randrange(8, 1024) for _ in range(6000)]
        sin = C.HIST.cuentas(m, anticipa=False)
        n5 = m.count(5)
        med.append(1 - sin[5] / n5)
    b.plot(p, p / (1 + p), "k")
    b.plot(ps, med, "ko", ms=3, mfc="white")
    b.set_xlabel("p")
    b.set_ylabel("pérdida en la casilla (modelo)")
    guardar(fig, "choque")


# ---------------------------------------------------------------- colisión de una gaussiana
@grafica
def colision():
    fig, (a, b) = panel()
    s = np.logspace(-1, 2, 60)
    col = [C.colision(C.gauss_discreta(x)) for x in s]
    a.loglog(s, col, "k", label="$\\sum p_i^2$ exacta")
    a.loglog(s, 1 / (2 * np.sqrt(np.pi) * s), "--", color=G1, label="$1/(2\\sqrt{\\pi}\\sigma)$")
    a.axhline(1 / 1024, color=G2, lw=0.5)
    a.text(0.12, 1.4 / 1024, "uniforme, 1024 casillas", fontsize=7)
    a.set_xlabel("σ (casillas)")
    a.set_ylabel("probabilidad de choque")
    a.legend(loc="upper right")
    x = np.linspace(-4, 4, 400)
    for sg, ls in ((0.5, ":"), (1, "-"), (2, "--")):
        b.plot(x, np.exp(-x ** 2 / (2 * sg ** 2)) / (sg * np.sqrt(2 * np.pi)), "k" + ls, label=f"σ = {coma(sg)}")
        p2 = (np.exp(-x ** 2 / (2 * sg ** 2)) / (sg * np.sqrt(2 * np.pi))) ** 2
        b.plot(x, p2, ls, color=G2)
        if sg == 1:
            b.fill_between(x, p2, color="0.85", lw=0)
    b.set_xlabel("x (casillas)")
    b.set_ylabel("p(x) y p(x)²")
    b.legend(loc="upper right", fontsize=7)
    guardar(fig, "colision")


# ---------------------------------------------------------------- saturación
@grafica
def saturacion():
    fig, (a, b) = panel()
    W = np.arange(8, 33)
    fs = 25e6
    for et, pm, ls in (("σ = 1", C.gauss_discreta(1).max(), "-"), ("σ = 30", C.gauss_discreta(30).max(), "--"),
                       ("uniforme", 1 / 1024, ":")):
        a.semilogy(W, [C.t_saturacion(int(w), fs, pm) for w in W], "k" + ls, label=et)
    a.axhline(1, color=G2, lw=0.5)
    a.axvline(18, color=G2, lw=0.5)
    a.set_xlabel("bits de la cuenta W")
    a.set_ylabel("segundos hasta saturar")
    a.legend(loc="upper left", fontsize=7)
    s = np.logspace(-0.5, 2, 60)
    b.loglog(s, [C.gauss_discreta(x).max() for x in s], "k", label="$p_{max}$")
    b.loglog(s, 1 / (np.sqrt(2 * np.pi) * s), "--", color=G1, label="$1/(\\sqrt{2\\pi}\\sigma)$")
    b.set_xlabel("σ (casillas)")
    b.set_ylabel("$p_{max}$")
    b.legend(loc="lower left")
    guardar(fig, "saturacion")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or GRAFICAS:
        GRAFICAS[nombre]()
        print("png/15-g-" + nombre + ".png")
