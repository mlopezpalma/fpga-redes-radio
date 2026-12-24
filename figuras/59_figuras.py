"""Figuras grandes del capítulo 59: arquitectura de 59a, espectrogramas de las palabras, diagramas de
tiempos desde las trazas del banco (59a y 59c), modulaciones frente a la SNR, vídeo, anomalías y el
presupuesto de las cuatro aplicaciones.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/53-<nombre>.png.
Uso: python figuras/59_figuras.py [nombre ...]
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.patches import FancyBboxPatch  # noqa: E402

from calculos import cap59 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"


def figura(f):
    FIG[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre, comas=True, h_pad=None):
    for a in fig.axes:
        if a.axison:
            a.spines[["top", "right"]].set_visible(False)
            if comas and a.get_xscale() == "linear" and not getattr(a, "etiquetas_x", False):
                a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
            if comas and a.get_yscale() == "linear" and not getattr(a, "etiquetas_y", False):
                a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.4, h_pad=h_pad)
    fig.savefig(PNG / f"59-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.12, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, y0 + dy, texto, ha="center", fontsize=7)


# ---------------------------------------------------------------- arquitectura de 59a
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.3))
    a.set_xlim(0, 11)
    a.set_ylim(0, 4.2)
    a.axis("off")
    # fila de arriba: de la muestra a la FFT
    caja(a, 0.0, 2.8, 1.2, 0.8, "contador n\n(8 bits)")
    caja(a, 1.6, 2.8, 1.3, 0.8, "ROM Hann\n256 × 17", G2)
    registro(a, 3.05, 2.8, 0.8)
    caja(a, 3.4, 2.8, 1.3, 0.8, "x·h\n(1 DSP)")
    registro(a, 4.85, 2.8, 0.8)
    caja(a, 5.2, 2.8, 1.3, 0.8, "redondeo\n>> 15")
    registro(a, 6.65, 2.8, 0.8)
    caja(a, 7.0, 2.6, 2.6, 1.2, "FFT de 28a\nN = 256, en flujo\n(DSP y BRAM)", G2)
    flecha(a, -0.3, 3.2, 0.0, 3.2)
    a.text(-0.3, 3.75, "ent_x, ent_val", fontsize=7)
    flecha(a, 1.2, 3.2, 1.6, 3.2)
    flecha(a, 2.9, 3.2, 3.05, 3.2)
    flecha(a, 4.7, 3.2, 4.85, 3.2)
    flecha(a, 6.5, 3.2, 6.65, 3.2)
    flecha(a, 6.77, 3.2, 7.0, 3.2)
    # fila de abajo: de la FFT a las bandas
    flecha(a, 8.3, 2.6, 8.3, 1.75)
    a.text(8.4, 2.1, "k, re, im", fontsize=7)
    caja(a, 7.4, 0.9, 1.8, 0.8, "re², im²\n(2 DSP), k < 128")
    registro(a, 7.15, 0.9, 0.8)
    caja(a, 5.3, 0.9, 1.5, 0.8, "p = re² + im²\nROM bandas", G2)
    registro(a, 5.05, 0.9, 0.8)
    caja(a, 3.2, 0.9, 1.5, 0.8, "acumulador\n36 bits")
    registro(a, 2.95, 0.9, 0.8)
    caja(a, 1.1, 0.9, 1.5, 0.8, "log₂ de\nMitchell")
    registro(a, 0.85, 0.9, 0.8)
    flecha(a, 7.27, 1.3, 6.8, 1.3)
    flecha(a, 5.12, 1.3, 4.7, 1.3)
    flecha(a, 3.02, 1.3, 2.6, 1.3)
    flecha(a, 0.92, 1.3, 0.2, 1.3)
    a.text(-0.3, 0.55, "sal_b, sal_l\n16 por trama", fontsize=7)
    a.text(3.95, 0.45, "se vacía con «primero»;\nsale con «último»", ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- espectrogramas de las palabras
@figura
def espectrogramas():
    rp = C.resultados("59b-palabras")
    fig, ax = plt.subplots(1, 6, figsize=(5.4, 1.9), sharey=True)
    for a, (nombre, x) in zip(ax, rp["ejemplos"].items()):
        S = C.ESP.espectrograma(np.array(x))
        a.imshow(S.T, origin="lower", aspect="auto", cmap="gray_r", vmin=40, vmax=230,
                 extent=[0, 1000 * S.shape[0] * C.ESP.N / C.ESP.FS, -0.5, 15.5])
        a.set_title(f"«{nombre}»" if nombre not in ("silencio", "otra") else nombre, fontsize=7)
        a.set_xticks([0, 250, 500])
        a.etiquetas_x = True
        a.tick_params(labelsize=7)
    ax[0].set_ylabel("banda mel")
    ax[0].set_yticks([0, 5, 10, 15])
    ax[0].etiquetas_y = True
    fig.supxlabel("tiempo (ms)", fontsize=7, y=0.04)
    guardar(fig, "espectrogramas", comas=False)


# ---------------------------------------------------------------- diagramas de tiempos
@figura
def ondas_espectrograma():
    ondas.dibujar("59a-espectrograma", PNG / "59-ondas-espectrograma.png",
                  [("clk", "reloj"), ("ent_val", "bit"), ("f_val", "bit"), ("f_k", "bus"), ("v5", "bit"),
                   ("fin6", "bit"), ("sal_val", "bit"), ("sal_b", "bus"), ("sal_l", "bus")],
                  desde=538, hasta=562, ancho_in=5.4, formato="d")


@figura
def ondas_red():
    ondas.dibujar("59c-red-mod", PNG / "59-ondas-red.png",
                  [("clk", "reloj"), ("ent_val", "bit"), ("listo", "bit"), ("capa", "bus"), ("q", "bus"),
                   ("vs", "bit"), ("val_sal", "bit"), ("clase", "bus")],
                  desde=0, hasta=268, ancho_in=5.4, formato="d", alto_fila=0.28)


# ---------------------------------------------------------------- modulaciones
@figura
def modulaciones():
    rm, em = C.resultados("59c-modulaciones"), C.evidencia("59-modulaciones")
    snr = sorted(int(s) for s in rm["por_snr"])
    fig = plt.figure(figsize=(5.4, 2.4))
    a = fig.add_subplot(1, 2, 1)
    a.plot(snr, [100 * rm["por_snr"][str(s)]["float"] for s in snr], "k-", label="coma flotante (cap. 48)")
    a.plot(snr, [100 * rm["por_snr"][str(s)]["entera"] for s in snr], "k--", label="8 bits, modelo")
    if em:
        a.plot(snr, [100 * em["por_snr"][str(s)]["aciertos"] / em["por_snr"][str(s)]["n"] for s in snr],
               "ko", ms=3.5, mfc="white", label="FPGA simulada (59c)")
    a.set_xlabel("SNR (dB)")
    a.set_ylabel("aciertos (%)")
    a.legend(loc="lower right", fontsize=7)
    b = fig.add_subplot(1, 2, 2)
    cm = np.array(rm["por_snr"]["-5"]["confusion"], float)
    cm = 100 * cm / cm.sum(1, keepdims=True)
    b.imshow(cm, cmap="gray_r", vmin=0, vmax=100)
    cl = rm["clases"]
    b.set_xticks(range(7), cl, rotation=60, fontsize=7)
    b.set_yticks(range(7), cl, fontsize=7)
    b.etiquetas_x = b.etiquetas_y = True
    for i in range(7):
        for j in range(7):
            if cm[i, j] >= 1:
                b.text(j, i, f"{cm[i, j]:.0f}", ha="center", va="center", fontsize=7,
                       color="white" if cm[i, j] > 60 else "k")
    b.set_title("8 bits a −5 dB (% de cada fila)", fontsize=7)
    guardar(fig, "modulaciones")


# ---------------------------------------------------------------- vídeo
@figura
def video():
    v = C.evidencia("59-video")
    e = v["ejemplo"]
    fig = plt.figure(figsize=(5.4, 3.3))
    a1 = fig.add_subplot(2, 3, 1)
    a1.imshow(np.array(e["img"]), cmap="gray", vmin=0, vmax=255)
    a1.set_title("cámara (σ = 20)", fontsize=7)
    a2 = fig.add_subplot(2, 3, 2)
    a2.imshow(np.array(e["med"]), cmap="gray", vmin=0, vmax=255)
    x0, x1, y0, y1 = e["caja"]
    a2.add_patch(plt.Rectangle((x0 - 0.5, y0 - 0.5), x1 - x0 + 1, y1 - y0 + 1, fill=False, ec="w", lw=0.7))
    a2.plot(e["cx"], e["cy"], "w+", ms=6)
    a2.set_title("mediana, caja y centroide", fontsize=7)
    a3 = fig.add_subplot(2, 3, 3)
    a3.imshow(np.array(e["recorte"]), cmap="gray", vmin=0, vmax=255)
    a3.set_title(f"recorte 28 × 28: clase {e['clase']}", fontsize=7)
    for a in (a1, a2, a3):
        a.axis("off")
    b = fig.add_subplot(2, 1, 2)
    s = [int(k) for k in v["por_sigma"]]
    acc = [100 * v["por_sigma"][str(k)]["aciertos"] / v["por_sigma"][str(k)]["con_cifra"] for k in s]
    fal = [100 * v["por_sigma"][str(k)]["falsas"] / v["por_sigma"][str(k)]["vacias"] for k in s]
    b.plot(s, acc, "ko-", ms=3.5, mfc="white", label="cifras bien leídas")
    b.plot(s, fal, "ks--", ms=3.5, mfc=G2, label="imágenes vacías con «objeto»")
    b.axhline(100 * v["aciertos_limpias"] / len([k for k in range(v["n"]) if k % 10 != 9]), color=G1, lw=0.7,
              ls=":", label="la CNN de 55a con las cifras limpias")
    b.set_xlabel("σ del ruido de la cámara (niveles de 8 bits)")
    b.set_ylabel("%")
    b.legend(fontsize=7, loc="center left")
    guardar(fig, "video")


# ---------------------------------------------------------------- anomalías
@figura
def anomalias():
    M = C._mod("modelo_59d", C.HDL / "59d-anomalias" / "modelo.py")
    rng = np.random.default_rng(530)
    clases = [0, 0, 1, 0, 2, 0, 3, 3]
    m = M.secuencia(clases, rng)
    _, xs = M.rasgos_secuencia(m)
    fig = plt.figure(figsize=(5.4, 3.2))
    a = fig.add_subplot(2, 1, 1)
    t = np.arange(len(xs)) / 100
    a.plot(t, xs / 32768 * 10, "k-", lw=0.5)
    noms = ["normal", "golpes", "vibración", "atasco"]
    for k, c in enumerate(clases):
        a.axvline(0.64 * k, color=G2, lw=0.5)
        a.text(0.64 * k + 0.32, 10.8, noms[c], ha="center", fontsize=7)
    a.set_ylim(-11, 12.5)
    a.set_xlabel("t (s)")
    a.set_ylabel("residuo r (°)")
    rr = C.resultados("59d-anomalias")
    X, y = np.array(rr["rasgos_prueba"]), np.array(rr["clase_prueba"])
    b = fig.add_subplot(2, 2, 3)
    c2 = fig.add_subplot(2, 2, 4)
    marc = ["o", "^", "s", "x"]
    for c in range(4):
        sel = y == c
        b.scatter(X[sel, 0], 2 * X[sel, 2] / 64, s=4, marker=marc[c], facecolors="none" if c < 3 else "k",
                  edgecolors="k" if c % 2 == 0 else G1, lw=0.4, label=noms[c])
        c2.scatter(X[sel, 0], X[sel, 3], s=4, marker=marc[c], facecolors="none" if c < 3 else "k",
                   edgecolors="k" if c % 2 == 0 else G1, lw=0.4)
    b.set_xlabel("$f_0$ = L(A): nivel")
    b.set_ylabel("cruces por muestra")
    c2.set_xlabel("$f_0$ = L(A): nivel")
    c2.set_ylabel("$f_3$: factor de pico")
    b.legend(fontsize=7, loc="upper right", markerscale=1.5)
    guardar(fig, "anomalias", h_pad=1.5)


# ---------------------------------------------------------------- presupuesto
@figura
def presupuesto():
    apps = list(C.APLICACIONES)
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3))
    w = 0.25
    for i, (rec, cap, gris, lab) in enumerate((("lut", C.ECP5_25["lut"], "white", "LUT"),
                                                ("dsp", C.ECP5_25["dsp"], G2, "DSP"),
                                                ("bram", C.ECP5_25["bram"], "k", "BRAM"))):
        vals = [100 * (C.recursos(ap, "ecp5") or {rec: 0})[rec] / cap for ap in apps]
        a.bar(np.arange(4) + (i - 1) * w, vals, w, color=gris, ec="k", lw=0.5, label=lab)
    a.axhline(100, color="k", ls="--", lw=0.7)
    a.set_xticks(range(4), ["palabras", "vídeo", "modul.", "robot"], fontsize=7)
    a.etiquetas_x = True
    a.set_ylabel("% de la ECP5 25K")
    a.legend(fontsize=7, loc="upper right")
    lat = {"palabras": 1000 * (C.ESP.N + C.latencia_fft_muestras()) / C.ESP.FS,
           "video": 2000 / 30, "modulaciones": 1024 / 1e3, "robot": 640.0}
    b.bar(range(4), [lat[ap] for ap in apps], 0.5, color=G2, ec="k", lw=0.5)
    b.set_yscale("log")
    b.set_xticks(range(4), ["palabras", "vídeo", "modul.", "robot"], fontsize=7)
    b.etiquetas_x = True
    b.set_ylabel("latencia de una decisión (ms)")
    guardar(fig, "presupuesto")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
