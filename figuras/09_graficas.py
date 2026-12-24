"""Gráficas pequeñas del capítulo 9: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen del modelo
de hdl/09a-arbitro (calculos/cap09.py) y de la evidencia del banco y de la verificación formal.
Salida: png/09-g-<nombre>.png.   Uso: python figuras/09_graficas.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap09 as C  # noqa: E402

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
    fig.savefig(PNG / f"09-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def deteccion():
    fig, (a, b) = panel(2)
    n = np.logspace(0, 5, 300)
    for p, ls in ((0.1, "-"), (0.01, "--"), (0.001, ":")):
        a.plot(n, 1 - (1 - p) ** n, "k", ls=ls, label=f"p = {coma(p)}")
    a.set_xscale("log")
    a.set_xlabel("pruebas n")
    a.set_ylabel("P(detectado)")
    a.legend(loc="lower right", fontsize=7)
    p = 0.01
    nn = np.linspace(0, 400, 200)
    b.plot(nn, 1 - (1 - p) ** nn, "k", label="exacta")
    b.plot(nn, 1 - np.exp(-nn * p), color=G1, ls="--", label="1 − e⁻ⁿᵖ")
    b.plot(nn, nn * p, color=G2, ls=":", label="np (cota)")
    b.set_ylim(0, 1.05)
    b.set_xlabel("pruebas n (p = 0,01)")
    b.legend(loc="lower right")
    guardar(fig, "deteccion")


@grafica
def tres():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    p = np.logspace(-6, -0.05, 200)
    a.loglog(p, np.log(0.05) / np.log(1 - p), "k", label="exacta, c = 95 %")
    a.loglog(p, 3 / p, color=G1, ls="--", label="3/p")
    a.loglog(p, np.log(0.37) / np.log(1 - p), color=G2, ls=":", label="c = 63 %: 1/p")
    for m, (pm, _) in C.p_mutantes().items():
        if pm < 0.5:
            a.plot(pm, np.log(0.05) / np.log(1 - pm), "o", ms=3, color="k")
            a.annotate(m, (pm, np.log(0.05) / np.log(1 - pm)), xytext=(4, 2), textcoords="offset points")
    a.set_xlabel("probabilidad de detectar en una prueba, p")
    a.set_ylabel("pruebas necesarias")
    a.legend(loc="lower left")
    guardar(fig, "tres")


@grafica
def secuencia():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    k = np.arange(1, 9)
    for q, ls, et in ((1 / 2, "-", "q = 1/2 (un bit)"), (1 / 4, "--", "q = 1/4"), (1 / 16, ":", "q = 1/16 (4 bits)")):
        a.semilogy(k, C.p_secuencia(q ** k, k), "k", ls=ls, marker="o", ms=2.5, label=et)
    pm4 = C.p_mutantes()["m4"][0]
    k4 = int(C.r_k_m4())
    a.semilogy([k4], [C.p_secuencia(C.rho_m4(), k4)], "o", ms=4, color="k", mfc="white")
    a.semilogy([k4], [pm4], "s", ms=4, color="k", mfc="white")
    a.annotate("m4: teoría (○) y Monte Carlo (□)", (k4, pm4), xytext=(10, -2), textcoords="offset points",
               va="top")
    a.set_xlabel("ciclos k de la secuencia que dispara el fallo")
    a.set_ylabel("p por prueba de 16 ciclos")
    a.set_ylim(1e-9, 2)
    a.legend(loc="lower left")
    guardar(fig, "secuencia")


@grafica
def coleccionista():
    fig, (a, b) = panel(2)
    rng = np.random.default_rng(5)
    Ms = np.array([2, 4, 8, 16, 32, 64, 128])
    med = []
    for M in Ms:
        t = []
        for _ in range(300):
            visto, n = set(), 0
            while len(visto) < M:
                visto.add(int(rng.integers(M)))
                n += 1
            t.append(n)
        med.append(np.mean(t))
    mm = np.arange(1, 140)
    a.plot(mm, [C.coleccionista(int(m)) for m in mm], "k", label="$M\\,H_M$")
    a.plot(mm, mm * (np.log(mm) + C.GAMMA) + 0.5, color=G1, ls="--", label="M(ln M + γ) + ½")
    a.plot(Ms, med, "o", ms=3, mfc="white", color="k", label="sorteo (300 veces)")
    a.set_xlabel("casillas M")
    a.set_ylabel("muestras hasta llenar")
    a.legend(loc="lower right")
    M = 64
    n = np.arange(0, 700)
    c = 1 - (1 - 1 / M) ** n
    b.plot(n, c, "k")
    b.axvline(C.coleccionista(M), color=G2, ls=":")
    b.text(C.coleccionista(M) + 10, 0.3, "E[T₆₄]", fontsize=7)
    b.set_xlabel("muestras n (M = 64)")
    b.set_ylabel("fracción cubierta")
    guardar(fig, "coleccionista")


@grafica
def cobertura():
    cob = C.evidencia("09a-cobertura")
    fig, (a, b) = panel(2)
    for ax, g, M in ((a, "cruce", 64), (b, "espera", 16)):
        serie = np.array(cob["uniforme"][g])
        n = np.arange(1, len(serie) + 1)
        ax.plot(n, serie, "k", lw=0.8, label="medida (banco)")
        ax.plot(n, 1 - (1 - 1 / M) ** n, color=G1, ls="--", label="casillas iguales")
        pi = C.frecuencias_casillas(0.5)[g]
        ax.plot(n, C.cobertura_esperada(pi, n), color=G2, ls=":", lw=1.2, label="con π medidas")
        ax.set_xscale("log")
        ax.set_xlabel("ciclos")
        ax.set_title(f"{g} ({M} casillas)", fontsize=7)
    a.set_ylabel("fracción cubierta")
    b.legend(loc="lower right", fontsize=7)
    guardar(fig, "cobertura")


@grafica
def espacio():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    d = np.arange(1, 31)
    vel = float(C.cifras_vel())
    a.semilogy(d, 2.0 ** (5 * d), "k", label="secuencias 2⁵ᵈ (4 req + rst)")
    a.semilogy(d, vel * 3600 / d, color=G1, ls="--", label="las que simula cocotb en 1 h")
    a.semilogy(d, vel * 365.25 * 86400 / d, color=G2, ls=":", label="… en 1 año")
    a.set_xlabel("profundidad d (ciclos)")
    a.set_ylabel("número de secuencias")
    a.legend(loc="upper left")
    guardar(fig, "espacio")


@grafica
def induccion():
    fo = C.evidencia("09a-formal")
    fig, axs = panel(2)
    for ax, clave, tit in ((axs[0], "induccion_sin_invariante", "sin la aserción ptr < N"),
                           (axs[1], "induccion", "con la aserción ptr < N")):
        for c, est in fo[clave].items():
            n, k = map(int, c.split(","))
            ax.plot(k, n, "o" if est == "PASS" else "x", ms=4 if est == "PASS" else 3.5, color="k",
                    mfc="k" if est == "PASS" else "none")
        ax.plot([2.5, 7.5], [1.5, 6.5], color=G1, ls="--", lw=0.7)
        ax.set_xlabel("profundidad k")
        ax.set_title(tit, fontsize=7)
        ax.set_xticks(range(2, 9))
        ax.set_yticks(range(2, 7))
    axs[0].set_ylabel("peticionarios N")
    guardar(fig, "induccion")


@grafica
def equidad():
    cob = C.evidencia("09a-cobertura")
    fig, (a, b) = panel(2)
    for ax, est, tit in ((a, "uniforme", "cada petición activa el 50 %"),
                         (b, "carga_alta", "cada petición activa el 90 %")):
        h = np.array(cob[est]["histograma_espera"], float)
        ax.bar(range(len(h)), h / h.sum(), color="0.6", edgecolor="k", lw=0.5)
        ax.axvline(C.N - 0.5, color="k", ls="--", lw=0.8)
        ax.set_xticks(range(len(h)))
        ax.set_xticklabels([str(i) for i in range(len(h) - 1)] + ["≥ N"])
        ax.categorias = True
        ax.set_xlabel("flancos de espera al ser servido")
        ax.set_title(tit, fontsize=7)
    a.set_ylabel("fracción de servicios")
    b.text(C.N - 0.4, 0.4, "cota N − 1", fontsize=7)
    guardar(fig, "equidad")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or GRAFICAS:
        GRAFICAS[nombre]()
