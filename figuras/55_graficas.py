"""Gráficas pequeñas del capítulo 55: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen del
modelo y de la red de hdl/55a-conv2d (a través de calculos/cap55.py) y de la traza del banco.
Salida: png/55-g-<nombre>.png.   Uso: python figuras/55_graficas.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.patches import Rectangle  # noqa: E402

from calculos import cap55 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
M = C.M


def grafica(f):
    GRAFICAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def panel(n=2, **kw):
    return plt.subplots(1, n, figsize=(4.6, 1.8), **kw)


def guardar(fig, nombre, cat=False):
    for a in fig.axes:
        a.spines[["top", "right"]].set_visible(False)
        if a.get_xscale() == "linear" and not cat:
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"55-g-{nombre}.png", dpi=300)
    plt.close(fig)


def digito():
    d = np.load(M.AQUI / "tb" / "mnist16.npz")
    return d["x"][0].astype(np.int64)


# ---------------------------------------------------------------- la capa
@grafica
def capa():
    R = M.carga_red()
    img = digito()
    out = M.capas(R, img)
    fig, ax = plt.subplots(1, 3, figsize=(4.6, 1.8))
    ax[0].imshow(img, cmap="gray_r", vmin=0, vmax=255)
    ax[0].set_title("entrada 28 × 28", fontsize=7)
    ax[0].add_patch(Rectangle((9.5, 4.5), 3, 3, fill=False, ec="k", lw=0.8))
    for i, o in enumerate((0, 2)):
        ax[i + 1].imshow(out["c1"][:, :, o], cmap="gray_r", vmin=0, vmax=255)
        ax[i + 1].set_title(f"conv1, canal {o} (26 × 26)", fontsize=7)
    for a in ax:
        a.set_xticks([])
        a.set_yticks([])
    fig.tight_layout(pad=0.3)
    fig.savefig(PNG / "55-g-capa.png", dpi=300)
    plt.close(fig)


@grafica
def tamano():
    H = np.arange(3, 41)
    fig, (a, b) = panel(2)
    for K, ls in ((3, "-"), (5, "--"), (7, ":")):
        a.plot(H, [C.tamano(h, K) for h in H], ls=ls, color="k", label=f"K = {K}, válida")
    a.plot(H, H, color=G2, lw=0.6, label="con relleno")
    a.plot([28], [26], "o", ms=3, color="k")
    a.annotate("28 → 26", (28, 26), (30, 12), fontsize=7, arrowprops=dict(arrowstyle="-", lw=0.5))
    a.set_xlabel("H (entrada)")
    a.set_ylabel("H′ (salida)")
    a.legend(loc="upper left", fontsize=7)
    s = np.arange(1, 5)
    b.bar(s, [C.tamano(28, 3, 1, k) for k in s], color=G2, ec="k", lw=0.5)
    for k in s:
        b.text(k, C.tamano(28, 3, 1, k) + 0.5, str(C.tamano(28, 3, 1, k)), ha="center", fontsize=7)
    b.set_xlabel("paso s (K = 3, p = 1, H = 28)")
    b.set_ylabel("H′")
    guardar(fig, "tamano")


@grafica
def im2col():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    def caja(x, y, w, h, txt, gris):
        a.add_patch(Rectangle((x, y), w, h, fc=gris, ec="k", lw=0.6))
        a.text(x + w / 2, y + h / 2, txt, ha="center", va="center", fontsize=7)
    # disposición del producto: X̃ arriba a la derecha, W abajo a la izquierda, Y = W·X̃ abajo a la derecha
    caja(44, 14, 121, 36, "X̃: 36 × 121 (una columna por ventana)", "0.9")
    caja(0, 0, 36, 8, "W: 8 × 36", "0.65")
    caja(44, 0, 121, 8, "Y = W·X̃: 8 × 121 (un píxel por columna)", "0.97")
    a.add_patch(Rectangle((44 + 22, 14), 1.5, 36, fc="k"))
    a.add_patch(Rectangle((44 + 22, 0), 1.5, 8, fc="0.4"))
    a.text(70, 10, "ventana (y, x): 9 píxeles × 4 canales", fontsize=7)
    a.text(0, 11, "un filtro por fila\n(9·$C_I$ pesos)", fontsize=7)
    a.set_xlim(-1, 166)
    a.set_ylim(-1, 51)
    a.set_aspect("equal")
    a.axis("off")
    fig.tight_layout(pad=0.2)
    fig.savefig(PNG / "55-g-im2col.png", dpi=300)
    plt.close(fig)


@grafica
def duplicacion():
    H = np.arange(8, 257)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for K, ls in ((3, "-"), (5, "--"), (7, ":")):
        dup = [C.duplicacion(h, K) for h in H]
        a.plot(H, dup, ls=ls, color="k")
        a.text(150, dup[150 - H[0]] - 2.5, f"K = {K}", fontsize=7, va="top")
        a.axhline(K * K, color=G2, lw=0.5)
        a.text(258, K * K, f"K² = {K * K}", fontsize=7, va="center")
    a.plot([28, 13], [C.duplicacion(28), C.duplicacion(13)], "o", ms=3, color="k")
    a.set_xlabel("H = W (píxeles por lado)")
    a.set_ylabel("|X̃| / |X|")
    a.set_xlim(0, 285)
    a.set_ylim(top=54)
    guardar(fig, "duplicacion")


@grafica
def mac():
    ops = M.operaciones()
    n = [f["capa"] for f in ops]
    fig, (a, b) = panel(2)
    a.bar(n, [f["mac"] for f in ops], color=G2, ec="k", lw=0.5)
    a.set_yscale("log")
    a.set_ylabel("MAC por imagen")
    b.bar(n, [f["pesos"] for f in ops], color="0.4", ec="k", lw=0.5)
    b.set_yscale("log")
    b.set_ylabel("parámetros")
    for ax, k in ((a, "mac"), (b, "pesos")):
        for i, f in enumerate(ops):
            ax.text(i, f[k] * 1.15, f"{f[k]:,}".replace(",", " "), ha="center", fontsize=7)
        ax.set_ylim(top=max(f[k] for f in ops) * 4)
    guardar(fig, "mac", cat=True)


@grafica
def reuso():
    ops = M.operaciones()[:2]
    fig, (a, b) = panel(2)
    hs = np.arange(4, 65)
    a.plot(hs, hs ** 2, color="k")
    for f in ops:
        h = f["salida"][0]
        a.plot([h], [h * h], "o", ms=3, color="k")
        a.text(h + 2, h * h, f["capa"], fontsize=7, va="top")
    a.set_yscale("log")
    a.set_xlabel("H′ = W′")
    a.set_ylabel("usos de cada peso, $R_w$")
    co = np.arange(1, 65)
    for K, ls in ((3, "-"), (1, "--")):
        b.plot(co, K * K * co, ls=ls, color="k", label=f"K = {K}")
    for f in ops:
        b.plot([f["salida"][2]], [9 * f["salida"][2]], "o", ms=3, color="k")
    b.set_xlabel("canales de salida $C_O$")
    b.set_ylabel("usos de cada activación, $R_a$")
    b.legend(fontsize=7)
    guardar(fig, "reuso")


@grafica
def linea():
    ci = np.array([1, 2, 4, 8, 16, 32, 64, 128])
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for W, ls in ((13, ":"), (28, "--"), (640, "-")):
        a.plot(ci, [C.memoria_linea(W, c) for c in ci], ls=ls, marker="o", ms=2.5, color="k", label=f"W = {W}")
    a.axhline(18432, color=G1, lw=0.6)
    a.text(4.5, 23000, "un bloque de 18 kbit", fontsize=7, color=G1)
    a.set_xscale("log", base=2)
    a.set_yscale("log")
    a.set_xticks(ci)
    a.set_xticklabels([str(c) for c in ci])
    a.set_xlabel("canales de entrada $C_I$")
    a.set_ylabel("memoria de líneas (bits)")
    a.legend(fontsize=7, loc="upper left", bbox_to_anchor=(0.0, 0.95))
    guardar(fig, "linea")


@grafica
def bram():
    ci = np.arange(1, 65)
    fig, (a, b) = panel(2)
    a.step(ci, [C.bloques(640, 16 * c) for c in ci], where="mid", color="k", label="mejor forma")
    a.plot(ci, [np.ceil(C.memoria_linea(640, c) / 18432) for c in ci], ls="--", color=G1, label="cota ⌈M/18 kbit⌉")
    a.set_xlabel("$C_I$ (W = 640, K = 3)")
    a.set_ylabel("bloques de 18 kbit")
    a.legend(fontsize=7)
    W = np.arange(16, 2050, 16)
    b.step(W, [C.bloques(w, 16) for w in W], where="mid", color="k", label="$C_I$ = 1")
    b.step(W, [C.bloques(w, 64) for w in W], where="mid", color=G1, ls="--", label="$C_I$ = 4")
    b.set_xlabel("W (píxeles por línea)")
    b.set_ylabel("bloques")
    b.legend(fontsize=7)
    guardar(fig, "bram")


@grafica
def plegado():
    pts = C.plegados(4, 8)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    p = np.linspace(9, 300, 200)
    a.plot(p, 288 / p, color=G1, lw=0.7, label="P·F = 9·$C_I$·$C_O$ = 288")
    for pi, po, P, F in pts:
        a.plot(P, F, "o", ms=3, color="k" if (pi, po) != (1, 1) else "w", mec="k")
    a.annotate("55a: P = 9, F = 32", (9, 32), (30, 26), fontsize=7, arrowprops=dict(arrowstyle="-", lw=0.5))
    a.annotate("todo desenrollado:\nP = 288, F = 1", (288, 1), (170, 12), fontsize=7,
               arrowprops=dict(arrowstyle="-", lw=0.5))
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_xlabel("productos por ciclo P (conv2)")
    a.set_ylabel("ciclos por píxel F")
    a.legend(fontsize=7, loc="lower left")
    guardar(fig, "plegado")


def mejor_s(presupuesto):
    """Separación mínima S (ciclos por píxel de cámara) con un presupuesto de multiplicadores."""
    mejor = None
    for pi1, po1, P1, F1 in C.plegados(1, 4):
        for pi2, po2, P2, F2 in C.plegados(4, 8):
            if P1 + P2 <= presupuesto:
                s = max(F1, F2 / 2)
                mejor = s if mejor is None else min(mejor, s)
    return mejor


@grafica
def caudal():
    pres = np.unique(np.concatenate([np.arange(18, 400), [324]]))
    s = np.array([mejor_s(p) for p in pres])
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.step(pres, C.FCLK / (784 * s), where="post", color="k")
    for nom, n in C.DSP.items():
        if n < 400:
            a.axvline(n, color=G2, lw=0.6)
            a.text(n * 1.03, 2e4, nom, rotation=90, fontsize=7, color=G1, va="bottom")
    a.plot([18], [C.FCLK / (784 * 16)], "o", ms=3, color="k")
    a.annotate("55a: 18 multiplicadores", (18, C.FCLK / (784 * 16)), (60, 9e3), fontsize=7,
               arrowprops=dict(arrowstyle="-", lw=0.5))
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_xlabel("multiplicadores de 8 × 8 (conv1 + conv2)")
    a.set_ylabel("imágenes/s a 100 MHz")
    guardar(fig, "caudal")


@grafica
def cadena():
    S = M.SEPARACION
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    capas = ["conv1", "conv2"]
    pico = [S, 2 * S]
    media = [S, 28 * 28 * S / (13 * 13)]     # conv2 recibe 13 × 13 píxeles por imagen
    need = [M.ciclos_por_pixel(1, 4), M.ciclos_por_pixel(4, 8)]
    x = np.arange(2)
    a.bar(x - 0.25, pico, 0.25, color=G2, ec="k", lw=0.5, label="separación en una fila")
    a.bar(x, media, 0.25, color="0.9", ec="k", lw=0.5, label="separación media")
    a.bar(x + 0.25, need, 0.25, color="0.3", ec="k", lw=0.5, label="F que pide la capa")
    a.set_xticks(x)
    a.set_xticklabels(capas)
    a.set_ylabel("ciclos por píxel")
    a.legend(fontsize=7, loc="upper left")
    a.set_ylim(0, 95)
    guardar(fig, "cadena", cat=True)


@grafica
def maximo():
    rng = np.random.default_rng(49)
    acc = rng.integers(-30000, 120000, 4)
    m0, desp = int(M.carga_red()["conv1"]["m0"][0]), int(M.carga_red()["conv1"]["desp"][0])
    x = np.linspace(-40000, 130000, 600).astype(np.int64)
    fig, (a, b) = panel(2)
    a.plot(x, M.requant(x, m0, desp), color="k", lw=0.8)
    q = M.requant(acc, m0, desp)
    a.plot(acc, q, "o", ms=3, color=G1)
    k = int(np.argmax(acc))
    a.plot(acc[k], q[k], "s", ms=4, color="k")
    a.set_xlabel("acumulador")
    a.set_ylabel("g(acc): requant. y ReLU")
    accs = rng.integers(-30000, 120000, (2000, 4))
    izq = M.requant(accs, m0, desp).max(1)
    der = M.requant(accs.max(1), m0, desp)
    b.plot(der, izq, ".", ms=1.5, color="k")
    b.plot([0, 255], [0, 255], color=G2, lw=0.5)
    b.set_xlabel("g(máx acc)")
    b.set_ylabel("máx g(acc)")
    guardar(fig, "maximo")


@grafica
def latencia():
    lt = C.latencia_traza()
    F = np.arange(1, 65)
    l0 = lt[0] - lt[2]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(F, F + l0, color="k", label=f"L = F + {l0}")
    a.plot([lt[2]], [lt[0]], "s", ms=4, color="k", mfc="w", label="medida en la traza (conv2)")
    a.set_xlabel("F (ciclos por píxel)")
    a.set_ylabel("latencia de la capa (ciclos)")
    a.legend(fontsize=7, loc="upper left")
    guardar(fig, "latencia")


if __name__ == "__main__":
    for n in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[n]()
