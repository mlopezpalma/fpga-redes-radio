"""Gráficas pequeñas del capítulo 8: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap08.py, del modelo de hdl/08b-producto-q, de las trazas del banco y de evidencia/08a-velocidad.json.
Salida: png/08-g-<nombre>.png.   Uso: python figuras/08_graficas.py [nombre ...]
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap08 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
REPO = Path(__file__).resolve().parents[1]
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
        if not a.axison:
            continue
        a.spines[["top", "right"]].set_visible(False)
        if a.get_xscale() == "linear" and not getattr(a, "sin_coma_x", False):
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"08-g-{nombre}.png", dpi=300)
    plt.close(fig)


def con_signo(u, n):
    return u - (1 << n) if u >= 1 << (n - 1) else u


@grafica
def rango():
    n = 4
    u = np.arange(1 << n)
    s = np.array([con_signo(int(v), n) for v in u])
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.6, 1]})
    a.plot(u, u, "o-", ms=2.5, color=G1, label="unsigned")
    a.plot(u[:8], s[:8], "s", ms=2.5, color="k", label="signed")
    a.plot(u[8:], s[8:], "s", ms=2.5, color="k")
    a.plot(u[:8], s[:8], "k", lw=0.7)
    a.plot(u[8:], s[8:], "k", lw=0.7)
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlabel("patrón de 4 bits (leído sin signo)")
    a.set_ylabel("valor")
    a.set_xticks([0, 4, 8, 12, 15])
    a.legend(loc="upper left")
    bits = np.arange(2, 17)
    b.semilogy(bits, 2.0 ** bits - 1, color=G1, label="máx. unsigned")
    b.semilogy(bits, 2.0 ** (bits - 1) - 1, "k", label="máx. signed")
    b.axhline(2 ** 31 - 1, color=G2, ls=":", lw=0.8)
    b.text(2, 2 ** 31 * 0.25, "integer", va="top")
    b.set_xlabel("N (bits)")
    b.set_ylim(1, 2 ** 34)
    b.legend(loc="center right", fontsize=7)
    guardar(fig, "rango")


@grafica
def suma():
    k = np.arange(-8, 8)
    exacta = 2 * k
    envuelta = np.array([con_signo(int(v) % 16, 4) for v in exacta])
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.6, 1]})
    a.plot(k, exacta, ":", color=G1, label="a + b exacta")
    a.plot(k, envuelta, "o", ms=2.5, color="k", label="a + b en 4 bits")
    a.axhspan(-8, 7, color="0.93")
    a.set_xlabel("a = b (signed de 4 bits)")
    a.set_xticks([-8, -4, 0, 4, 7])
    a.set_ylabel("suma")
    a.legend(loc="upper left")
    L = np.arange(2, 17)
    b.plot(L, L, "k", label="max(La, Lb)")
    b.plot(L, L + 1, color=G1, ls="--", label="sin desbordar")
    b.set_xlabel("La = Lb (bits)")
    b.set_ylabel("bits del resultado")
    b.set_yticks([4, 8, 12, 16])
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "suma")


@grafica
def producto():
    n = 4
    v = np.arange(-8, 8)
    A, B = np.meshgrid(v, v)
    P = (A * B).ravel()
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.6, 1]})
    a.plot(np.repeat(v, 16), (A * B).T.ravel(), ".", ms=2, color=G1)
    a.plot([-8], [64], "o", ms=4, mfc="none", color="k")
    a.axhline(63, color="k", lw=0.6, ls="--")
    a.axhline(-64, color="k", lw=0.6, ls="--")
    a.text(-7.6, 58, "2⁶ − 1: tope de 7 bits", va="top")
    a.set_xlabel("a (signed de 4 bits), todos los b")
    a.set_xticks([-8, -4, 0, 4, 7])
    a.set_ylabel("a · b")
    N = np.arange(2, 19)
    b.plot(N, 2 * N, "k", label="La + Lb")
    b.plot(N, 2 * N - 1, color=G1, ls="--", label="sin el caso (−,−)")
    b.set_xlabel("La = Lb (bits)")
    b.set_ylabel("bits del producto")
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "producto")
    return P


@grafica
def sfixed():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.6, 1]})
    k = np.arange(-8, 8)
    a.axhline(0, color=G2, lw=0.5)
    a.plot(k / 4, np.zeros_like(k), "|", ms=10, color="k")
    a.plot(k / 4, np.zeros_like(k), "o", ms=2.5, color="k")
    a.annotate("−2¹ = −2", (-2, 0), xytext=(-2, 0.5), ha="center", arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.annotate("2¹ − 2⁻² = 1,75", (1.75, 0), xytext=(1.5, 0.5), ha="center",
               arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.annotate("paso 2⁻² = 0,25", (0.25, 0), xytext=(0.4, -0.55), ha="center",
               arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.set_ylim(-1, 1)
    a.set_yticks([])
    a.spines["left"].set_visible(False)
    a.set_xlabel("valores de sfixed(1 downto −2)")
    R = np.arange(-16, 1)
    b.semilogy(-R, 2.0 ** R, "k", label="paso 2ᴿ")
    b.semilogy(-R, 2.0 ** (-R) * 0 + 2, color=G1, ls="--", label="2ᴸ con L = 1")
    b.set_xlabel("−R (bits fraccionarios)")
    b.legend(loc="center right", fontsize=7)
    guardar(fig, "sfixed")


@grafica
def reglas():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    filas = [("a: sfixed(0 downto −15)", 0, -15), ("b: sfixed(0 downto −15)", 0, -15),
             ("a + b: (1 downto −15)", 1, -15), ("a · b: (1 downto −30)", 1, -30),
             ("resize(a · b, 0, −15)", 0, -15)]
    for i, (t, hi, lo) in enumerate(reversed(filas)):
        a.barh(i, hi - lo + 1, left=lo - 0.5, height=0.55, color="0.85" if i else "0.6", edgecolor="k", lw=0.5)
        a.text(2.2, i, t, va="center")
    a.axvline(-0.5 + 0.0, color="k", lw=0.6, ls=":")
    a.text(-0.3, 4.6, "coma", ha="left", fontsize=7)
    a.set_xlim(-31.5, 14)
    a.set_yticks([])
    a.spines["left"].set_visible(False)
    a.set_xticks([-30, -25, -20, -15, -10, -5, 0, 1])
    a.set_xlabel("índice del bit (peso 2ⁱ)")
    guardar(fig, "reglas")


@grafica
def redondeo():
    d = 2
    p = np.arange(-8, 8)
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.6, 1]})
    for nom, f, m, col, dx in (("truncar", C.PROD.trunca, "v", G1, -0.04), ("empate arriba", C.arriba, "^", G1, 0),
                               ("al par (fixed_round)", C.PROD.redondea_par, "o", "k", 0.04)):
        e = np.array([f(int(v), d) for v in p]) - p / 4
        a.plot(p / 4 + dx, e, m, ms=3, color=col, mfc="white" if col == G1 else col, label=nom)
    for x in (-1.5, -0.5, 0.5, 1.5):
        a.axvline(x, color=G2, lw=0.4, ls=":")
    a.set_xlabel("p / 2ᴰ (D = 2); punteadas: empates")
    a.set_ylabel("error (LSB)")
    a.legend(loc="upper center", fontsize=7, ncol=3, bbox_to_anchor=(0.5, 1.22), handletextpad=0.2,
             columnspacing=0.8)
    a.set_ylim(-0.9, 0.65)
    D = np.arange(1, 9)
    b.plot(D, [C.sesgo(C.PROD.trunca, int(x), 6) for x in D], "v:", ms=3, color=G1)
    b.plot(D, [C.sesgo(C.arriba, int(x), 6) for x in D], "^--", ms=3, color=G1)
    b.plot(D, [C.sesgo(C.PROD.redondea_par, int(x), 6) for x in D], "o-", ms=3, color="k")
    b.axhline(0, color=G2, lw=0.5)
    b.set_xlabel("D (bits que se quitan)")
    b.set_ylabel("error medio (LSB)")
    guardar(fig, "redondeo")


@grafica
def flanco():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    filas = []
    for i, sim in enumerate(("ghdl", "icarus")):
        d = json.loads((REPO / "evidencia" / "trazas" / f"08a-arranque-{sim}.json").read_text())
        cr = d["crudo"]["y"][:10]
        base = 1.6 * i
        for k, v in enumerate(cr):
            defin = not any(c in v for c in "XUZW-")
            a.add_patch(plt.Rectangle((k, base), 1, 1, fc="white" if defin else "0.75", ec="k", lw=0.5))
            a.text(k + 0.5, base + 0.5, "def." if defin else v[0], ha="center", va="center", fontsize=7)
        a.text(-0.3, base + 0.5, {"ghdl": "GHDL (VHDL)", "icarus": "Icarus (SV)"}[sim], ha="right", va="center")
    a.set_xlim(-3.2, 10.2)
    a.set_ylim(-0.2, 2.8)
    a.set_yticks([])
    a.spines["left"].set_visible(False)
    a.set_xticks(np.arange(10) + 0.5)
    a.set_xticklabels([str(k) for k in range(10)])
    a.sin_coma_x = True
    a.set_xlabel("flanco de subida muestreado por el banco")
    guardar(fig, "flanco")


@grafica
def tiempo():
    v = C.evidencia("08a-velocidad")
    n = np.array(v["ciclos"])
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for sim, m, col, et in (("ghdl", "o", "k", "GHDL 1.0 (mcode)"), ("icarus", "s", G1, "Icarus 11")):
        t0, c = C.ajuste(n, v[sim])
        a.plot(n / 1e3, v[sim], m, ms=3, color=col, label=et)
        x = np.linspace(0, n.max(), 50)
        a.plot(x / 1e3, t0 + c * 1e-6 * x, color=col, lw=0.7)
    a.set_xlabel("ciclos simulados (miles)")
    a.set_ylabel("tiempo (s)")
    a.legend(loc="upper left")
    guardar(fig, "tiempo")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or GRAFICAS:
        GRAFICAS[nombre]()
