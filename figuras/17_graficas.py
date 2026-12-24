"""Gráficas pequeñas del capítulo 17: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Las fórmulas y los datos del
experimento salen de calculos/cap17.py (que lee ia/resultados.json).
Salida: png/17-g-<nombre>.png.   Uso: python figuras/17_graficas.py [nombre ...]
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

from calculos import cap17 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
MARCAS = {"qwen2.5-7b": "o", "llama3.1-8b": "s"}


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
    fig.savefig(PNG / f"17-g-{nombre}.png", dpi=300)
    plt.close(fig)


def binom_media(f, n, p):
    """E[f(c)] con c ~ Binomial(n, p), exacta."""
    return sum(math.comb(n, c) * p ** c * (1 - p) ** (n - c) * f(c) for c in range(n + 1))


# ---------------------------------------------------------------- pass@k
@grafica
def passk():
    n = 3
    fig, (a, b) = panel(2)
    ancho = 0.25
    for j, k in enumerate((1, 2, 3)):
        v = [C.pass_k(n, c, k) for c in range(n + 1)]
        a.bar(np.arange(n + 1) + (j - 1) * ancho, v, ancho, color=["0.15", G1, G2][j], label=f"k = {k}")
    a.set_xticks(range(n + 1))
    a.set_xlabel("c (muestras que pasan de n = 3)")
    a.set_ylabel("estimación de pass@k")
    a.legend(loc="upper left")
    p = np.linspace(0, 1, 101)
    k = 2
    verdad = 1 - (1 - p) ** k
    sesgo0 = [binom_media(lambda c: C.pass_k(n, c, k), n, x) for x in p]
    ingenuo = [binom_media(lambda c: 1 - (1 - c / n) ** k, n, x) for x in p]
    b.plot(p, verdad, color="k", label="verdadero 1 − (1 − p)²")
    b.plot(p[::6], np.array(sesgo0)[::6], "o", ms=2.5, color="k", mfc="white", label="media del estimador")
    b.plot(p, ingenuo, ls="--", color=G1, label="media de 1 − (1 − c/n)²")
    b.set_xlabel("p = pass@1")
    b.set_ylabel("pass@2 (n = 3)")
    b.legend(loc="lower right")
    guardar(fig, "passk")


@grafica
def sesgo():
    n, k = 3, 2
    p = np.linspace(0, 1, 101)
    fig, (a, b) = panel(2)
    ingenuo = np.array([binom_media(lambda c: 1 - (1 - c / n) ** k, n, x) for x in p])
    a.plot(p, ingenuo - (1 - (1 - p) ** k), color="k", label="n = 3")
    for nn, ls in ((10, "--"), (30, ":")):
        v = np.array([binom_media(lambda c: 1 - (1 - c / nn) ** k, nn, x) for x in p])
        a.plot(p, v - (1 - (1 - p) ** k), ls=ls, color=G1, label=f"n = {nn}")
    a.axhline(0, color=G2, lw=0.6)
    a.set_xlabel("p")
    a.set_ylabel("sesgo del estimador ingenuo")
    a.legend(loc="lower right")
    rng = np.random.default_rng(17)
    ps = np.array([0.1, 0.3, 0.5, 0.7])
    medias = []
    for x in ps:
        c = rng.binomial(n, x, 20000)
        medias.append(np.mean([C.pass_k(n, int(ci), k) for ci in c]))
    b.plot(p, 1 - (1 - p) ** k, color="k", label="(1 − p)² complementado")
    b.plot(ps, medias, "s", ms=3, color="k", mfc="white", label="Monte Carlo, 20 000")
    b.set_xlabel("p")
    b.set_ylabel("E[1 − C(n−c,k)/C(n,k)]")
    b.legend(loc="lower right")
    guardar(fig, "sesgo")


# ---------------------------------------------------------------- Wilson
@grafica
def wilson():
    N = 50
    x = np.arange(0, 21)
    wi = np.array([C.wilson(int(v), N) for v in x])
    wa = np.array([C.wald(int(v), N) for v in x])
    fig, (a, b) = panel(2)
    a.fill_between(x / N * 100, wi[:, 0] * 100, wi[:, 1] * 100, color="0.85", label="Wilson")
    a.plot(x / N * 100, wa[:, 0] * 100, ls="--", color="k", lw=0.7, label="normal (Wald)")
    a.plot(x / N * 100, wa[:, 1] * 100, ls="--", color="k", lw=0.7)
    a.plot(x / N * 100, x / N * 100, color=G1, lw=0.6)
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlabel("x/N medido (%), N = 50")
    a.set_ylabel("intervalo del 95 % (%)")
    a.legend(loc="upper left")
    # cobertura real de los dos intervalos con N = 50
    ps = np.linspace(0.005, 0.4, 80)

    def cobertura(f, p):
        return sum(math.comb(N, k) * p ** k * (1 - p) ** (N - k) for k in range(N + 1)
                   if f(k, N)[0] <= p <= f(k, N)[1])
    b.plot(ps * 100, [cobertura(C.wilson, p) * 100 for p in ps], color="k", label="Wilson")
    b.plot(ps * 100, [cobertura(C.wald, p) * 100 for p in ps], ls="--", color=G1, label="Wald")
    b.axhline(95, color=G2, lw=0.6)
    b.set_ylim(40, 100)
    b.set_xlabel("p verdadero (%)")
    b.set_ylabel("cobertura real (%)")
    b.legend(loc="lower right")
    guardar(fig, "wilson")


@grafica
def cero():
    N = np.arange(5, 201)
    z = C.Z95
    fig, (a, b) = panel(2)
    a.plot(N, z * z / (N + z * z) * 100, color="k", label="Wilson, x = 0")
    a.plot(N, 3 / N * 100, ls="--", color=G1, label="regla del tres, 3/N")
    a.set_yscale("log")
    a.set_xlabel("N (ensayos sin ningún acierto)")
    a.set_ylabel("cota superior de p (%)")
    a.legend(loc="upper right")
    for x, ls in ((0, "-"), (1, "--"), (3, ":")):
        b.plot(N, [C.wilson(x, int(n))[1] * 100 for n in N], ls=ls, color="k" if x == 0 else G1, label=f"x = {x}")
    b.set_xlabel("N")
    b.set_ylabel("límite superior (%)")
    b.set_ylim(0, 60)
    b.legend(loc="upper right")
    guardar(fig, "cero")


# ---------------------------------------------------------------- intentos
def compila_acum(modelo):
    """Fracción de ejecuciones que han compilado en alguno de los r primeros intentos, r = 1…R."""
    ej = C.de(modelo)
    return [C.compila_hasta(ej, r) for r in range(1, C.R + 1)]


@grafica
def independiente():
    r = np.arange(1, 11)
    fig, (a, b) = panel(2)
    for p, ls in ((0.05, ":"), (0.2, "--"), (0.5, "-")):
        a.plot(r, C.independiente(p, r) * 100, ls=ls, color="k", marker=".", ms=3, label=f"p = {coma(p)}")
    a.set_xlabel("intentos r")
    a.set_ylabel("P(éxito en r) (%)")
    a.legend(loc="center right")
    rr = np.arange(1, C.R + 1)
    for m in C.MODELOS:
        if not C.de(m):
            continue
        med = np.array(compila_acum(m)) * 100
        b.plot(rr, med, MARCAS[m], ms=3, color="k", mfc="white" if m.startswith("llama") else "k",
               label=C.NOMBRE[m])
        b.plot(rr, C.independiente(med[0] / 100, rr) * 100, ls="--", color=G1, lw=0.7)
    b.plot([], [], ls="--", color=G1, label="independientes")
    b.set_xticks(rr)
    b.set_xlabel("intentos r")
    b.set_ylabel("han compilado (%)")
    b.set_ylim(0, 60)
    b.legend(loc="upper left")
    guardar(fig, "independiente")


@grafica
def reparacion():
    rr = np.arange(1, C.R + 1)
    fig, (a, b) = panel(2)
    p = 0.2
    for q, ls in ((0.05, ":"), (0.2, "--"), (0.5, "-")):
        a.plot(np.arange(1, 9), [C.reparacion(p, q, r) * 100 for r in range(1, 9)], ls=ls, color="k",
               marker=".", ms=3, label=f"q = {coma(q)}")
    a.set_xlabel("intentos r (p = 0,2)")
    a.set_ylabel("P(éxito en r) (%)")
    a.legend(loc="center right")
    for m in C.MODELOS:
        ej = C.de(m)
        if not ej:
            continue
        med = np.array(compila_acum(m)) * 100
        qc = C.q_compila(ej)[0]
        b.plot(rr, med, MARCAS[m], ms=3, color="k", mfc="white" if m.startswith("llama") else "k",
               label=C.NOMBRE[m])
        b.plot(rr, [C.reparacion(med[0] / 100, qc, r) * 100 for r in rr], color=G1, lw=0.7)
    b.plot([], [], color=G1, label="p y q medidos")
    b.set_xticks(rr)
    b.set_xlabel("intentos r")
    b.set_ylabel("han compilado (%)")
    b.set_ylim(0, 60)
    b.legend(loc="upper left")
    guardar(fig, "reparacion")


@grafica
def coste():
    fig, (a, b) = panel(2)
    q = np.linspace(0.01, 1, 100)
    for R, ls in ((2, ":"), (4, "--"), (8, "-")):
        a.plot(q, [C.intentos_esperados(0.1, x, R) for x in q], ls=ls, color="k", label=f"R = {R}")
    a.set_xlabel("q (p = 0,1)")
    a.set_ylabel("intentos esperados E[N]")
    a.legend(loc="upper right")
    for R, ls in ((2, ":"), (4, "--"), (8, "-")):
        v = [C.intentos_esperados(0.1, x, R) / C.reparacion(0.1, x, R) for x in q]
        b.plot(q, v, ls=ls, color="k", label=f"R = {R}")
    b.set_yscale("log")
    b.set_xlabel("q (p = 0,1)")
    b.set_ylabel("intentos por diseño bueno")
    b.legend(loc="upper right")
    guardar(fig, "coste")



# ---------------------------------------------------------------- 17a
def _modelo17():
    import importlib.util
    spec = importlib.util.spec_from_file_location("modelo_17a", C.REPO / "hdl/17a-media-exp/modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


@grafica
def respuesta():
    M = _modelo17()
    fig, ax = plt.subplots(figsize=(4.6, 1.8))
    n = np.arange(0, 80)
    for K, ls in ((2, ":"), (4, "-"), (6, "--")):
        y = M.respuesta_escalon(len(n), x=1000, K=K)
        ax.step(n, y, where="post", ls=ls, color="k", lw=0.8, label=f"K = {K}")
        ax.plot(n, 1000 * (1 - (1 - 2.0 ** -K) ** (n + 1)), color=G2, lw=0.6)
    ax.plot([], [], color=G2, lw=0.6, label="ecuación")
    ax.set_xlabel("muestras desde el escalón")
    ax.set_ylabel("y")
    ax.legend(loc="lower right", ncol=2)
    guardar(fig, "respuesta")


def _ema(xs, W=16, K=4, G=4, bits_dif=None):
    acc, ys, difs = 0, [], []
    for x in xs:
        d = (x << G) - acc
        if bits_dif:
            m = 1 << bits_dif
            d = (d + m // 2) % m - m // 2          # desborda como un registro de bits_dif bits
        difs.append(d)
        acc = acc + (d >> K)
        m = 1 << (W + G)
        acc = (acc + m // 2) % m - m // 2          # acc de W+G bits
        ys.append((acc + (1 << (G - 1))) >> G)
    return np.array(ys), np.array(difs)


@grafica
def rango():
    W, G = 16, 4
    MAX, MIN = (1 << (W - 1)) - 1, -(1 << (W - 1))
    xs = [MAX] * 120 + [MIN] * 120
    y, d = _ema(xs)
    y2, _ = _ema(xs, bits_dif=W + G)
    n = np.arange(len(xs))
    fig, (a, b) = panel(2)
    a.plot(n, d / 2 ** (W + G), color="k", label="x·2ᴳ − acc")
    for lim, ls, et in ((1 / 2, "--", "W+G bits"), (1, ":", "W+G+1 bits")):
        a.axhline(lim, ls=ls, color=G1, lw=0.7, label=et)
        a.axhline(-lim, ls=ls, color=G1, lw=0.7)
    a.set_xlabel("muestra (MAX y luego MIN)")
    a.set_ylabel("diferencia / 2ᵂ⁺ᴳ")
    a.set_ylim(-1.1, 1.5)
    a.legend(loc="upper right", fontsize=7, ncol=1)
    b.plot(n, y / 2 ** (W - 1), color="k", label="W+G+1 bits")
    b.plot(n, y2 / 2 ** (W - 1), ls="--", color=G1, label="W+G bits")
    b.set_xlabel("muestra")
    b.set_ylabel("y / 2ᵂ⁻¹")
    b.legend(loc="lower left", fontsize=7)
    guardar(fig, "rango")

if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
