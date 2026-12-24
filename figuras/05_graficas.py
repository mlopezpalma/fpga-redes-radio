"""Gráficas pequeñas del capítulo 5: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de los modelos
de hdl/05a-fsm, hdl/05b-fifo-sincrona y hdl/05c-fifo-asincrona, a través de calculos/cap05.py.
Salida: png/05-g-<nombre>.png.   Uso: python figuras/05_graficas.py [nombre ...]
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

from calculos import cap05 as C  # noqa: E402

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


def guardar(fig, nombre, comas=True):
    for a in fig.axes:
        a.spines[["top", "right"]].set_visible(False)
        if comas and a.get_xscale() == "linear":
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if comas and a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"05-g-{nombre}.png", dpi=300)
    plt.close(fig)


BITS = [int(c) for c in "0101101101110110"]


@grafica
def fsm():
    est, mo, me = C.FSM.detector(BITS)
    n = np.arange(len(BITS))
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.6, 1]})
    a.step(n, est, where="post", color="k", label="estado s[n]")
    for k, x in enumerate(BITS):
        a.text(k + 0.5, 4.55, str(x), ha="center", fontsize=7)
    a.text(-0.3, 4.55, "x:", ha="right", fontsize=7)
    a.set_ylim(-0.3, 5)
    a.set_yticks(range(5))
    a.set_xticks(range(0, 16, 3))
    a.set_xlabel("ciclo n")
    a.set_ylabel("prefijo reconocido")
    b.step(n, np.array(me) + 1.4, where="post", color="k")
    b.step(n, mo, where="post", color=G1)
    b.text(len(n) - 0.2, 1.6, "Mealy", fontsize=7, ha="right")
    b.text(len(n) - 0.2, 0.2, "Moore", fontsize=7, ha="right", color=G1)
    b.set_yticks([])
    b.set_xticks(range(0, 16, 3))
    b.set_xlabel("ciclo n")
    guardar(fig, "fsm")


@grafica
def bits():
    S = np.arange(2, 65)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.step(S, np.ceil(np.log2(S)), where="post", color="k", label="binario o Gray: ⌈log₂ S⌉")
    a.plot(S, S, color=G1, label="one-hot: S")
    a.plot([5, 5], [3, 5], "o", ms=3, color="k")
    a.annotate("detector, S = 5", (5, 3), (12, 2.2), fontsize=7, arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.set_yscale("log", base=2)
    a.set_yticks([1, 2, 4, 8, 16, 32, 64])
    a.yaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    a.set_xlabel("número de estados S")
    a.set_ylabel("biestables")
    a.legend(loc="upper left")
    guardar(fig, "bits")


@grafica
def niveles():
    n = np.arange(1, 41)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for K, c in ((4, "k"), (6, G1)):
        a.step(n, [C.niveles(int(v), K) for v in n], where="post", color=c, label=f"LUT de {K} entradas")
    a.axvline(C.entradas_siguiente(32, "binario"), color=G2, ls=":", lw=0.7)
    a.text(C.entradas_siguiente(32, "binario") + 0.5, 2.6, "binario, S = 32", fontsize=7)
    a.axvline(3, color=G2, ls="--", lw=0.7)
    a.text(2.6, 2.6, "one-hot", fontsize=7, ha="right")
    a.set_ylim(0.8, 3.3)
    a.set_xlabel("entradas n de la función de estado siguiente")
    a.set_ylabel("niveles de LUT")
    a.set_yticks([1, 2, 3])
    a.legend(loc="lower right")
    guardar(fig, "niveles")


@grafica
def gray():
    n = 4
    b = np.arange(16)
    fig, (a, c) = panel(2)
    for ax, val, tit in ((a, b, "binario"), (c, C.gray(b), "Gray")):
        m = np.array([[(v >> i) & 1 for v in val] for i in range(n - 1, -1, -1)])
        ax.imshow(m, cmap="Greys", aspect="auto", vmin=0, vmax=1.6, interpolation="nearest")
        ax.set_yticks(range(n))
        ax.set_yticklabels([f"bit {i}" for i in range(n - 1, -1, -1)])
        ax.set_xticks([0, 4, 8, 12, 15])
        ax.set_xlabel("cuenta b")
        ax.set_title(tit, fontsize=7)
    guardar(fig, "gray", comas=False)


@grafica
def conmutaciones():
    n = 5
    b = np.arange(1 << n)
    cb = [bin(v ^ ((v + 1) % 32)).count("1") for v in b]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.bar(b, cb, color=G2, edgecolor="k", lw=0.3, label="binario")
    a.step(b, np.ones_like(b), where="mid", color="k", label="Gray (siempre 1)")
    a.axhline(2 * (1 - 2 ** -n), color="k", ls=":", lw=0.8, label="media binario 2(1 − 2⁻⁵)")
    a.set_xlabel("cuenta b (paso b → b + 1)")
    a.set_ylabel("bits que cambian")
    a.legend(loc="upper left", ncol=3, fontsize=7)
    a.set_ylim(0, 6.8)
    guardar(fig, "conmutaciones")


@grafica
def muestreo():
    n = 5
    b = np.arange(31)
    eb = [C.error_muestreo_binario(int(v), n) for v in b]
    eg = [C.error_muestreo_gray(int(v), n) for v in b]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.bar(b, eb, color=G2, edgecolor="k", lw=0.3, label="binario: 2ᵗ − 1")
    a.plot(b, eg, "s", ms=2.5, color="k", label="Gray: 0")
    a.set_xlabel("cuenta b que cambia a b + 1 mientras se muestrea")
    a.set_ylabel("peor error (cuentas)")
    a.legend(loc="upper left")
    guardar(fig, "muestreo")


@grafica
def ocupacion():
    AW = 2
    ent = [(1, 0, 0)] * 6 + [(1, k, 1) for k in range(6)] + [(0, 0, 1)] * 6 + [(1, 0, 0)] * 3 + [(0, 0, 1)] * 4
    f = C.SINC.FifoSincrona(AW)
    pe, pl, oc = [0], [0], [0]
    for e in ent:
        f.flanco(*e)
        pe.append(f.pe)
        pl.append(f.pl)
        oc.append(f.ocupacion())
    n = np.arange(len(pe))
    fig, (a, b) = panel(2)
    a.step(n, pe, where="post", color="k", label="pe")
    a.step(n, pl, where="post", color=G1, ls="--", label="pl")
    a.set_yticks(range(8))
    a.set_ylim(-0.3, 10)
    a.set_xlabel("ciclo")
    a.set_ylabel("puntero (3 bits)")
    a.legend(loc="upper center", ncol=2)
    b.step(n, oc, where="post", color="k")
    b.axhline(4, color=G2, lw=0.7)
    b.text(0.5, 4.15, "llena (D = 4)", fontsize=7)
    b.set_ylim(-0.3, 5)
    b.set_xlabel("ciclo")
    b.set_ylabel("(pe − pl) mod 8")
    guardar(fig, "ocupacion")


@grafica
def lleno_gray():
    r = np.arange(8)
    fig, (a, c) = panel(2)
    for ax, val, tit in ((a, C.gray(r), "g(pl)"), (c, C.gray((r + 4) % 8), "g(pl + 4)")):
        m = np.array([[(v >> i) & 1 for v in val] for i in (2, 1, 0)])
        ax.imshow(m, cmap="Greys", aspect="auto", vmin=0, vmax=1.6, interpolation="nearest")
        for i in range(3):
            for k in range(8):
                ax.text(k, i, str(m[i, k]), ha="center", va="center", fontsize=7)
        ax.set_yticks(range(3))
        ax.set_yticklabels(["bit 2", "bit 1", "bit 0"])
        ax.set_xticks(r)
        ax.set_xlabel("pl")
        ax.set_title(tit, fontsize=7)
    guardar(fig, "lleno-gray", comas=False)


@grafica
def integral():
    t = np.linspace(0, 200, 2001)
    le = np.where(t < 64, 1.0, 0.0)
    ll = np.where((t > 4) & (t < 4 + 64 / 0.6 * 0.6 / 0.6), 0.6, 0.0)
    ll = np.where((t > 4), 0.6, 0.0)
    N = np.maximum(np.cumsum((le - ll) * (t[1] - t[0])), 0)
    ll = np.where(N > 0, ll, np.minimum(ll, le))
    N = np.cumsum((le - ll) * (t[1] - t[0]))
    fig, (a, b) = panel(2)
    a.plot(t, le, color="k", label="λₑ (escritura)")
    a.plot(t, ll, color=G1, ls="--", label="λₗ (lectura)")
    a.fill_between(t, ll, le, where=le > ll, color=G2, alpha=0.7, lw=0)
    a.fill_between(t, le, ll, where=ll > le, color="0.88", lw=0, hatch="////", edgecolor=G1)
    a.set_xlabel("t (ciclos de escritura)")
    a.set_ylabel("palabras por ciclo")
    a.set_ylim(0, 1.35)
    a.legend(loc="upper right", fontsize=7)
    b.plot(t, N, color="k")
    k = int(np.argmax(N))
    b.plot(t[k], N[k], "o", ms=3, color="k")
    b.text(t[k] + 5, N[k], f"máximo {coma(round(N[k], 1))}", fontsize=7, va="center")
    b.set_xlabel("t (ciclos de escritura)")
    b.set_ylabel("ocupación N(t)")
    guardar(fig, "integral")


@grafica
def rafaga():
    B, ratio = 64, 0.6
    _, nmax, serie = C.rafaga(B, ratio)
    t = np.array([s[0] for s in serie])
    oc = np.array([s[1] for s in serie])
    sel = t < 2 * B / ratio + 40
    fig, (a, b) = panel(2)
    a.step(t[sel], oc[sel], where="post", color="k")
    a.axhline(B * (1 - ratio), color=G1, ls=":", lw=0.8)
    a.text(t[sel][-1], B * (1 - ratio) - 3.5, "B(1 − r)", fontsize=7, ha="right", color=G1)
    a.axhline(nmax, color=G1, lw=0.6)
    a.text(t[sel][-1], nmax + 1, f"modelo: {nmax}", fontsize=7, ha="right")
    a.set_ylim(0, 36)
    a.set_xlabel("t (ciclos de escritura)")
    a.set_ylabel("ocupación")
    Bs = np.array([8, 16, 32, 64, 96, 128])
    med = [C.rafaga(int(x), ratio, AW=8)[1] for x in Bs]
    lat = C.latencia_vacia(1 / ratio) + 1
    b.plot(Bs, Bs * (1 - ratio) + lat, color="k", label="ecuación")
    b.plot(Bs, med, "o", ms=3, color="k", mfc="white", label="modelo")
    b.set_xlabel("ráfaga B (palabras)")
    b.set_ylabel("ocupación máxima")
    b.legend(loc="upper left")
    guardar(fig, "rafaga")


@grafica
def lazo():
    D = [2, 4, 8, 16, 32]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    eta = [C.caudal(int(math.log2(d)), 1.0) for d in D]
    a.plot(D, eta, "o-", ms=3, color="k", label="modelo de 05c, relojes iguales")
    L = 4 / C.caudal(2, 1.0)
    dd = np.linspace(1, 32, 300)
    a.plot(dd, np.minimum(1, dd / L), color=G1, ls="--", label=f"min(1, D/{coma(round(L, 2))})")
    a.set_xscale("log", base=2)
    a.set_xticks(D)
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    a.set_xlabel("profundidad D")
    a.set_ylabel("caudal (palabras/ciclo)")
    a.set_ylim(0, 1.1)
    a.legend(loc="lower right")
    guardar(fig, "lazo", comas=False)


@grafica
def equilibrio():
    p, q = 0.45, 0.5
    oc = C.ocupacion_aleatoria(p, q)
    k = np.arange(0, 45)
    med = np.bincount(oc, minlength=60)[:45] / len(oc)
    teo = C.cola_teorica(p, q, 400)[:45]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogy(k, np.where(med > 0, med, np.nan), "o", ms=2.5, color="k", mfc="white", label="modelo de 05b, 4·10⁵ ciclos")
    a.semilogy(k, teo, color=G1, label=f"π₁ ρᵏ⁻¹, ρ = {C.coma(C.rho(p, q), 3)}")
    a.set_xlabel("ocupación k")
    a.set_ylabel("probabilidad πₖ")
    a.legend(loc="upper right")
    guardar(fig, "equilibrio")


@grafica
def profundidad():
    r = np.linspace(0.3, 0.98, 300)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for eps, c, ls in ((1e-6, "k", "-"), (1e-9, G1, "--")):
        a.plot(r, np.log(eps) / np.log(r), color=c, ls=ls, label=f"ε = 10⁻{int(-math.log10(eps))}")
    a.axvline(C.rho(0.45, 0.5), color=G2, ls=":", lw=0.7)
    a.text(C.rho(0.45, 0.5) - 0.01, 600, "p = 0,45; q = 0,5", fontsize=7, ha="right")
    a.set_yscale("log")
    a.set_xlabel("ρ")
    a.set_ylabel("profundidad D")
    a.legend(loc="upper left")
    guardar(fig, "profundidad")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or GRAFICAS:
        GRAFICAS[nombre]()
