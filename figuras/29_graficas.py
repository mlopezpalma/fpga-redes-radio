"""Gráficas pequeñas del capítulo 29: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de los
modelos (calculos/cap29.py importa los de hdl/29a-cic, hdl/29b-polifasico y las soluciones 29-e9 y 29-e10).
Salida: png/29-g-<nombre>.png.   Uso: python figuras/29_graficas.py [nombre ...]
"""
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.ticker import ScalarFormatter  # noqa: E402

from calculos import cap29 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2, G3 = "0.45", "0.7", "0.85"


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
        for eje, escala in ((a.xaxis, a.get_xscale()), (a.yaxis, a.get_yscale())):
            if escala == "linear" and isinstance(eje.get_major_formatter(), ScalarFormatter):
                eje.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"29-g-{nombre}.png", dpi=300)
    plt.close(fig)


def tri(f, ancho):
    """Espectro triangular de una señal de banda ancho (ciclos por muestra), periódico de periodo 1."""
    f = (np.asarray(f) + 0.5) % 1 - 0.5
    return np.clip(1 - np.abs(f) / ancho, 0, None)


# ---------------------------------------------------------------- diezmado y expansión
@grafica
def diezmado():
    f = np.linspace(-0.5, 0.5, 1001)
    fig, (a, b) = panel(2)
    a.plot(f, tri(f, 0.35), "k")
    a.axvspan(-0.25, 0.25, color=G3, lw=0)
    a.set_xlabel("f (ciclos por muestra de x)")
    a.set_ylabel("|X(f)|")
    a.text(0, 1.05, "banda que cabe tras D = 2", ha="center")
    a.set_ylim(0, 1.25)
    D = 2
    copias = [tri((f - k) / D, 0.35) / D for k in range(D)]
    for k, cp in enumerate(copias):
        b.plot(f, cp, color="k" if k == 0 else G1, ls="-" if k == 0 else "--",
               label="k = 0" if k == 0 else "k = 1 (plegada)")
    b.fill_between(f, np.minimum(*copias), color=G2, lw=0, label="solape")
    b.set_xlabel("f (ciclos por muestra de x_d)")
    b.set_ylabel("|X_d(f)|")
    b.legend(loc="upper right", fontsize=7)
    b.set_ylim(0, 0.75)
    guardar(fig, "diezmado")


@grafica
def expansion():
    L = 3
    n = np.arange(8)
    x = np.cos(2 * np.pi * 0.08 * n)
    xu = np.zeros(L * len(n))
    xu[::L] = x
    fig, (a, b) = panel(2)
    m = np.arange(len(xu))
    a.vlines(m, 0, xu, color=G1, lw=0.7)
    a.plot(m[::L], xu[::L], "o", ms=2.5, color="k", label="x[n]")
    a.plot(m[xu == 0], xu[xu == 0], "o", ms=2.5, mfc="white", mec=G1, label="ceros")
    a.set_xlabel("m (tasa alta)")
    a.set_ylabel("x_u[m]")
    a.legend(loc="lower left", fontsize=7)
    f = np.linspace(-0.5, 0.5, 1001)
    b.plot(f, tri(f * L, 0.25), "k")
    for k in (-1, 1):
        b.fill_between(f, tri(f * L, 0.25) * (np.abs(f - k / L) < 0.5 / L), color=G2, lw=0)
    b.text(1 / L, 1.05, "imagen", ha="center")
    b.text(-1 / L, 1.05, "imagen", ha="center")
    b.set_xlabel("f (ciclos por muestra de x_u)")
    b.set_ylabel("|X_u(f)| = |X(fL)|")
    b.set_ylim(0, 1.25)
    guardar(fig, "expansion")


# ---------------------------------------------------------------- CIC
@grafica
def impulso():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for n, gris in zip(range(1, 5), ("k", G1, G2, "0.2")):
        h = np.array(C.CIC.respuesta_impulso(8, n, 1), dtype=float)
        a.plot(np.arange(len(h)), h / h.max(), marker="o", ms=2, color=gris, lw=0.7,
               ls=["-", "--", "-.", ":"][n - 1], label=f"N = {n}")
    a.set_xlabel("k (muestras de entrada)")
    a.set_ylabel("h[k] / máximo")
    a.legend(loc="upper right")
    guardar(fig, "impulso")


@grafica
def noble():
    rng = np.random.default_rng(24)
    x = rng.integers(-100, 100, 64)
    R, M = 4, 2
    # peine a la tasa alta (retardo RM) y después diezmado, frente a diezmado y peine de retardo M
    ya = (x - np.concatenate([np.zeros(R * M, int), x[:-R * M]]))[::R]
    xd = x[::R]
    yb = xd - np.concatenate([np.zeros(M, int), xd[:-M]])
    fig, (a, b) = panel(2)
    m = np.arange(len(ya))
    a.vlines(m, 0, ya, color=G2, lw=2.5, label="peine a fs, luego ↓R")
    a.plot(m, yb, "k.", ms=4, label="↓R, luego peine a fs/R")
    a.set_xlabel("m (muestras de salida)")
    a.set_ylabel("salida")
    a.set_ylim(a.get_ylim()[0], a.get_ylim()[1] * 1.9)
    a.legend(loc="upper left", fontsize=7)
    b.plot(m, ya - yb, "k.", ms=3)
    b.set_ylim(-1, 1)
    b.set_xlabel("m")
    b.set_ylabel("diferencia")
    guardar(fig, "noble")


@grafica
def respuesta():
    f = np.linspace(1e-4, 0.5, 2000)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for n, gris, ls in ((1, G1, "--"), (4, "k", "-")):
        a.plot(f, 20 * np.log10(C.h_cic(f, 8, n) + 1e-12), color=gris, ls=ls, label=f"N = {n}")
    for k in range(1, 5):
        a.axvline(k / 8, color=G2, lw=0.5, ls=":")
    a.text(1 / 8, 3, "1/(RM)", ha="center")
    a.set_ylim(-120, 8)
    a.set_xlabel("f (ciclos por muestra de entrada), R = 8, M = 1")
    a.set_ylabel("|H|/G (dB)")
    a.legend(loc="upper right")
    guardar(fig, "respuesta")


@grafica
def caida():
    nu = np.linspace(0, 0.5, 200)
    exacta = [C.caida_db(v) for v in nu]
    aprox = [C.caida_aprox_db(v) for v in nu]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(nu, exacta, "k", label="exacta, |H|/G")
    a.plot(nu, aprox, color=G1, ls="--", label="Taylor de 2.º orden")
    a.plot([0.2], [C.caida_db(0.2)], "ko", ms=3)
    a.annotate(C.cifras_rapidas["caida_02"], (0.2, C.caida_db(0.2)), xytext=(0.23, -1.0))
    a.set_xlabel("ν (ciclos por muestra de salida), R = 16, N = 4")
    a.set_ylabel("caída (dB)")
    a.legend(loc="lower left")
    guardar(fig, "caida")


@grafica
def rechazo():
    nub = np.linspace(0.02, 0.48, 60)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for n, gris in zip((1, 3, 5), ("k", G1, "0.25")):
        a.plot(nub, C.rechazo_aprox_db(nub, n), color=gris, lw=0.8, label=f"N = {n}: 20·N·log((1−ν)/ν)")
        pts = nub[::6]
        a.plot(pts, [C.rechazo_db(v, 16, n) for v in pts], "o", ms=2.5, mfc="white", mec=gris)
    a.set_xlabel("ancho de la banda útil ν_b (ciclos por muestra de salida)")
    a.set_ylabel("rechazo (dB)")
    a.set_ylim(0, 160)
    a.legend(loc="upper right", fontsize=7)
    guardar(fig, "rechazo")


@grafica
def bits():
    r = np.arange(2, 129)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for n, gris, ls in ((3, G1, "--"), (4, "k", "-"), (5, "0.25", "-.")):
        a.step(r, [C.bits_crecen(v, n) for v in r], where="post", color=gris, ls=ls, label=f"N = {n}, exacto")
        a.plot(r, [C.bits_crecen(v, n, exacto=False) for v in r], color=gris, lw=0.4, ls=":")
    a.plot([16], [32], "ko", ms=3)
    a.annotate("29a: B = 32", (16, 32), xytext=(25, 26))
    a.set_xscale("log", base=2)
    a.set_xlabel("R (M = 1, B_in = 16); punteado: N·clog2(RM) del HDL")
    a.set_ylabel("B (bits)")
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "bits")


@grafica
def modular():
    rng = random.Random(3)
    xs = [rng.randrange(-3, 8) for _ in range(64)]          # 4 bits, media positiva: el integrador crece
    R, N, b = 4, 2, 8                                        # B = 4 + 2·2 = 8
    ig1, ig2, tr1, tr2 = 0, 0, 0, 0
    env, verd = [], []
    for x in xs:
        ig2, ig1 = C.CIC.envuelve(ig2 + ig1, b), C.CIC.envuelve(ig1 + x, b)
        tr2, tr1 = tr2 + tr1, tr1 + x
        env.append(ig2)
        verd.append(tr2)
    ys = C.CIC.cic(xs, R, N, 1, 4, 8)
    ex = C.CIC.cic_exacto([0] + xs, R, N, 1)
    fig, (a, b_) = panel(2)
    a.plot(verd, color=G1, ls="--", label="sin límite (se sale)")
    a.plot(env, "k", label="registro de 8 bits")
    a.set_ylim(-140, 330)
    a.set_xlabel("n")
    a.set_ylabel("segundo integrador")
    a.legend(loc="upper right", fontsize=7)
    m = np.arange(len(ys))
    b_.vlines(m, 0, ex, color=G2, lw=2.5, label="exacta")
    b_.plot(m, ys, "k.", ms=4, label="con vueltas")
    b_.set_xlabel("m (salida)")
    b_.set_ylabel("y[m]")
    b_.set_ylim(b_.get_ylim()[0], b_.get_ylim()[1] * 1.5)
    b_.legend(loc="upper left", fontsize=7, ncol=2)
    guardar(fig, "modular")


@grafica
def f2():
    n = C.CIC.N
    v = [C.CIC.f2_etapa(j) for j in range(1, 2 * n + 1)]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    j = np.arange(1, 2 * n + 1)
    a.bar(j, np.log2(v) / 2, color=[G1] * n + [G2] * n, edgecolor="k", lw=0.5)
    for jj, vv in zip(j, v):
        a.text(jj, np.log2(vv) / 2 + 0.3, coma(round(np.log2(vv) / 2, 1)), ha="center")
    a.set_xticks(j, [f"I{k}" for k in range(1, n + 1)] + [f"C{k}" for k in range(1, n + 1)])
    a.set_ylabel("log₂ F_j")
    a.set_xlabel("etapa (integradores I, peines C), R = 16, N = 4")
    a.set_ylim(0, 16)
    guardar(fig, "f2")


@grafica
def poda():
    p = C.PODA.PODA
    n = C.CIC.N
    b = C.CIC.bits()
    j = np.arange(1, 2 * n + 2)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.bar(j, [b - v for v in p], color="k", width=0.6, label="bits que se guardan")
    a.bar(j, p, bottom=[b - v for v in p], color=G3, edgecolor=G1, lw=0.5, width=0.6, label="bits podados B_j")
    for jj, v in zip(j, p):
        a.text(jj, b + 0.6, str(v), ha="center")
    a.set_xticks(j, [f"I{k}" for k in range(1, n + 1)] + [f"C{k}" for k in range(1, n + 1)] + ["sal."])
    a.set_ylim(0, 40)
    a.set_ylabel("bits (de B = 32)")
    a.legend(loc="upper right", fontsize=7, ncol=2)
    guardar(fig, "poda")


@grafica
def compensador():
    f = np.linspace(0, 0.5, 600)
    hc = C.respuesta_fir(C.POLI.COEF, f)
    hcic = C.h_cic(f / 16)
    fig, (a, b) = panel(2)
    a.plot(f, 20 * np.log10(hcic), color=G1, ls="--", label="CIC")
    a.plot(f, 20 * np.log10(hc + 1e-9), color=G1, label="compensador")
    a.plot(f, 20 * np.log10(hc * hcic + 1e-9), "k", label="producto")
    a.axvspan(0, 0.2, color=G3, lw=0)
    a.set_xlim(0, 0.3)
    a.set_ylim(-6, 4)
    a.set_xlabel("f (ciclos por muestra de fs/R)")
    a.set_ylabel("dB")
    a.legend(loc="lower left", fontsize=7)
    b.plot(f, 20 * np.log10(hc * hcic + 1e-9), "k")
    b.axvspan(0.3, 0.5, color=G3, lw=0)
    b.set_ylim(-110, 5)
    b.set_xlabel("f (ciclos por muestra de fs/R)")
    b.set_ylabel("cadena (dB)")
    guardar(fig, "compensador")


# ---------------------------------------------------------------- polifásico
@grafica
def fases():
    c = np.array(C.POLI.COEF) / 2 ** 17
    n = np.arange(len(c))
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.6, 1]})
    for p, gris, mk in ((0, "k", "o"), (1, G1, "s")):
        sel = n % 2 == p
        a.vlines(n[sel], 0, c[sel], color=gris, lw=0.7)
        a.plot(n[sel], c[sel], mk, ms=2.5, color=gris, label=f"E_{p}: n = 2k + {p}")
    a.set_xlabel("n (toma de h)")
    a.set_ylabel("h[n]")
    a.legend(loc="upper left", fontsize=7)
    f = np.linspace(0, 0.5, 300)
    for p, gris, ls in ((0, "k", "-"), (1, G1, "--")):
        e = C.respuesta_fir(C.POLI.COEF[p::2], f)
        b.plot(f, e, color=gris, ls=ls, label=f"|E_{p}|")
    b.set_xlabel("f (de la tasa baja)")
    b.set_ylabel("módulo")
    b.legend(loc="lower left", fontsize=7)
    guardar(fig, "fases")


@grafica
def bloque():
    D, K = 2, 4
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for i in range(2 * D * 2):
        p = D - 1 - (i % D)
        for k in range(K):
            a.text(i, k, f"h{k * D + p}", ha="center", va="center", fontsize=7,
                   color="k" if p == 0 else G1)
        if i % D == D - 1:
            a.axvline(i + 0.5, color=G2, lw=0.6)
            a.text(i, -0.9, "sale y", ha="center", fontsize=7)
    a.set_xlim(-0.6, 2 * D * 2 - 0.4)
    a.set_ylim(-1.2, K - 0.4)
    a.set_yticks(range(K), [f"mult. {k}" for k in range(K)])
    a.set_xticks(range(2 * D * 2), [f"x[{i}]" for i in range(2 * D * 2)])
    a.invert_yaxis()
    a.set_xlabel("muestra de entrada (un ciclo cada una), D = 2, K = 4")
    a.spines[["left", "bottom"]].set_visible(False)
    a.tick_params(length=0)
    guardar(fig, "bloque")


@grafica
def interpolador():
    L = 2
    from scipy.signal import firwin
    h = firwin(16, 0.5) * L
    n = np.arange(12)
    x = np.sin(2 * np.pi * 0.06 * n)
    xu = np.zeros(L * len(x))
    xu[::L] = x
    y = np.convolve(xu, h)[:len(xu)]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    m = np.arange(len(y))
    for p, gris, mk in ((0, "k", "o"), (1, G1, "s")):
        sel = m % L == p
        a.vlines(m[sel], 0, y[sel], color=gris, lw=0.6)
        a.plot(m[sel], y[sel], mk, ms=2.5, color=gris, label=f"fase p = {p}: subfiltro E_{p}")
    a.set_xlabel("m = nL + p (tasa alta, L = 2)")
    a.set_ylabel("y[m]")
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "interpolador")


@grafica
def cic_interp():
    xs = [0] * 3 + [20000] * 9
    ys = C.INTERP.cic_int(xs)
    R = C.INTERP.R
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.step(np.arange(len(xs)) * R, xs, where="post", color=G1, ls="--", label="x (tasa baja), retenida")
    a.plot(np.arange(len(ys)), ys, "k.", ms=2.5, label="y del modelo de 29-e10 (R = 8, N = 3)")
    a.set_xlabel("m (tasa alta)")
    a.set_ylabel("valor")
    a.legend(loc="lower right", fontsize=7)
    guardar(fig, "cic-interp")


if __name__ == "__main__":
    C.cifras_rapidas = {"caida_02": C.db(C.caida_db(0.2), 2)}
    for nombre in sys.argv[1:] or GRAFICAS:
        GRAFICAS[nombre]()
        print("png/29-g-" + nombre.replace("_", "-") + ".png")
