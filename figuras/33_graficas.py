"""Gráficas pequeñas del capítulo 33: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de los
modelos (calculos/cap33.py importa los de hdl/33a-sobel, 33b-mediana y 33d-centroide).
Salida: png/33-g-<nombre>.png.   Uso: python figuras/33_graficas.py [nombre ...]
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

from calculos import cap33 as C  # noqa: E402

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
        if a.get_xscale() == "linear" and not getattr(a, "categorico", False):
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"33-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def pixeles():
    o = C.OV7670
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1, 1.5]})
    a.add_patch(plt.Rectangle((0, 0), o["linea"], o["lineas"], fc="white", ec="k", lw=0.6))
    a.add_patch(plt.Rectangle((80, 20), o["ancho"], o["alto"], fc="0.8", ec="k", lw=0.6))
    a.text(80 + 320, 260, "640 × 480\nactivos", ha="center", va="center")
    a.text(392, -45, "784 tP por línea", ha="center")
    a.text(-30, 255, "510 líneas", rotation=90, ha="center", va="center")
    a.set_xlim(-70, 800)
    a.set_ylim(-80, 530)
    a.axis("off")
    a.set_title("OV7670 en VGA")
    nombres = [f[0] for f in C.FORMATOS]
    act = [w * h * 30 / 1e6 for _, w, h in C.FORMATOS]
    x = np.arange(len(nombres))
    b.bar(x, act, color=G2, ec="k", lw=0.5, label="activos a 30 imágenes/s")
    b.plot([1], [o["bytes"] * o["linea"] * o["lineas"] * 30 / 2e6], "k^", ms=4, label="OV7670 con borrados")
    b.set_yscale("log")
    b.set_xticks(x, nombres)
    b.categorico = True
    b.set_ylabel("píxeles por segundo (M)")
    b.legend(loc="upper left")
    guardar(fig, "pixeles")


@grafica
def convolucion():
    n = np.arange(0, 20)
    x = np.where(n < 10, 40, 200) + np.array([0, 3, -2, 1, 0, -3, 2, 0, 1, -1, 2, -2, 0, 3, -1, 0, 2, -3, 1, 0])
    y = np.zeros_like(x)
    y[1:-1] = x[2:] - x[:-2]
    fig, (a, b) = panel()
    a.step(n, x, where="mid", color="k")
    a.set_xlabel("columna n")
    a.set_ylabel("x[n] (nivel de gris)")
    a.set_title("Una fila que cruza un borde")
    b.stem(n[1:-1], y[1:-1], linefmt="k-", markerfmt="ko", basefmt=" ").markerline.set_markersize(2.5)
    b.set_xlabel("columna n")
    b.set_ylabel("x[n+1] − x[n−1]")
    b.set_title("h = (1, 0, −1): pico en el borde")
    guardar(fig, "convolucion")


@grafica
def memoria():
    w = np.arange(100, 4000)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for k, est in ((3, "-"), (5, "--"), (7, ":")):
        a.plot(w, (k - 1) * w * 8 / 1024, est, color="k", label=f"K = {k}")
    for m in (18, 36, 54, 72):
        a.axhline(m, color=G2, lw=0.5)
        a.text(2850, m + 1.5, f"{m // 18} BRAM", va="bottom", fontsize=7, color="0.3")
    for nom, ww, _ in C.FORMATOS[1:4]:
        a.axvline(ww, color=G1, ls=":", lw=0.5)
        a.text(ww + 30, 1, nom, ha="left", fontsize=7)
    a.set_ylim(0, 100)
    a.set_xlabel("ancho de línea W (píxeles), B = 8 bits")
    a.set_ylabel("memoria (kbit)")
    a.legend(loc="upper left")
    guardar(fig, "memoria")


@grafica
def latencia():
    o = C.OV7670
    tp = 2 / (o["bytes"] * o["linea"] * o["lineas"] * o["fps"])   # periodo de píxel del OV7670 en VGA
    w = np.arange(100, 2000)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for k, est in ((3, "-"), (5, "--"), (7, ":")):
        a.plot(w, (k - 1) // 2 * w + (k - 1) // 2, est, color="k", label=f"K = {k}")
    a.plot([640], [641], "o", ms=3, color="k")
    a.annotate(f"VGA, K = 3: 641 píxeles = {coma(round(641 * tp * 1e6, 1))} µs en el OV7670",
               (640, 641), xytext=(900, 120), arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.set_xlabel("ancho de línea W (píxeles)")
    a.set_ylabel("D (periodos de píxel)")
    a.legend(loc="upper left")
    guardar(fig, "latencia")


@grafica
def sobel_frec():
    u = np.linspace(0, np.pi, 300)
    fig, (a, b) = panel()
    a.plot(u, 2 * u, "--", color=G1, label="derivada ideal: 2u")
    a.plot(u, 2 * np.sin(u), color="k", label="(1, 0, −1): 2 sen u")
    a.axvline(np.pi / 2, color=G2, lw=0.5)
    a.set_xlabel("u (rad/píxel)")
    a.set_ylabel("|D(u)|")
    a.legend(loc="upper left")
    b.plot(u, (2 + 2 * np.cos(u)) / 4, color="k", label="(1, 2, 1)/4: suaviza")
    b.plot(u, np.ones_like(u), "--", color=G1, label="sin suavizar")
    b.set_xlabel("v (rad/píxel)")
    b.set_ylabel("S(v)/4")
    b.set_ylim(0, 1.25)
    b.legend(loc="lower left")
    guardar(fig, "sobel-frec")


@grafica
def ruido():
    rng = np.random.default_rng(28)
    img = rng.integers(0, 256, (120, 160)).tolist()
    gx = np.array([a for a, _ in C.SOBEL.gradientes(img)], float)
    s = np.std(np.array(img, float))
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.hist(gx / s, bins=60, density=True, color=G2, ec="k", lw=0.3, label="Gx del modelo de 33a sobre ruido")
    t = np.linspace(-12, 12, 300)
    sg = math.sqrt(12)
    a.plot(t, np.exp(-t ** 2 / (2 * sg ** 2)) / (sg * math.sqrt(2 * math.pi)), "k",
           label=f"normal de σ = √12 = {coma(round(sg, 2))}")
    a.set_ylim(0, 0.17)
    a.set_xlabel("Gx / σ")
    a.set_ylabel("densidad")
    a.legend(loc="upper left")
    guardar(fig, "ruido")


@grafica
def modulo():
    t = np.linspace(0, np.pi / 2, 400)
    c, s = np.abs(np.cos(t)), np.abs(np.sin(t))
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(np.degrees(t), c + s, "k", label="|Gx| + |Gy|")
    a.plot(np.degrees(t), np.maximum(c, s) + np.minimum(c, s) / 2, "--", color=G1, label="máx + mín/2")
    a.axhline(1, color=G2, lw=0.6)
    a.axhline(math.sqrt(2), color=G2, lw=0.5, ls=":")
    a.text(2, 1.43, "√2")
    a.set_xlabel("dirección del borde θ (grados)")
    a.set_ylabel("aproximación / |G|")
    a.set_ylim(0.95, 1.5)
    a.legend(loc="lower center", ncol=2)
    guardar(fig, "modulo")


@grafica
def mediana():
    p = np.linspace(0, 0.5, 200)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogy(p, [C.p_mediana(x) for x in p], "k", label="dos signos, p/2 cada uno")
    a.semilogy(p, [C.p_mediana_mal(x) for x in p], "--", color=G1, label="cuenta ingenua")
    pm = [0.1, 0.2, 0.3, 0.4]
    a.semilogy(pm, [max(C.error_mediana_medido(x), 1e-6) for x in pm], "o", ms=3, color="k",
               mfc="white", label="medido en el modelo de 33b")
    a.set_ylim(1e-6, 1)
    a.set_xlabel("densidad de impulsos p")
    a.set_ylabel("P(salida = impulso)")
    a.legend(loc="lower right")
    guardar(fig, "mediana")


@grafica
def centroide():
    seg = C.seguimiento()
    (cx, cy), (mx, my), caja, n = seg[3]
    img = np.array(C.CENTRO.escena(cx, cy, semilla=3)) > 128
    fig, (a, b) = panel()
    x0, y0 = int(cx) - 12, int(cy) - 12
    a.imshow(0.45 * img[y0:y0 + 25, x0:x0 + 25], cmap="Greys", vmin=0, vmax=1, extent=(x0 - .5, x0 + 24.5, y0 + 24.5, y0 - .5))
    a.plot(cx, cy, "+", color="k", ms=9, mew=1)
    a.plot(mx, my, "x", color="k", ms=6, mew=1)
    a.set_title("b(x, y): + centro, × centroide")
    a.set_xlabel("x")
    a.set_ylabel("y")
    k = np.arange(len(seg))
    b.plot(k, [c[0] - v[0] for v, c, _, _ in seg], "o-", ms=3, color="k", label="error en x")
    b.plot(k, [c[1] - v[1] for v, c, _, _ in seg], "s--", ms=3, color=G1, label="error en y")
    b.axhline(0, color=G2, lw=0.5)
    b.set_xlabel("imagen")
    b.set_ylabel("píxeles")
    b.set_ylim(-0.25, 0.25)
    b.legend(loc="lower left", ncol=2)
    guardar(fig, "centroide")


@grafica
def bits():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    nombres = [f[0] for f in C.FORMATOS]
    x = np.arange(len(nombres))
    bn = [C.bits_suma(w, h)[0] for _, w, h in C.FORMATOS]
    bx = [C.bits_suma(w, h)[1] for _, w, h in C.FORMATOS]
    a.bar(x - 0.2, bn, 0.4, color=G2, ec="k", lw=0.5, label="N")
    a.bar(x + 0.2, bx, 0.4, color="0.35", ec="k", lw=0.5, label="Sx")
    for xi, v1, v2 in zip(x, bn, bx):
        a.text(xi - 0.2, v1 + 0.5, str(v1), ha="center", fontsize=7)
        a.text(xi + 0.2, v2 + 0.5, str(v2), ha="center", fontsize=7)
    a.axhline(32, color=G1, ls=":", lw=0.6)
    a.set_xticks(x, nombres)
    a.categorico = True
    a.set_ylabel("bits")
    a.set_ylim(0, 42)
    a.legend(loc="upper left", ncol=2)
    guardar(fig, "bits")


# ---------------------------------------------------------------- 33e, 33f y 33g
@grafica
def nucleos():
    u = np.linspace(0, np.pi, 300)
    fig, (a, b) = panel(2, sharey=True)
    est = {"media": ("k", ":"), "gauss": ("k", "-"), "realce": ("0.45", "-"), "laplaciano": ("0.45", "--")}
    nombres = {"media": "media", "gauss": "gaussiano", "realce": "realce", "laplaciano": "Laplaciano"}
    for nom, (col, ls) in est.items():
        a.plot(u, C.respuesta(nom, u, 0), color=col, ls=ls, label=nombres[nom])
        b.plot(u, C.respuesta(nom, u, u), color=col, ls=ls)
    a.set_title("|H(u, 0)|: corte horizontal")
    b.set_title("|H(u, u)|: diagonal")
    for x in (a, b):
        x.set_xlabel("u (rad/píxel)")
        x.set_xticks([0, np.pi / 2, np.pi], ["0", "π/2", "π"])
        x.categorico = True
        x.axhline(1, color=G2, lw=0.5)
    a.set_yscale("symlog", linthresh=1, linscale=1)
    a.set_yticks([0, 0.5, 1, 2, 5, 9], ["0", "0,5", "1", "2", "5", "9"])
    a.set_ylim(0, 10)
    a.legend(loc="upper left", ncol=2, fontsize=7, handlelength=1.6, columnspacing=0.8)
    guardar(fig, "nucleos")


@grafica
def redondeo():
    d = 4
    r = np.arange(2 ** d)
    fig, (a, b) = panel(2)
    e_t = (r // 2 ** d) - r / 2 ** d
    e_r = ((r + 2 ** (d - 1)) // 2 ** d) - r / 2 ** d
    a.step(r, e_t, where="mid", color=G1, label="truncar")
    a.step(r, e_r, where="mid", color="k", label="medio bit y truncar")
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlabel("resto de la suma (d = 4)")
    a.set_ylabel("error (bit de salida)")
    a.set_ylim(-1.1, 0.75)
    a.legend(loc="lower left", fontsize=7, ncol=2)
    ds = np.arange(0, 9)
    b.plot(ds, [C.error_redondeo(int(x), False) for x in ds], "o-", color=G1, ms=3, label="truncar")
    b.plot(ds, [C.error_redondeo(int(x), True) for x in ds], "s-", color="k", ms=3, label="redondear")
    b.axhline(-0.5, color=G2, ls=":", lw=0.6)
    b.set_xticks(range(0, 9, 2))
    b.set_xlabel("bits desplazados d")
    b.set_ylabel("error medio")
    b.set_ylim(-0.6, 0.3)
    b.legend(loc="center right", fontsize=7)
    guardar(fig, "redondeo")


@grafica
def morfologia():
    q = np.linspace(0, 1, 300)
    fig, (a, b) = panel(2)
    a.plot(q, C.p_erosion(q), "k-", label="erosión: q⁹")
    a.plot(q, C.p_dilatacion(q), "k--", label="dilatación")
    a.plot(q, q, color=G2, lw=0.6, label="entrada: q")
    qs = [0.1, 0.3, 0.5, 0.7, 0.9]
    med = [C.morf_medida(x) for x in qs]
    a.plot(qs, [m[0] for m in med], "o", ms=3.5, mfc="white", color="k", label="medido (33f)")
    a.plot(qs, [m[1] for m in med], "o", ms=3.5, mfc="white", color="k")
    a.set_xlabel("densidad de unos q")
    a.set_ylabel("unos a la salida")
    a.legend(loc="center right", fontsize=7)
    q2 = np.linspace(0.3, 0.95, 200)
    b.semilogy(q2, C.p_erosion(q2), "k-", label="q⁹ (cota inferior)")
    b.semilogy(q2, np.minimum(1, 9 * C.p_erosion(q2)), "k--", label="9 q⁹ (superior)")
    qa = [0.4, 0.5, 0.6, 0.7, 0.8, 0.9]
    b.semilogy(qa, [max(C.morf_medida(x)[2], 1e-5) for x in qa], "o", ms=3.5, mfc="white", color="k",
               label="apertura medida")
    b.set_xlabel("densidad de unos q")
    b.set_ylabel("unos tras la apertura")
    b.set_ylim(1e-4, 1.5)
    b.legend(loc="lower right", fontsize=7)
    guardar(fig, "morfologia")


@grafica
def ecualizacion():
    r = np.linspace(0, 1, 400)
    p = np.exp(-0.5 * ((r - 0.42) / 0.09) ** 2) + 0.35 * np.exp(-0.5 * ((r - 0.6) / 0.05) ** 2)
    p /= np.trapezoid(p, r)
    F = np.concatenate([[0], np.cumsum((p[1:] + p[:-1]) / 2 * np.diff(r))])
    fig, (a, b) = panel(2)
    r0 = 0.5
    a.plot(r, p, "k-")
    a.fill_between(r[r <= r0], p[r <= r0], color="0.8")
    a.text(0.64, 3.0, f"área = F({coma(r0)})\n= {coma(round(float(np.interp(r0, r, F)), 2))}", fontsize=7)
    a.set_xlabel("r / (L − 1)")
    a.set_ylabel("p(r)")
    a.set_xlim(0, 1)
    b.plot(r, F, "k-", label="s/(L − 1) = F(r)")
    b.plot([r0, r0, 0], [0, np.interp(r0, r, F), np.interp(r0, r, F)], color=G1, ls=":", lw=0.7)
    b.plot([0, 1], [0, 1], color=G2, lw=0.6, label="identidad")
    b.set_xlabel("r / (L − 1)")
    b.set_ylabel("s / (L − 1)")
    b.set_xlim(0, 1)
    b.set_ylim(0, 1.02)
    b.legend(loc="lower right", fontsize=7)
    guardar(fig, "ecualizacion")


@grafica
def gamma():
    r = np.linspace(0, 1, 300)
    fig, (a, b) = panel(2)
    for g, ls in ((0.45, "-"), (1, ":"), (2.2, "--")):
        a.plot(r, r ** g, "k", ls=ls, label=f"γ = {coma(g)}")
        rr = r[r > 0.02]
        b.semilogy(rr, g * rr ** (g - 1), "k", ls=ls)
    a.set_xlabel("r / (L − 1)")
    a.set_ylabel("s / (L − 1)")
    a.legend(loc="lower right", fontsize=7)
    b.axhline(1, color=G2, lw=0.5)
    b.set_xlabel("r / (L − 1)")
    b.set_ylabel("ganancia de contraste ds/dr")
    b.set_ylim(0.02, 20)
    guardar(fig, "gamma")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or GRAFICAS:
        GRAFICAS[nombre]()
