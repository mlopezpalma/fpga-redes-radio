"""Gráficas pequeñas del capítulo 56: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap56.py (las redes binarias de hdl/56a-bnn, la red de 8 bits de 53a y las medidas de yosys).
Salida: png/56-g-<nombre>.png.   Uso: python figuras/56_graficas.py [nombre ...]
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

from calculos import cap56 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.72"
MARCAS = {"32": "o", "64": "s", "128": "^", "256": "D"}


def grafica(f):
    GRAFICAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def panel(n=2, **kw):
    return plt.subplots(1, n, figsize=(4.6, 1.8), **kw)


def guardar(fig, nombre, comas_x=True):
    for a in fig.axes:
        if not a.axison:
            continue
        a.spines[["top", "right"]].set_visible(False)
        if comas_x and a.get_xscale() == "linear":
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"56-g-{nombre}.png", dpi=300)
    plt.close(fig)


def tabla(a, valores, filas, cols, titulo, fila_tit, col_tit):
    for i, fv in enumerate(filas):
        for k, cv in enumerate(cols):
            v = valores[i][k]
            a.add_patch(plt.Rectangle((k, 1 - i), 1, 1, fc="0.85" if v in (1, "+1") else "white",
                                      ec="k", lw=0.6))
            a.text(k + 0.5, 1.5 - i, str(v).replace("-", "−"), ha="center", va="center", fontsize=8)
        a.text(-0.2, 1.5 - i, str(fv), ha="right", va="center", fontsize=7)
    for k, cv in enumerate(cols):
        a.text(k + 0.5, 2.2, str(cv), ha="center", va="bottom", fontsize=7)
    a.text(1, 2.75, titulo, ha="center", fontsize=7)
    a.text(-0.75, 1, fila_tit, ha="right", va="center", fontsize=7)
    a.text(1, -0.35, col_tit, ha="center", va="top", fontsize=7)
    a.set_xlim(-1.9, 2.3)
    a.set_ylim(-0.8, 3.1)
    a.set_aspect("equal")
    a.axis("off")


# ---------------------------------------------------------------- XNOR
@grafica
def codifica():
    fig, (a, b) = panel(2)
    tabla(a, [[1, -1], [-1, 1]], ["+1", "−1"], ["+1", "−1"], "producto x·w", "x", "w")
    tabla(b, [[1, 0], [0, 1]], ["1", "0"], ["1", "0"], "XNOR(bₓ, b_w)", "bₓ", "b_w")
    guardar(fig, "codifica")


@grafica
def popcount():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1, 1.25]})
    n = 16
    pc = np.arange(0, n + 1)
    a.plot(pc, 2 * pc - n, color="k")
    a.plot(pc, 2 * pc - n, "o", ms=2.5, color="k")
    a.axhline(0, color=G2, lw=0.5)
    a.axvline(n / 2, color=G2, lw=0.5, ls=":")
    a.set_xlabel("popcount pc (n = 16)")
    a.set_ylabel("a = Σ xᵢwᵢ")
    rng = np.random.default_rng(50)
    x, w = rng.integers(0, 2, n), rng.integers(0, 2, n)
    xn = 1 - (x ^ w)
    for fila, (nom, v) in enumerate((("bₓ", x), ("b_w", w), ("XNOR", xn))):
        for i, bit in enumerate(v):
            b.add_patch(plt.Rectangle((i, 2 - fila), 1, 0.8, fc="0.3" if bit else "white", ec="k", lw=0.4))
        b.text(-0.4, 2.4 - fila, nom, ha="right", va="center", fontsize=7)
    pcv = int(xn.sum())
    b.text(n / 2, -0.55, f"pc = {pcv}  →  a = 2·{pcv} − 16 = {2 * pcv - n}".replace("-", "−"), ha="center", fontsize=7)
    b.set_xlim(-2.6, n + 0.3)
    b.set_ylim(-1.0, 3.0)
    b.axis("off")
    guardar(fig, "popcount")


@grafica
def momentos():
    fig, (a, b) = panel(2)
    j = C.neurona_ejemplo()
    av = C.preactivaciones(j)
    a.hist(av, bins=np.arange(av.min() - 1, av.max() + 3, 4), color=G2, density=True, label="medida")
    xs = np.linspace(-120, 120, 400)
    a.plot(xs, np.exp(-xs ** 2 / (2 * 784)) / math.sqrt(2 * math.pi * 784), "k", label="binomial, σ = √n")
    a.set_xlabel(f"a de la neurona {j} (10 000 imágenes)")
    a.set_ylabel("densidad")
    a.legend(loc="upper left")
    A = C.preactivaciones()
    b.plot(A.mean(0), A.std(0), "o", ms=2, color="k")
    b.axhline(28, color=G1, ls="--", lw=0.8)
    b.text(A.mean(0).min(), 12, "discontinua: √784 = 28 (al azar)", fontsize=7, color=G1)
    b.set_xlabel("media de a en cada neurona")
    b.set_ylabel("desviación de a")
    b.set_ylim(0, None)
    guardar(fig, "momentos")


@grafica
def bn():
    fig, (a, b) = panel(2)
    j = C.neurona_ejemplo()
    g, be, mu, sd = C.bn(j)
    av = C.preactivaciones(j)
    xs = np.linspace(av.min() - 10, av.max() + 10, 200)
    a.plot(xs, g * (xs - mu) / sd + be, "k")
    a.axhline(0, color=G2, lw=0.5)
    a.axvline(mu, color=G1, ls=":", lw=0.8)
    a.text(mu, a.get_ylim()[0] if False else (g * (xs[0] - mu) / sd + be), " μ", fontsize=7, va="bottom")
    a.set_xlabel("a")
    a.set_ylabel("y = γ(a − μ)/σ + β")
    y = g * (av - mu) / sd + be
    b.hist(y, bins=40, color=G2, density=True)
    b.axvline(0, color="k", lw=0.8)
    b.text(0.62, 0.85, f"{np.mean(y >= 0) * 100:.0f} % con y ≥ 0".replace(".", ","),
           transform=b.transAxes, fontsize=7)
    b.set_xlabel("y en las imágenes de prueba")
    b.set_ylabel("densidad")
    guardar(fig, "bn")


@grafica
def umbral():
    fig, (a, b) = panel(2)
    j = C.neurona_ejemplo()
    g, be, mu, sd = C.bn(j)
    t = C.tau(j)
    xs = np.linspace(-200, 200, 801)
    a.plot(xs, np.where(g * (xs - mu) / sd + be >= 0, 1, -1), "k")
    a.axvline(t, color=G1, ls="--", lw=0.8)
    a.text(t + 5, -0.6, "τ", fontsize=8)
    a.set_xlabel("a")
    a.set_ylabel("h = signo(y)")
    a.set_yticks([-1, 1])
    av = np.arange(int(t) - 8, int(t) + 9)
    av = av[av % 2 == 0]                      # a = 2·pc − 784 es par
    h = np.where(g * (av - mu) / sd + be >= 0, 1, -1)
    b.step(av, h, where="mid", color=G2)
    b.plot(av, h, "o", ms=3, color="k")
    b.axvline(t, color=G1, ls="--", lw=0.8)
    b.set_xlabel("a (solo pares, porque n = 784 es par)")
    b.set_yticks([-1, 1])
    T = int(C.red()[1][j])
    b.text(0.02, 0.55, f"τ = {t:.2f}\nprimer a ≥ τ: {2 * T - 784}\nT = {T}".replace(".", ","),
           transform=b.transAxes, fontsize=7)
    guardar(fig, "umbral")


@grafica
def umbral_pc():
    fig, (a, b) = panel(2)
    T = C.red()[1]
    a.hist(T, bins=25, color=G2)
    a.axvline(392, color="k", ls="--", lw=0.8)
    a.text(470, a.get_ylim()[1] * 0.75, "discontinua:\nn/2 = 392", fontsize=7)
    a.set_xlabel(f"umbral T de las {len(T)} neuronas")
    a.set_ylabel("neuronas")
    t = np.array([C.tau(j) for j in range(len(T))])
    gneg = C.flotante()[f"g_{C.BNN.N1}"] < 0
    tt = np.where(gneg, -t, t)
    xs = np.linspace(tt.min(), tt.max(), 10)
    b.plot(xs, (784 + xs) / 2, color=G1, lw=0.8, label="(n + τ)/2")
    b.plot(tt[~gneg], T[~gneg], "o", ms=2, color="k", label="γ > 0")
    if gneg.any():
        b.plot(tt[gneg], T[gneg], "x", ms=3, color="k", label="γ < 0 (−τ)")
    b.set_xlabel("τ")
    b.set_ylabel("T")
    b.legend(loc="upper left")
    guardar(fig, "umbral-pc")


@grafica
def negativo():
    fig, (a, b) = panel(2)
    jn = C.neurona_negativa()
    g, be, mu, sd = C.bn(jn)
    t = C.tau(jn)
    pc = np.arange(300, 500)
    av = 2 * pc - 784
    h = g * (av - mu) / sd + be >= 0
    a.step(pc, h, where="mid", color="k")
    a.axvline((784 + t) / 2, color=G1, ls="--", lw=0.8)
    a.set_xlabel(f"pc de la neurona {jn} (γ < 0)")
    a.set_ylabel("h")
    a.set_yticks([0, 1])
    b.step(784 - pc, h, where="mid", color="k")
    T = int(C.red()[1][jn])
    b.axvline(T, color=G1, ls="--", lw=0.8)
    b.text(T + 3, 0.5, f"T = {T}", fontsize=7)
    b.set_xlabel("pc′ = n − pc (pesos negados)")
    b.set_yticks([0, 1])
    guardar(fig, "negativo")


# ---------------------------------------------------------------- entrenamiento
@grafica
def ste():
    fig, (a, b) = panel(2)
    y = np.linspace(-2.5, 2.5, 1001)
    a.plot(y, np.where(y >= 0, 1, -1), "k", label="signo(y)")
    a.plot(y, np.clip(y, -1, 1), color=G1, ls="--", label="htanh(y)")
    a.set_xlabel("y")
    a.legend(loc="upper left")
    b.plot(y, (np.abs(y) <= 1).astype(float), color="k", label="1[|y| ≤ 1] (STE)")
    b.annotate("", (0, 1.6), (0, 0), arrowprops={"arrowstyle": "->", "lw": 0.8, "color": G1})
    b.text(-2.5, 1.45, "flecha, δ(y): la derivada\nverdadera del signo", fontsize=7, color=G1)
    b.set_ylim(-0.05, 1.9)
    b.set_xlabel("y")
    b.set_ylabel("∂h/∂y")
    b.legend(loc="upper right")
    guardar(fig, "ste")


@grafica
def latente():
    fig, (a, b) = panel(2)
    R = C.res()["redes"]
    for n1, d in R.items():
        ep = [c["epoca"] for c in d["curva"]]
        a.semilogy(ep, [c["cambios_w1"] for c in d["curva"]], marker=MARCAS[n1], ms=2.5, color="k",
                   lw=0.6, label=f"N₁ = {n1}")
    a.set_xlabel("época")
    a.set_ylabel("pesos que cambian de signo")
    a.legend(loc="lower left", ncol=2)
    W = C.flotante()[f"W1_{C.BNN.N1}"].ravel()
    b.hist(W, bins=60, color=G2)
    b.set_xlabel(f"peso latente de la capa 1 (N₁ = {C.BNN.N1})")
    b.set_ylabel("pesos")
    guardar(fig, "latente")


# ---------------------------------------------------------------- precisión y memoria
@grafica
def memoria():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    R48, R = C.res48(), C.res()["redes"]
    bits = ["8", "6", "5", "4", "3", "2"]
    m = [C.memoria(32, int(b)) / 8192 for b in bits]
    a.semilogx(m, [100 * R48["qat"][b] for b in bits], "s-", ms=3, color=G1, label="784-32-10, QAT (cap. 53)")
    for x, y, b in zip(m, [100 * R48["qat"][b] for b in bits], bits):
        a.annotate(f"{b} b", (x, y), xytext=(-4, 4), textcoords="offset points", fontsize=7)
    mb = [C.memoria(int(n), 1) / 8192 for n in R]
    a.semilogx(mb, [100 * d["prec"] for d in R.values()], "o-", ms=3, color="k", label="binaria 784-N₁-10")
    for x, y, n in zip(mb, [100 * d["prec"] for d in R.values()], R):
        a.annotate(f"N₁ = {n}", (x, y), xytext=(3, -8), textcoords="offset points", fontsize=7)
    a.set_xlabel("memoria de pesos (KiB)")
    a.set_ylabel("precisión en MNIST (%)")
    a.set_ylim(88, 98)
    a.legend(loc="lower right")
    a.set_xticks([3, 6, 12, 25], ["3", "6", "12", "25"])
    a.xaxis.set_minor_formatter(plt.NullFormatter())
    guardar(fig, "memoria")


# ---------------------------------------------------------------- coste en la FPGA
@grafica
def arbol():
    fig, (a, b) = panel(2)
    M = C.medidas()
    ns = M["ns"]
    a.loglog(ns, [C.arbol(n) for n in ns], color="k", label="2n − L − 2 (celdas)")
    for fam, mk in (("ice40", "o"), ("ecp5", "s")):
        a.loglog(ns, [M["popcount_arbol"][fam][str(n)]["lut"] for n in ns], mk, ms=3, color=G1,
                 mfc="white" if fam == "ecp5" else G1, label=f"LUT4 medidas, {fam}")
    a.set_xlabel("n (bits)")
    a.set_ylabel("celdas o LUT")
    a.legend(loc="upper left")
    for fam, mk in (("ice40", "o"), ("ecp5", "s"), ("xilinx", "^")):
        b.semilogx(ns, [M["popcount_arbol"][fam][str(n)]["lut"] / n for n in ns], mk + "-", ms=3,
                   color="k" if fam != "ecp5" else G1, lw=0.6, label=fam)
    b.axhline(2, color=G2, ls="--", lw=0.6)
    b.set_ylim(0, 8.5)
    b.set_xlabel("n (bits)")
    b.set_ylabel("LUT por bit")
    b.legend(loc="upper center", ncol=3)
    for x in (a, b):
        x.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    guardar(fig, "arbol")


@grafica
def mac():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    M = C.medidas()
    fams = ["ice40", "ecp5", "xilinx"]
    x = np.arange(len(fams))
    m8 = [M["mac8"][f]["16"]["lut"] / 16 for f in fams]
    pb = [M["popcount_arbol"][f]["16"]["lut"] / 16 for f in fams]
    a.bar(x - 0.2, m8, 0.38, color=G2, ec="k", lw=0.5, label="producto de 8 × 8 bits y suma")
    a.bar(x + 0.2, pb, 0.38, color="k", label="XNOR y popcount")
    for xi, v in zip(x, m8):
        a.text(xi - 0.2, v + 1, f"{v:.0f}", ha="center", fontsize=7)
    for xi, v in zip(x, pb):
        a.text(xi + 0.2, v + 1, f"{v:.1f}".replace(".", ","), ha="center", fontsize=7)
    a.set_xticks(x, ["iCE40 (LUT4)", "ECP5 (LUT4)", "AMD (LUT6)"])
    a.set_ylabel("LUT por término (n = 16)")
    a.legend(loc="upper right")
    guardar(fig, "mac", comas_x=False)


@grafica
def ciclos():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    ps = np.array([1, 2, 4, 8, 16, 32])
    a.loglog(ps, [C.ciclos_53a(p) for p in ps], "s-", ms=3, color=G1, label="53a: 8 bits, 1 MAC por carril")
    c50 = [C.BNN.ciclos(p=int(p)) for p in ps]
    a.loglog(ps, c50, "o-", ms=3, color="k", label="56a: S = 16 bits por carril")
    a.plot([8], [C.BNN.ciclos()], "o", ms=6, mfc="none", color="k")
    a.plot([8], [C.ciclos_53a(8)], "s", ms=6, mfc="none", color=G1)
    a.set_xlabel("carriles en paralelo P")
    a.set_ylabel("ciclos por imagen")
    a.legend(loc="upper right")
    for x in (a.xaxis, a.yaxis):
        x.set_major_formatter(plt.FuncFormatter(coma))
    guardar(fig, "ciclos")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or GRAFICAS:
        GRAFICAS[nombre]()
        print("png/56-g-" + nombre.replace("_", "-") + ".png")
