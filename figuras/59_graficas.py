"""Gráficas pequeñas del capítulo 59: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap59.py (modelos de hdl/59a…59d y de los diseños reutilizados, y la evidencia del banco).
Salida: png/59-g-<nombre>.png.   Uso: python figuras/59_graficas.py [nombre ...]
"""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap59 as C  # noqa: E402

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
        if a.get_xscale() == "linear" and not getattr(a, "etiquetas_x", False):
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"59-g-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- plegado
@grafica
def plegado():
    R = np.logspace(4, 10, 300)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for f, est in ((100e6, "k-"), (300e6, "k--")):
        a.loglog(R, np.maximum(1, np.ceil(R / f)), est, label=f"{coma(f / 1e6)} MHz")
    pk = C.productos_kws()
    kws = sum(v for k, v in pk.items() if k != "diezmado")
    dsp = {app: C.recursos(app, "ecp5")["dsp"] for app in ("palabras", "video", "modulaciones")}   # de la evidencia
    mod_mac = sum(x * y for x, y in zip(C.MOD.DIMS[:-1], C.MOD.DIMS[1:]))   # productos por bloque (cap59.mod_mac)
    puntos = {"palabras clave": (kws, dsp["palabras"]), "vídeo (55a)": (C.mac_55a() * 30, dsp["video"]),
              "modulaciones (59c)": (mod_mac * 1e6 / 1024, dsp["modulaciones"])}   # 30 imágenes/s; bloques de 1024 a 1 MS/s
    for i, (n, (r, d)) in enumerate(puntos.items()):
        a.plot([r, r], [1, d], ":", color=G1)
        a.plot(r, d, "o", ms=3.5, mfc="white", mec="k")
        if n.startswith("modulaciones"):   # su círculo está pegado al de vídeo: etiqueta abajo, con flecha
            a.annotate(n, (r, d), xytext=(r / 9, 3), fontsize=7, va="center", ha="right",
                       arrowprops={"arrowstyle": "-", "lw": 0.5, "color": G1})
        else:
            a.text(r * 1.35, d, n, fontsize=7, va="center")
    a.set_xlabel("productos por segundo que pide la aplicación")
    a.set_ylabel("multiplicadores")
    a.legend(loc="upper left", title="mínimo con reloj de", title_fontsize=7)
    a.set_ylim(0.7, 300)
    guardar(fig, "plegado")


# ---------------------------------------------------------------- latencia de la cadena en flujo
@grafica
def latencia():
    Ns = 2 ** np.arange(6, 11)
    fs = C.ESP.FS
    trama = 1000 * Ns / fs
    fft = np.array([1000 * ((n // 2 - 1) + C.FFT.latencia(int(n)) - (n - 1)) / fs for n in Ns])
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.bar(np.arange(len(Ns)) - 0.18, trama, 0.36, color=G2, ec="k", lw=0.5, label="trama N/fs")
    a.bar(np.arange(len(Ns)) + 0.18, fft, 0.36, color="white", ec="k", lw=0.5, hatch="///",
          label="FFT en flujo tras la trama")
    a.set_xticks(np.arange(len(Ns)), [str(n) for n in Ns])
    a.etiquetas_x = True
    a.set_xlabel("N (muestras por trama, fs = 12 kHz)")
    a.set_ylabel("ms")
    a.annotate("59a", (2.18, fft[2]), (2.6, fft[2] * 1.6), arrowprops={"arrowstyle": "->", "lw": 0.6})
    a.legend(loc="upper left")
    guardar(fig, "latencia")


# ---------------------------------------------------------------- escala mel
@grafica
def mel():
    f = np.linspace(0, 6000, 400)
    b = C.ESP.BORDES
    fb = b * C.ESP.FS / C.ESP.N
    fig, (a, a2) = panel()
    a.plot(f, C.ESP.mel(f), "k-")
    a.plot(fb, C.ESP.mel(fb), "o", ms=2.5, mfc="white", mec="k")
    a.plot(f, f, ":", color=G1)
    a.text(3000, 2350, "m = f", color=G1, fontsize=7)
    a.set_xlabel("f (Hz)")
    a.set_ylabel("m (mel)")
    a2.bar(np.arange(16), np.diff(b), color=G2, ec="k", lw=0.5)
    a2.set_xlabel("banda")
    a2.set_ylabel("bins de 46,9 Hz")
    guardar(fig, "mel")


# ---------------------------------------------------------------- energía por bandas
@grafica
def bandas():
    E = C.ESP
    n = np.arange(E.N)
    x = np.round(8000 * np.sin(2 * np.pi * 1000 * n / E.FS)).astype(int)
    v = (x * np.array(E.HANN) + (1 << 14)) >> 15
    re, im = E.FFT.fft(v, np.zeros(E.N, np.int64), N=E.N, W=16)
    p = (re ** 2 + im ** 2)[:E.N // 2]
    L = E.trama(x)
    fig, (a, a2) = panel()
    a.semilogy(np.arange(E.N // 2), np.maximum(p, 0.5), "k-", lw=0.7)
    for k in E.BORDES:
        a.axvline(k, color=G2, lw=0.4)
    a.set_xlim(0, 60)
    a.set_xlabel("bin k")
    a.set_ylabel("$|X_k|^2$")
    a2.bar(np.arange(16), L, color=G2, ec="k", lw=0.5)
    a2.set_xlabel("banda b")
    a2.set_ylabel("$L_b$ (octavos)")
    guardar(fig, "bandas")


# ---------------------------------------------------------------- punto cero
@grafica
def punto_cero():
    d = np.load(C.HDL / "59c-modulaciones" / "tb" / "prueba.npz")
    X, snr = d["X"].astype(int), d["snr"]
    fig, (a, a2) = panel()
    a.hist(X[snr == 10, 2], bins=np.arange(0, 257, 4), color=G2, ec="k", lw=0.3)
    a.axvline(128, color="k", ls="--", lw=0.7)
    a.text(132, a.get_ylim()[1] * 0.85, "z = 128", fontsize=7)
    a.set_xlabel("$q_x$ del cumulante $C_{42}$ (10 dB)")
    a.set_ylabel("bloques")
    sat = ((X == 0) | (X == 255)).mean(axis=0)
    a2.bar(np.arange(28), 100 * sat, color=G2, ec="k", lw=0.4)
    a2.set_xlabel("rasgo")
    a2.set_ylabel("% saturados")
    guardar(fig, "punto-cero")


# ---------------------------------------------------------------- dispersión del cumulante
@grafica
def cumulante():
    disp = C.c42_dispersion()
    N = np.array([n for n, _, _ in disp])
    s = np.array([v for _, _, v in disp])
    fig, (a, a2) = panel()
    a.loglog(N, s, "ko", ms=3, mfc="white")
    a.loglog(N, s[3] * np.sqrt(N[3] / N), "k--", lw=0.7, label=r"$\propto 1/\sqrt{N}$")
    a.set_xlabel("N (muestras del bloque)")
    a.set_ylabel(r"desv. típica de $C_{42}/C_{21}^2$")
    a.legend()
    W = np.arange(8, 17)
    for n, est in ((256, "k-"), (1024, "k--"), (4096, "k:")):
        a2.plot(W, 4 * W + math.log2(n), est, label=f"N = {n}")
    a2.axhline(48, color=G1, lw=0.6)
    a2.text(12.6, 44.5, "48 bits", fontsize=7, color=G1)
    a2.set_xlabel("bits de I y Q (W)")
    a2.set_ylabel("bits del acumulador")
    a2.legend(loc="lower right")
    guardar(fig, "cumulante")


# ---------------------------------------------------------------- recorte frente a ventana deslizante
@grafica
def recorte():
    Wd = np.arange(64, 1921, 32)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for s, est in ((1, "k-"), (2, "k--"), (4, "k:")):
        a.semilogy(Wd, [C.recorte_relacion(w, w * 3 // 4, s) for w in Wd], est, label=f"paso s = {s}")
    a.plot(160, C.recorte_relacion(160, 120), "ko", ms=3.5, mfc="white")
    a.text(190, C.recorte_relacion(160, 120) * 0.5, "160 × 120, s = 4", fontsize=7)
    a.set_xlabel("ancho de la imagen W (H = 3W/4)")
    a.set_ylabel("ventanas por imagen")
    a.legend(loc="lower right")
    guardar(fig, "recorte")


# ---------------------------------------------------------------- mediana y umbral
@grafica
def mediana():
    v = C.evidencia("59-video")
    s = np.linspace(5, 100, 200)
    teo = [158 * 118 * C.p_mediana(x) for x in s]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogy(s, teo, "k-", label="ecuación")
    if v:
        ss = [int(k) for k in v["por_sigma"] if v["por_sigma"][k]["pixeles_falsos"] > 0]
        a.semilogy(ss, [v["por_sigma"][str(k)]["pixeles_falsos"] for k in ss], "ko", ms=3.5, mfc="white",
                   label="medidos (33b + 33d)")
    a.axhline(C.APLICACIONES and 20, color=G1, ls="--", lw=0.7)
    a.text(8, 25, "$N_{min}$ = 20: falsa detección", fontsize=7, color=G1)
    a.set_ylim(1e-4, 1e4)
    a.set_xlabel(r"$\sigma$ del ruido de la cámara (niveles)")
    a.set_ylabel("píxeles falsos por imagen")
    a.legend(loc="lower right")
    guardar(fig, "mediana")


# ---------------------------------------------------------------- cruces por cero
@grafica
def cruces():
    rng = np.random.default_rng(53)
    rho = np.linspace(-0.95, 0.95, 200)
    fig, (a, a2) = panel()
    a.plot(rho, C.cruce_teorico(rho), "k-")
    for r in (-0.8, -0.4, 0, 0.4, 0.8, 0.95):
        e = rng.standard_normal(20000)
        x = np.zeros_like(e)
        for k in range(1, len(e)):
            x[k] = r * x[k - 1] + e[k]
        a.plot(r, np.mean(np.sign(x[1:]) != np.sign(x[:-1])), "ko", ms=3, mfc="white")
    a.set_xlabel(r"$\rho$ (correlación entre muestras)")
    a.set_ylabel("cruces por muestra")
    rr = C.resultados("59d-anomalias")
    if rr:
        X, y = np.array(rr["rasgos_prueba"]), np.array(rr["clase_prueba"])
        noms = ["normal", "golpes", "vibración", "atasco"]
        for c in range(4):
            z = 2 * X[y == c, 2] / 64
            a2.hist(z, bins=np.linspace(0, 0.8, 33), histtype="step", color="k" if c % 2 == 0 else G1,
                    ls="-" if c < 2 else "--", label=noms[c])
        a2.set_xlabel("cruces por muestra del residuo")
        a2.set_ylabel("tramas")
        a2.legend(fontsize=7, loc="upper right")
    guardar(fig, "cruces")


# ---------------------------------------------------------------- energía por decisión
@grafica
def energia():
    r = np.logspace(-1, 6, 200)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    est = None
    for app, ls in (("palabras", "k-"), ("modulaciones", "k--"), ("robot", "k:")):
        p = C.potencia(app)
        if not p:
            continue
        est = p[1]
        a.loglog(r, p[0] / r, ls, label=C.NOMBRE_APP[app] + " (dinámica)")
    if est:
        a.loglog(r, est / r, color=G1, lw=1.4, label="estática del K26")
    a.set_xlabel("decisiones por segundo")
    a.set_ylabel("J por decisión")
    a.legend(fontsize=7, loc="lower left")
    guardar(fig, "energia")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
