"""Figuras grandes del capítulo 5: diagramas de estados, arquitectura de la FIFO asíncrona, diagramas de tiempos de
las trazas del banco (evidencia/trazas/05*.json) y las curvas de ráfagas, caudal y cola de los modelos.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/05-<nombre>.png.
Uso: python figuras/05_figuras.py [nombre ...]
"""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import matplotlib  # noqa: E402
import matplotlib.ticker  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.patches import Circle, FancyArrowPatch, FancyBboxPatch  # noqa: E402

from calculos import cap05 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
TRAZAS = Path(__file__).resolve().parents[1] / "evidencia" / "trazas"
FIG = {}
G1, G2 = "0.45", "0.75"


def figura(f):
    FIG[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre, comas=True):
    for a in fig.axes:
        if a.axison:
            a.spines[["top", "right"]].set_visible(False)
            if comas and a.get_xscale() == "linear":
                a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
            if comas and a.get_yscale() == "linear":
                a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.4)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"05-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- diagramas de estados
def arco(a, p0, p1, texto, curva=0.0, r=0.32, dy=0.0, dx=0.0):
    v = np.subtract(p1, p0)
    u = v / np.linalg.norm(v)
    a.add_patch(FancyArrowPatch(tuple(np.add(p0, u * r)), tuple(np.subtract(p1, u * r)),
                                connectionstyle=f"arc3,rad={curva}", arrowstyle="-|>", mutation_scale=7,
                                lw=0.6, color="k"))
    m = np.add(p0, p1) / 2
    n = np.array([-u[1], u[0]])
    pos = m - n * curva * np.linalg.norm(v) * 0.5 + np.array([dx, dy])
    a.text(*pos, texto, ha="center", va="center", fontsize=7, bbox={"fc": "white", "ec": "none", "pad": 0.3})


def lazo_propio(a, p, texto, arriba=True):
    s = 1 if arriba else -1
    a.add_patch(FancyArrowPatch((p[0] - 0.18, p[1] + s * 0.27), (p[0] + 0.18, p[1] + s * 0.27),
                                connectionstyle=f"arc3,rad={-1.6 * s}", arrowstyle="-|>", mutation_scale=7,
                                lw=0.6, color="k"))
    a.text(p[0], p[1] + s * 0.78, texto, ha="center", va="center", fontsize=7)


def estado(a, p, nombre, sal=None, gris="white"):
    a.add_patch(Circle(p, 0.32, fc=gris, ec="k", lw=0.8))
    a.text(p[0], p[1] + (0.07 if sal else 0), nombre, ha="center", va="center", fontsize=7.5)
    if sal is not None:
        a.text(p[0], p[1] - 0.14, sal, ha="center", va="center", fontsize=7)


@figura
def diagrama_estados():
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.2, 3.6))
    nombres = ["—", "1", "10", "101", "1011"]
    P = [(k * 1.6, 0) for k in range(5)]
    for k, (p, n) in enumerate(zip(P, nombres)):
        estado(a, p, n, f"y={int(k == 4)}", gris=G2 if k == 4 else "white")
    arco(a, P[0], P[1], "1")
    arco(a, P[1], P[2], "0")
    arco(a, P[2], P[3], "1")
    arco(a, P[3], P[4], "1")
    arco(a, P[2], P[0], "0", curva=0.3)
    arco(a, P[3], P[2], "0", curva=0.5)
    arco(a, P[4], P[1], "1", curva=0.33)
    arco(a, P[4], P[2], "0", curva=-0.35)
    lazo_propio(a, P[0], "0", arriba=False)
    lazo_propio(a, P[1], "1", arriba=False)
    a.set_title("Moore: la salida es del estado (cinco estados)", fontsize=7.5)
    Q = [(k * 1.6 + 0.8, 0) for k in range(4)]
    for p, n in zip(Q, nombres):
        estado(b, p, n)
    arco(b, Q[0], Q[1], "1/0")
    arco(b, Q[1], Q[2], "0/0")
    arco(b, Q[2], Q[3], "1/0")
    arco(b, Q[2], Q[0], "0/0", curva=0.3)
    arco(b, Q[3], Q[2], "0/0", curva=0.5)
    arco(b, Q[3], Q[1], "1/1", curva=-0.35)
    lazo_propio(b, Q[0], "0/0", arriba=False)
    lazo_propio(b, Q[1], "1/0", arriba=False)
    b.set_title("Mealy: la salida es de la transición, x/y (cuatro estados)", fontsize=7.5)
    for ax in (a, b):
        ax.set_xlim(-0.6, 7.0)
        ax.set_ylim(-1.35, 1.2)
        ax.set_aspect("equal")
        ax.axis("off")
    guardar(fig, "diagrama-estados")


# ---------------------------------------------------------------- arquitectura de la FIFO asíncrona
def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08", fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1, texto=None, dx=0, dy=0.05, va="bottom"):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "-|>", "lw": 0.6, "mutation_scale": 7,
                                                   "color": "k"})
    if texto:
        a.text((x0 + x1) / 2 + dx, (y0 + y1) / 2 + dy, texto, ha="center", va=va, fontsize=7)


@figura
def arquitectura_fifo():
    fig, a = plt.subplots(figsize=(5.3, 3.0))
    a.add_patch(plt.Rectangle((0, 0.1), 2.9, 4.2, fc="0.95", ec=G1, lw=0.5, ls="--"))
    a.add_patch(plt.Rectangle((7.1, 0.1), 2.9, 4.2, fc="0.95", ec=G1, lw=0.5, ls="--"))
    a.text(1.45, 4.08, "dominio wclk", ha="center", fontsize=7)
    a.text(8.55, 4.08, "dominio rclk", ha="center", fontsize=7)
    caja(a, 4.1, 2.9, 1.8, 1.1, "memoria 2ᴬᵂ × W\n(BRAM de\ndoble puerto\ny dos relojes)", gris=G2)
    caja(a, 0.3, 3.0, 1.6, 0.8, "be ← be + e\n(binario)")
    caja(a, 0.2, 1.8, 2.1, 0.7, "ge = b ⊕ (b ≫ 1)")
    caja(a, 0.3, 0.3, 2.3, 0.9, "llena ← ge_s =\ngl2 con 2 bits altos\ninvertidos")
    caja(a, 8.1, 3.0, 1.6, 0.8, "bl ← bl + l\n(binario)")
    caja(a, 7.7, 0.4, 2.1, 0.7, "gl = b ⊕ (b ≫ 1)")
    caja(a, 7.4, 1.75, 2.3, 0.8, "vacia ← gl_s = ge2")
    for x, n in ((3.7, "ge1"), (5.4, "ge2")):
        caja(a, x, 1.85, 0.9, 0.6, n)
    for x, n in ((5.4, "gl1"), (3.7, "gl2")):
        caja(a, x, 0.45, 0.9, 0.6, n)
    flecha(a, 1.1, 3.0, 1.1, 2.52)
    flecha(a, 1.9, 3.55, 4.1, 3.55, "dirección,\ndin", dx=0.5)
    flecha(a, 8.1, 3.55, 5.9, 3.55, "dirección", dx=-0.5)
    flecha(a, 5.9, 3.1, 7.3, 3.1, "dout", dx=-0.1, dy=-0.05, va="top")
    flecha(a, 2.3, 2.15, 3.7, 2.15, "ge\n(Gray)", dx=0.3)
    flecha(a, 4.6, 2.15, 5.4, 2.15)
    flecha(a, 6.3, 2.15, 7.4, 2.15)
    flecha(a, 7.7, 0.75, 6.3, 0.75, "gl\n(Gray)", dx=-0.3)
    flecha(a, 5.4, 0.75, 4.6, 0.75)
    flecha(a, 3.7, 0.75, 2.6, 0.75)
    flecha(a, 8.9, 1.1, 8.9, 1.75)
    a.text(5.0, 1.45, "dos biestables por sentido", ha="center", fontsize=7)
    a.set_xlim(-0.1, 10.1)
    a.set_ylim(0, 4.4)
    a.axis("off")
    guardar(fig, "arquitectura-fifo")


# ---------------------------------------------------------------- diagramas de tiempos
def cronograma(nombre, d, filas, t, paso, desde, hasta, etiqueta, reloj=None, ancho_min=1.5):
    """Diagrama de tiempos desde una traza: bits como escalones, buses con su valor en hexadecimal.
    reloj: periodo para dibujar un reloj sintético (las trazas por ciclo no guardan clk)."""
    filas = list(filas)
    fig, a = plt.subplots(figsize=(5.2, 0.25 + 0.34 * (len(filas) + (reloj is not None))))
    y = 0
    sel = slice(desde, hasta)
    tt = t[sel]
    for nombre_s, tipo in reversed(filas):
        v = d["datos"][nombre_s][sel]
        if tipo == "bit":
            xs = list(tt) + [tt[-1] + paso]
            a.step(xs, [y + 0.8 * (b or 0) for b in v] + [y + 0.8 * (v[-1] or 0)], where="post", color="k", lw=0.7)
        else:
            k0 = 0
            for k in range(1, len(v) + 1):
                if k == len(v) or v[k] != v[k0]:
                    x0, x1 = tt[k0], tt[k - 1] + paso
                    e = min(0.2 * paso, 0.4)
                    a.fill([x0 + e / 2, x0 + e, x1 - e, x1 + e / 2, x1 - e, x0 + e],
                           [y + .4, y + .8, y + .8, y + .4, y, y], fc="0.92", ec="k", lw=0.5)
                    if x1 - x0 >= ancho_min * paso:
                        a.text((x0 + x1) / 2, y + .4, "X" if v[k0] is None else f"{v[k0]:x}",
                               ha="center", va="center", fontsize=7)
                    k0 = k
        a.text(tt[0] - 0.4 * paso, y + 0.4, nombre_s, ha="right", va="center", fontsize=7)
        y += 1.3
    if reloj:
        xs, ys = [], []
        for k in np.arange(tt[0], tt[-1] + paso, reloj):
            xs += [k, k, k + reloj / 2, k + reloj / 2]
            ys += [y, y + 0.8, y + 0.8, y]
        a.plot(xs, ys, "k", lw=0.6)
        a.text(tt[0] - 0.4 * paso, y + 0.4, "clk", ha="right", va="center", fontsize=7)
        y += 1.3
    a.set_xlim(tt[0] - 0.3 * paso, tt[-1] + 1.3 * paso)
    a.set_ylim(-0.3, y)
    a.set_yticks([])
    for sp in ("left", "right", "top"):
        a.spines[sp].set_visible(False)
    a.set_xlabel(etiqueta)
    if paso == 1:
        a.xaxis.set_major_locator(matplotlib.ticker.MaxNLocator(integer=True))
    guardar(fig, nombre)


def traza(nombre):
    return json.loads((TRAZAS / f"{nombre}.json").read_text(encoding="utf-8"))


@figura
def ondas_fsm():
    d = traza("05a-fsm-detector")
    n = len(d["datos"]["x"])
    cronograma("ondas-fsm", d, [("rst", "bit"), ("x", "bit"), ("estado", "bus"), ("mealy", "bit"), ("moore", "bit")],
               np.arange(n), 1, 0, n, "ciclo de reloj (muestras tras cada flanco)", reloj=1, ancho_min=0.9)


@figura
def ondas_fifo():
    d = traza("05b-fifo-sincrona")
    n = len(d["datos"]["esc"])
    cronograma("ondas-fifo", d, [("esc", "bit"), ("din", "bus"), ("lee", "bit"), ("valido", "bit"), ("dout", "bus"),
                                 ("vacia", "bit"), ("ocupacion", "bus")],
               np.arange(n), 1, 0, n, "ciclo de reloj (muestras tras cada flanco)", reloj=1, ancho_min=0.9)


@figura
def ondas_fifo_asincrona():
    d = traza("05c-fifo-asincrona")
    n = len(d["datos"]["wclk"])
    cronograma("ondas-fifo-asincrona", d, [("wclk", "bit"), ("esc", "bit"), ("din", "bus"), ("llena", "bit"),
                                           ("rclk", "bit"), ("vacia", "bit"), ("lee", "bit"), ("valido", "bit"),
                                           ("dout", "bus")],
               np.arange(n) * 0.5 + 0.5, 0.5, 30, 260, "tiempo (ns)", ancho_min=12)


# ---------------------------------------------------------------- curvas de los modelos
@figura
def rafagas():
    fig, a = plt.subplots(figsize=(4.8, 2.4))
    Bs = np.array([8, 16, 32, 48, 64, 96, 128])
    for ratio, m in ((0.3, "s"), (0.6, "o"), (0.9, "^")):
        lat = C.latencia_vacia(1 / ratio) + 1
        med = [C.rafaga(int(b), ratio, AW=8)[1] for b in Bs]
        a.plot(Bs, Bs * (1 - ratio) + lat, color=G1, lw=0.8)
        a.plot(Bs, med, m, ms=3.5, color="k", mfc="white", label=f"fₗ/fₑ = {coma(ratio)}")
    a.plot(Bs, Bs, color="k", ls=":", lw=0.7)
    a.text(100, 103, "lector parado: N = B", fontsize=7)
    a.set_xlabel("ráfaga B (palabras a fₑ)")
    a.set_ylabel("ocupación máxima (palabras)")
    a.legend(loc="upper left")
    guardar(fig, "rafagas")


@figura
def caudal():
    fig, a = plt.subplots(figsize=(4.8, 2.4))
    D = [2, 4, 8, 16, 32]
    for tr, m, eti in ((1.0, "o", "relojes iguales"), (1.3, "s", "rclk 1,3 veces más lento"),
                       (0.77, "^", "rclk 1,3 veces más rápido")):
        eta = [C.caudal(int(math.log2(d)), tr) for d in D]
        a.plot(D, eta, m + "-", ms=3.5, color="k", mfc="white", lw=0.7, label=eti)
    a.axhline(1 / 1.3, color=G2, ls=":", lw=0.7)
    a.text(20, 1 / 1.3 - 0.07, "límite fₗ/fₑ", fontsize=7)
    a.set_xscale("log", base=2)
    a.set_xticks(D)
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    a.set_xlabel("profundidad D")
    a.set_ylabel("palabras por ciclo de wclk")
    a.set_ylim(0, 1.1)
    a.legend(loc="lower right")
    guardar(fig, "caudal", comas=False)
    a = None


@figura
def cola():
    fig, a = plt.subplots(figsize=(4.8, 2.4))
    for (p, q), m in (((0.3, 0.5), "s"), ((0.45, 0.5), "o"), ((0.48, 0.5), "^")):
        oc = C.ocupacion_aleatoria(p, q)
        k = np.arange(0, 80)
        cola_med = np.array([(oc >= x).mean() for x in k])
        pi = C.cola_teorica(p, q, 2000)
        cola_teo = np.array([pi[x:].sum() for x in k])
        a.semilogy(k, cola_teo, color=G1, lw=0.8)
        a.semilogy(k[::3], np.where(cola_med[::3] > 0, cola_med[::3], np.nan), m, ms=3, color="k", mfc="white",
                   label=f"p = {coma(p)}, q = {coma(q)}: ρ = {C.coma(C.rho(p, q), 3)}")
    a.set_ylim(1e-5, 1.5)
    a.set_xlabel("profundidad k")
    a.set_ylabel("P(ocupación ≥ k)")
    a.legend(loc="upper right")
    guardar(fig, "cola")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or FIG:
        FIG[nombre]()
