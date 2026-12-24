"""Gráficas pequeñas del capítulo 53: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap53.py (red de hdl/53a-mlp-mnist, MNIST y evidencia del banco).
Salida: png/53-g-<nombre>.png.   Uso: python figuras/53_graficas.py [nombre ...]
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

from calculos import cap53 as C  # noqa: E402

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
        if a.get_xscale() == "linear":
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"53-g-{nombre}.png", dpi=300)
    plt.close(fig)


_CACHE = {}


def red_prueba():
    """Activaciones de la red real sobre las 10 000 imágenes de prueba."""
    if not _CACHE:
        X, y = C.prueba()
        W = C.red_float()
        z1, h, z2 = C.adelante(X / 255.0, *W)
        _CACHE.update(X=X, y=y, W=W, z1=z1, h=h, z2=z2)
    return _CACHE


# ---------------------------------------------------------------- 1. la red
@grafica
def red():
    d = red_prueba()
    fig, (a, b) = panel(gridspec_kw={"width_ratios": [1, 1.6]})
    z = np.linspace(-2, 2, 200)
    a.plot(z, np.maximum(z, 0), "k")
    a.plot(z, z, ":", color=G1)
    a.set_xlabel("z")
    a.set_ylabel("h = max(0, z)")
    a.set_title("ReLU")
    v = d["z1"].ravel()
    bins = np.linspace(-12, 12, 97)
    b.hist(v[v <= 0], bins=bins, color=G2, label=f"z ≤ 0: h = 0 ({100 * np.mean(v <= 0):.0f} %)".replace(".", ","))
    b.hist(v[v > 0], bins=bins, color="k", label="z > 0: pasa")
    b.set_xlabel("z⁽¹⁾ de las 32 neuronas, 10 000 imágenes")
    b.set_ylabel("cuentas")
    b.legend(loc="upper right")
    guardar(fig, "red")


# ---------------------------------------------------------------- 2. pérdida
@grafica
def perdida():
    m = np.linspace(-6, 6, 300)
    fig, (a, b) = panel()
    a.plot(m, np.log1p(np.exp(-m)), "k")
    a.plot(m, np.maximum(-m, 0), ":", color=G1, label="asíntota −m")
    a.set_xlabel("margen m = z_y − z_otra")
    a.set_ylabel("L = −ln p_y")
    a.legend()
    b.plot(m, 1 / (1 + np.exp(-m)), "k")
    b.axhline(0.5, color=G2, lw=0.6)
    b.set_xlabel("margen m")
    b.set_ylabel("p_y")
    b.set_title("dos clases: p_y = 1/(1 + e⁻ᵐ)")
    guardar(fig, "perdida")


# ---------------------------------------------------------------- 3. δ de la salida
@grafica
def delta():
    m = np.linspace(-6, 6, 300)
    p = 1 / (1 + np.exp(-m))
    L = lambda zy: np.log1p(np.exp(-zy))  # noqa: E731
    mm = np.linspace(-5, 5, 11)
    eps = 1e-4
    num = (L(mm + eps) - L(mm - eps)) / (2 * eps)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(m, p - 1, "k", label="∂L/∂z_y = p_y − 1")
    a.plot(m, 1 - p, "--", color=G1, label="∂L/∂z_otra = p_otra")
    a.plot(mm, num, "o", ms=3, mfc="white", color="k", label="diferencias centradas")
    a.axhline(0, color=G2, lw=0.6)
    a.set_ylim(-1.1, 2.3)
    a.set_xlabel("margen m = z_y − z_otra")
    a.set_ylabel("derivada")
    a.legend(loc="upper right")
    guardar(fig, "delta")


# ---------------------------------------------------------------- 4. retropropagación: comprobación
@grafica
def retro():
    g = np.array([[a, n] for _, a, n in C.RES["gradiente"]])
    nombres = [n for n, _, _ in C.RES["gradiente"]]
    fig, (a, b) = panel()
    for nom, mk in (("W1", "o"), ("W2", "s")):
        s = np.array([x == nom for x in nombres])
        a.plot(1e4 * g[s, 1], 1e4 * g[s, 0], mk, ms=2.5, mfc="white", color="k", label=nom)
    lim = 1e4 * np.max(np.abs(g)) * 1.1
    a.plot([-lim, lim], [-lim, lim], color=G2, lw=0.6)
    a.set_xlabel("numérico (×10⁻⁴)")
    a.set_ylabel("retropropagación (×10⁻⁴)")
    a.legend(loc="upper left")
    dif = np.abs(g[:, 0] - g[:, 1])
    ok = (dif > 0) & (np.abs(g[:, 0]) > 0)
    b.loglog(np.abs(g[ok, 0]), dif[ok], "o", ms=2.5, mfc="white", color="k")
    b.set_xlabel("|gradiente|")
    b.set_ylabel("|diferencia|")
    guardar(fig, "retro")


# ---------------------------------------------------------------- 5. SGD con momento y coseno
@grafica
def sgd():
    cur = C.RES["curva"]
    ep = np.array([c["epoca"] for c in cur])
    T = C.RES["epocas"]
    fig, (a, b) = panel()
    t = np.arange(T)
    a.step(t + 1, C.RES["eta"] * 0.5 * (1 + np.cos(np.pi * t / T)), where="post", color="k")
    a.set_xlabel("época")
    a.set_ylabel("ηₜ")
    b.plot(ep, [c["perdida"] for c in cur], "k-o", ms=2, label="pérdida de entrenamiento")
    b.plot(ep, [1 - c["prec_prueba"] for c in cur], "--s", ms=2, color=G1, label="error de prueba")
    b.set_yscale("log")
    b.set_xlabel("época")
    b.legend(loc="upper right")
    guardar(fig, "sgd")


# ---------------------------------------------------------------- 6. PTQ de los pesos
@grafica
def ptq():
    W1 = C.red_float()[0].ravel()
    fig, (a, b) = panel()
    a.hist(W1, bins=120, color="k")
    _, s = C.cuant_pesos(C.red_float()[0], 4)
    for k in range(-7, 8):
        a.axvline(k * s, color=G1, lw=0.4)
    a.set_yscale("log")
    a.set_xlabel("pesos de W⁽¹⁾ y los 15 niveles de b = 4")
    a.set_ylabel("cuentas")
    V, s8 = C.cuant_pesos(C.red_float()[0], 8)
    b.hist((W1 - V.ravel()) / s8, bins=40, color="k")
    b.set_xlabel("error w − s_w·w_q (en s_w), b = 8")
    b.set_ylabel("cuentas")
    guardar(fig, "ptq")


# ---------------------------------------------------------------- 7. pérdida frente a bits
@grafica
def perdida_bits():
    bits = np.arange(3, 11)
    L0, Lq, Lr = C.perdida_pesos_cuant(bits)
    dL, dR = np.array(Lq) - L0, np.array(Lr) - L0
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    ok = dL > 0
    a.semilogy(bits[ok], dL[ok], "ko", ms=3, mfc="white", label="ΔL al redondear los pesos")
    a.semilogy(bits, dR, "ks", ms=3, label="ΔL medio con error uniforme ±s_w/2")
    ref = dR[bits == 6][0] * 4.0 ** (6 - bits)
    a.semilogy(bits, ref, "--", color=G1, label="∝ 4⁻ᵇ")
    a.set_xlabel("bits de los pesos b")
    a.set_ylabel("ΔL (pérdida de prueba)")
    a.legend()
    guardar(fig, "perdida-bits")


# ---------------------------------------------------------------- 8. STE
@grafica
def ste():
    s = 1.0
    z = np.linspace(-1.5, 8.5, 1000)
    q = np.clip(np.floor(z / s + 0.5), 0, 7) * s
    fig, (a, b) = panel()
    a.plot(z, q, "k", label="ĥ = s_h·q(z/s_h), b = 3")
    a.plot(z, np.clip(z, 0, 7), ":", color=G1, label="lo que «ve» el STE")
    a.set_xlabel("z / s_h")
    a.legend(loc="lower right")
    b.plot(z, np.zeros_like(z), "k", label="derivada real (0 casi siempre)")
    b.plot(z, ((z > 0) & (z < 7)).astype(float), "--", color=G1, label="STE: 1 si 0 < z < 7s_h")
    b.set_ylim(-0.2, 1.5)
    b.set_xlabel("z / s_h")
    b.legend(loc="upper left")
    guardar(fig, "ste")


# ---------------------------------------------------------------- 9. requantización
@grafica
def requant():
    S = C.MODELO.cargar_pesos()[2]
    a1 = np.arange(-3 * 2 ** S, 6 * 2 ** S)
    hq = np.clip((a1 + 2 ** (S - 1)) >> S, 0, 255)
    fig, (a, b) = panel()
    a.plot(a1 / 2 ** S, hq, "k", drawstyle="steps-post")
    a.plot(a1 / 2 ** S, np.maximum(a1 / 2 ** S, 0), ":", color=G1)
    a.set_xlabel(f"a / 2ˢ (S = {S})")
    a.set_ylabel("h_q")
    X, _ = C.prueba()
    h = C.MODELO.inferencia(X)[3].ravel()
    b.hist(h, bins=np.arange(0, 257, 4), color="k")
    b.set_yscale("log")
    b.axvline(255, color=G1, ls="--", lw=0.6)
    b.set_xlabel("h_q en el hardware (10 000 imágenes)")
    b.set_ylabel("cuentas")
    guardar(fig, "requant")


# ---------------------------------------------------------------- 10. argmax
@grafica
def argmax():
    d = red_prueba()
    X = d["X"][:1000]
    zi = C.MODELO.inferencia(X)[2]
    res = C.RES["hw"]
    c = res["s_w2"] * res["s_w1"] / 255 * 2 ** res["S1"]
    zf = d["z2"][:1000]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(zf.ravel(), c * zi.ravel(), ".", ms=1, color="k")
    lim = [zf.min(), zf.max()]
    a.plot(lim, lim, color=G1, lw=0.6)
    a.set_xlabel("logit en coma flotante z_k")
    a.set_ylabel("s_w2·s_h·ζ_k (enteros)")
    guardar(fig, "argmax")


# ---------------------------------------------------------------- 11. ciclos
@grafica
def ciclos():
    p = np.arange(1, 33)
    c = np.array([C.ciclos(int(k)) for k in p])
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogy(p, c, "k-o", ms=2, drawstyle="steps-mid", label="C(P)")
    a.semilogy(p, (C.N0 * C.N1 + C.N1 * C.N2) / p, ":", color=G1, label="ΣNM/P (sin bordes)")
    ev = C.evidencia("53-precision")
    if ev:
        a.plot([8], [ev["ciclos_por_imagen"][0] + C.N0 // 8], "s", ms=5, mfc="white", color="k",
               label="medido en la simulación")
    a.set_xlabel("MAC por ciclo P")
    a.set_ylabel("ciclos por imagen")
    a.legend()
    guardar(fig, "ciclos")


# ---------------------------------------------------------------- 12. eficiencia
@grafica
def eficiencia():
    p = np.arange(1, 65)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(p, [100 * C.eficiencia(int(k)) for k in p], "k-", drawstyle="steps-mid", label="red 784-32-10")
    a.plot(p, [100 * C.N2 / (k * -(-C.N2 // k)) for k in p], "--", color=G1, drawstyle="steps-mid",
           label="solo la capa 2 (M = 10)")
    a.set_xlabel("MAC por ciclo P")
    a.set_ylabel("η (%)")
    a.legend(loc="lower left")
    guardar(fig, "eficiencia")


# ---------------------------------------------------------------- 13. BRAM
@grafica
def bram():
    p = np.array([1, 2, 4, 8, 16, 32])
    prof = [-(-C.N1 // k) * C.N0 for k in p]
    exacto = [C.bloques(8 * k, d) for k, d in zip(p, prof)]
    cap = [C.bloques_cotas(8 * k, d)[0] for k, d in zip(p, prof)]
    anc = [C.bloques_cotas(8 * k, d)[1] for k, d in zip(p, prof)]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(p, exacto, "k-o", ms=3, label="bloques necesarios (mejor configuración)")
    a.plot(p, cap, "--", color=G1, label="cota de capacidad")
    a.plot(p, anc, ":", color="k", label="cota de ancho (36 bits por bloque)")
    a.set_xscale("log", base=2)
    a.set_xticks(p)
    a.set_xticklabels([str(k) for k in p])
    a.set_xlabel("MAC por ciclo P")
    a.set_ylabel("bloques EBR de la ECP5 para W⁽¹⁾")
    a.set_ylim(0, 26)
    a.legend(loc="upper left")
    guardar(fig, "bram")


if __name__ == "__main__":
    for n in sys.argv[1:] or GRAFICAS:
        GRAFICAS[n]()
        print("png/53-g-" + n + ".png")
