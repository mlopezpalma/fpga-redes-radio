"""Gráficas pequeñas del capítulo 52: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap52.py, del modelo de hdl/52a-sistolico y de los ciclos medidos en el banco.
Salida: png/52-g-<nombre>.png.   Uso: python figuras/52_graficas.py [nombre ...]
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

from calculos import cap52 as C  # noqa: E402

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
        if not a.axison:
            continue
        a.spines[["top", "right"]].set_visible(False)
        if a.get_xscale() == "linear":
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"52-g-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- paralelismo
@grafica
def ciclos():
    P = np.arange(1, 65)
    fig, (a, b) = panel(2)
    u = [C.utilizacion(100, 1, 1, pm=p) for p in P]
    a.step(P, u, where="mid", color="k")
    a.plot([10, 16], [C.utilizacion(100, 1, 1, pm=10), C.utilizacion(100, 1, 1, pm=16)], "o", ms=3, color="k")
    a.annotate("P = 16: 7 pasadas", (16, C.utilizacion(100, 1, 1, pm=16)), xytext=(24, 0.62),
               arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.set_xlabel("MAC en paralelo $P_m$ (M = 100)")
    a.set_ylabel("utilización U")
    a.set_ylim(0.45, 1.05)
    t = [C.ciclos_capa(100, 1, 1, pm=p) for p in P]
    b.step(P, t, where="mid", color="k", label="⌈M/P⌉")
    b.plot(P, 100 / P, ls=":", color=G1, label="M/P")
    b.set_yscale("log")
    b.set_xlabel("$P_m$")
    b.set_ylabel("ciclos por entrada")
    b.legend()
    guardar(fig, "ciclos")


@grafica
def acumulador():
    K = np.arange(1, 1025)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.step(K, [C.M.bits_acumulador(8, k) if k > 1 else 16 for k in K], where="post", color="k",
           label="2W + ⌈log₂ K⌉, W = 8")
    a.plot(K, 15 + np.log2(K) + 1, ls=":", color=G1, label="16 + log₂ K, sin redondear")
    for k in (16, 256, 784):
        a.plot(k, C.M.bits_acumulador(8, k), "o", ms=3, color="k")
        a.annotate(f"K = {k}", (k, C.M.bits_acumulador(8, k)), xytext=(4, -9), textcoords="offset points")
    a.axhline(24, color=G2, lw=0.6)
    a.text(2, 24.3, "ACC = 24 en 52a", color=G1)
    a.set_xscale("log", base=2)
    a.set_xlabel("productos sumados K")
    a.set_ylabel("bits del acumulador")
    a.legend(loc="lower right")
    guardar(fig, "acumulador")


# ---------------------------------------------------------------- array sistólico
@grafica
def sesgo():
    N, K = 4, 4
    fig, ejes = plt.subplots(1, 3, figsize=(4.6, 1.8))
    for a, t in zip(ejes, (1, 3, 6)):
        for i in range(N):
            for j in range(N):
                k = t - i - j
                activo = 0 <= k < K
                a.add_patch(plt.Rectangle((j, N - 1 - i), 0.9, 0.9, fc="0.75" if activo else "white",
                                          ec="k", lw=0.6))
                if activo:
                    a.text(j + 0.45, N - 1 - i + 0.45, f"k={k}", ha="center", va="center", fontsize=7)
        a.set_xlim(-0.1, N)
        a.set_ylim(-0.1, N)
        a.set_aspect("equal")
        a.axis("off")
        a.text(N / 2, N + 0.15, f"ciclo t = {t}", ha="center", fontsize=7)
        a.set_ylim(-0.1, N + 0.7)
    fig.text(0.5, 0.02, "PE (i, j): fila i hacia abajo, columna j a la derecha; gris = hace la MAC k = t − i − j",
             ha="center", fontsize=7)
    fig.tight_layout(pad=0.3, rect=(0, 0.08, 1, 1))
    fig.savefig(PNG / "52-g-sesgo.png", dpi=300)
    plt.close(fig)


@grafica
def latencia():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    k = np.arange(0, 42)
    for N, m in ((4, "o"), (8, "s")):
        c = C.ciclos_medidos(N)
        a.plot(k, C.M.latencia(N, k), color="k" if N == 4 else G1, label=f"K + 2(N − 1) + 2, N = {N}")
        a.plot(c["K"], c["latencia"], m, ms=3.5, mfc="white", color="k", label=f"medida en el banco, N = {N}")
    a.set_xlabel("productos sumados K")
    a.set_ylabel("latencia (ciclos)")
    a.legend(loc="upper left", ncol=2, fontsize=7)
    a.set_ylim(0, 75)
    guardar(fig, "latencia")


@grafica
def ocupacion():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    K = np.logspace(0, 3.3, 300)
    for N, ls in ((4, "-"), (8, "--"), (16, "-.")):
        a.plot(K, C.ocupacion_os(N, K), ls=ls, color="k", label=f"N = {N}")
    for N, m in ((4, "o"), (8, "s")):
        f = C.flujo_medido(N)
        a.plot(sum(f["K"]), sum(f["K"]) / f["ciclos"], m, ms=4, mfc="white", color="k")
        a.annotate(f"flujo medido, N = {N}", (sum(f["K"]), sum(f["K"]) / f["ciclos"]),
                   xytext=(1.3, 0.92 - 0.1 * (N == 8)), fontsize=7,
                   arrowprops={"arrowstyle": "-", "lw": 0.4, "color": "0.5"})
    a.set_xscale("log")
    a.set_xlabel("ΣK: ciclos de entrada seguidos")
    a.set_ylabel("ocupación U")
    a.legend(loc="lower right")
    guardar(fig, "ocupacion")


@grafica
def ws():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    B = np.logspace(0, 4, 300)
    for N, ls in ((4, "-"), (32, "--"), (256, "-.")):
        a.plot(B, C.ocupacion_ws(N, B), ls=ls, color="k", label=f"N = {N}")
        a.plot(3 * N - 2, 0.5, "o", ms=3, color="k")
    a.set_xscale("log")
    a.set_xlabel("vectores B con los mismos pesos")
    a.set_ylabel("ocupación $U_{ws}$")
    a.text(1.2, 0.55, "punto: B = 3N − 2,\nmitad de ocupación", fontsize=7)
    a.legend(loc="lower right")
    guardar(fig, "ws")


@grafica
def reuso():
    N = np.arange(1, 65)
    fig, (a, b) = panel(2)
    a.plot(N, 2 * N ** 2, color="k", label="operaciones por ciclo, 2N²")
    a.plot(N, 2 * N, ls="--", color="k", label="bytes que entran, 2N")
    a.set_yscale("log")
    a.set_xlabel("lado del array N")
    a.legend(fontsize=7, loc="upper left")
    b.plot(N, N, color="k")
    for n in (4, 35):
        b.plot(n, n, "o", ms=3, color="k")
        b.annotate(f"N = {n}", (n, n), xytext=(6, -2), textcoords="offset points")
    b.axhline(C.PI_K26 / C.BETA_K26, color=G2, lw=0.6)
    b.text(1, C.PI_K26 / C.BETA_K26 + 2, "codo del K26", color=G1)
    b.set_xlabel("N")
    b.set_ylabel("intensidad en el array (op/B)")
    guardar(fig, "reuso")


# ---------------------------------------------------------------- intensidad
@grafica
def i_densa():
    B = np.logspace(0, 4, 300)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(B, C.i_densa(128, 784, B), color="k", label="M = 128, K = 784")
    lim = 2 * 128 * 784 / (784 + 128)
    a.axhline(lim, color=G2, lw=0.6)
    a.text(1.2, lim * 1.2, "límite 2MK/(M + K)", color=G1)
    a.axhline(C.PI_K26 / C.BETA_K26, color=G1, ls=":", lw=0.7)
    a.text(1.2, C.PI_K26 / C.BETA_K26 * 0.55, "codo del K26", color=G1)
    for b in (1, 64):
        a.plot(b, C.i_densa(128, 784, b), "o", ms=3, color="k")
        a.annotate(f"B = {b}", (b, C.i_densa(128, 784, b)), xytext=(6, -3), textcoords="offset points")
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_xlabel("lote B (vectores por pasada de pesos)")
    a.set_ylabel("I (op/B)")
    a.legend(loc="lower right")
    guardar(fig, "i-densa")


@grafica
def i_conv():
    Cn = np.array([1, 2, 4, 8, 16, 32, 64, 128, 256, 512])
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for k, H, ls in ((3, 56, "-"), (3, 14, "--"), (1, 56, "-.")):
        a.plot(Cn, [C.i_conv(H, H, c, c, k) for c in Cn], ls=ls, color="k", marker=".", ms=3,
               label=f"k = {k}, {H} × {H}")
    a.axhline(C.PI_K26 / C.BETA_K26, color=G1, ls=":", lw=0.7)
    a.text(1.1, C.PI_K26 / C.BETA_K26 * 1.15, "codo del K26", color=G1)
    a.set_xscale("log", base=2)
    a.set_yscale("log")
    a.set_xlabel("canales de entrada = de salida C")
    a.set_ylabel("I (op/B)")
    a.legend(loc="lower right")
    guardar(fig, "i-conv")


# ---------------------------------------------------------------- techo
def _techo(a, pi, beta, nombre, ls="-"):
    I = np.logspace(-0.5, 3.2, 300)
    a.plot(I, C.roofline(I, pi, beta) / 1e9, ls=ls, color="k", label=nombre)


@grafica
def t_capa():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    _techo(a, C.PI_K26, C.BETA_K26, "K26: DDR4 y 1248 DSP")
    try:
        _techo(a, C.pi_ecp5(), C.BETA_ECP5, "ECP5-25 y su SDRAM", ls="--")
    except (FileNotFoundError, KeyError, TypeError):
        pass
    for (nom, (ops, Q)), m in zip(C.capas().items(), "osD^"):
        I = ops / Q
        a.plot(I, float(C.roofline(I, C.PI_K26, C.BETA_K26)) / 1e9, m, ms=3.5, mfc="white", color="k",
               label=nom)
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_xlabel("intensidad I (op/B)")
    a.set_ylabel("10⁹ op/s alcanzables")
    a.legend(fontsize=7, loc="lower right", ncol=2)
    guardar(fig, "t-capa")


@grafica
def pico_array():
    N = np.arange(1, 49)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(N, np.minimum(2 * N ** 2, 2 * C.K26_DSP) * C.F_KRIA / 1e9, color="k",
           label="K26 a 300 MHz (techo: 1248 DSP)")
    try:
        fe = C.f_ecp5()
        a.plot(N, np.minimum(2 * N ** 2, 2 * C.ECP5_MULT) * fe / 1e9, ls="--", color="k",
               label=f"ECP5-25 a {fe / 1e6:.0f} MHz (techo: 28 DSP)".replace(".", ","))
    except (FileNotFoundError, KeyError, TypeError):
        pass
    a.axvline(4, color=G2, lw=0.6)
    a.text(4.5, 2, "52a: N = 4", color=G1)
    a.set_yscale("log")
    a.set_xlabel("lado del array N")
    a.set_ylabel("cómputo (10⁹ op/s)")
    a.legend(loc="lower right")
    guardar(fig, "pico-array")


@grafica
def tiling():
    T = np.logspace(0, 3, 300)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(T, T, ls=":", color=G1, label="I = T")
    for n, ls in ((256, "--"), (4096, "-")):
        a.plot(T[T <= n], C.i_tile(n, T[T <= n]), ls=ls, color="k", label=f"n = {n}")
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_xlabel("lado del bloque T")
    a.set_ylabel("I (op/B)")
    a.legend(loc="upper left")
    guardar(fig, "tiling")


@grafica
def t_min():
    fig, (a, b) = panel(2)
    T = np.logspace(0, 3, 300)
    casos = [(a, "K26", C.PI_K26 / C.BETA_K26, int(C.cifras()["t_max_k26"]))]
    try:
        casos.append((b, "ECP5-25", C.pi_ecp5() / C.BETA_ECP5, int(C.cifras()["t_max_ecp5"])))
    except (FileNotFoundError, KeyError, TypeError):
        b.axis("off")
    for ax, nom, codo, tmax in casos:
        ax.plot(T, C.i_tile(4096, T), color="k")
        ax.axhline(codo, color=G1, ls=":", lw=0.7)
        ax.axvspan(codo, tmax, color="0.88")
        ax.axvline(tmax, color=G1, lw=0.7)
        ax.text(1.3, codo * 1.6, f"codo {codo:.0f} op/B".replace(".", ","), color=G1)
        ax.text(tmax * 0.9, 1.5, f"T máx. = {tmax}", ha="right", color=G1)
        ax.set_xscale("log")
        ax.set_yscale("log")
        ax.set_xlabel("T")
        ax.set_title(nom, fontsize=7)
    a.set_ylabel("I del bloque (op/B)")
    guardar(fig, "t-min")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre]()
