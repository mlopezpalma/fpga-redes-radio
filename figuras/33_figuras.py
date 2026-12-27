"""Figuras grandes del capítulo 33: la cadena de vídeo, la ventana con line buffers, la foto de prueba y la salida
de los modelos (que el banco compara bit a bit con el HDL), la respuesta en frecuencia del Sobel, el ruido
impulsivo y la mediana, el seguimiento y los diagramas de tiempos de las trazas del banco
(evidencia/trazas/33a-ventana-linea.json y 33c-captura-inicio.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/28-<nombre>.png.
Uso: python figuras/33_figuras.py [nombre ...]
"""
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

from calculos import cap33 as C  # noqa: E402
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


def guardar(fig, nombre, comas=True):
    for a in fig.axes:
        if a.axison:
            a.spines[["top", "right"]].set_visible(False)
            if comas and a.get_xscale() == "linear":
                a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
            if comas and a.get_yscale() == "linear":
                a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.4)
    fig.savefig(PNG / f"33-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.12):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, max(y0, y1) + dy, texto, ha="center", fontsize=7)


def imagen(a, img, titulo):
    a.imshow(np.array(img), cmap="gray", vmin=0, vmax=255, interpolation="nearest")
    a.set_title(titulo, fontsize=7.5)
    a.set_xticks([])
    a.set_yticks([])


def a_imagen(flujo, ancho=160):
    return [flujo[k:k + ancho] for k in range(0, len(flujo), ancho)]


# ---------------------------------------------------------------- diagramas de bloques
@figura
def cadena():
    fig, a = plt.subplots(figsize=(5.4, 2.0))
    a.set_xlim(0, 13.2)
    a.set_ylim(0, 4.4)
    a.axis("off")
    caja(a, 0.0, 2.6, 2.1, 1.3, "OV7670, OV5640\nDVP: PCLK,\nVSYNC, HREF, D", gris="0.9", fs=7)
    caja(a, 0.0, 0.3, 2.1, 1.3, "sensor MIPI\n(Kria: IAS, RPi)\nCSI-2 → AXI-S", gris="0.9", fs=7)
    caja(a, 2.7, 2.8, 1.8, 0.9, "captura\n28c", fs=7)
    caja(a, 5.1, 2.8, 1.8, 0.9, "mediana\n28b", fs=7)
    caja(a, 7.5, 2.8, 1.8, 0.9, "Sobel\n28a", fs=7)
    caja(a, 9.9, 2.8, 2.2, 0.9, "umbral y\nmomentos (33d)", fs=7)
    caja(a, 9.9, 0.5, 3.1, 0.9, "salida de vídeo (cap. 32)\no procesador (N, Sx, Sy)", fs=7)
    flecha(a, 2.1, 3.25, 2.7, 3.25)
    flecha(a, 4.5, 3.25, 5.1, 3.25)
    flecha(a, 6.9, 3.25, 7.5, 3.25)
    flecha(a, 9.3, 3.25, 9.9, 3.25)
    flecha(a, 2.1, 0.95, 5.1, 2.9)
    a.text(3.3, 1.35, "Y de 8 bits", fontsize=7, rotation=33)
    flecha(a, 11.0, 2.8, 11.0, 1.4)
    flecha(a, 8.4, 2.8, 10.0, 1.4)
    a.text(6.0, 4.05, "flujo (val, sof, pix): un píxel por ciclo como máximo", ha="center", fontsize=7)
    guardar(fig, "cadena", comas=False)


@figura
def ventana():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.set_xlim(0, 12.5)
    a.set_ylim(0, 5.6)
    a.axis("off")
    a.text(0.0, 1.0, "pix_e", va="center")
    caja(a, 0.0, 3.6, 1.7, 1.0, "col, fila\n(contadores)", fs=7)
    caja(a, 2.4, 2.6, 2.6, 2.0, "memoria\nANCHO × 2·BPP\n(1 BRAM)\n{y−2, y−1}", gris="0.88", fs=7)
    flecha(a, 1.7, 4.1, 2.4, 4.1, "dir")
    a.add_patch(plt.Rectangle((5.4, 2.6), 0.18, 2.0, fc="0.6", ec="k", lw=0.6))
    a.text(5.5, 2.35, "rd", ha="center", fontsize=7)
    flecha(a, 5.0, 3.6, 5.4, 3.6)
    flecha(a, 0.75, 1.0, 5.4, 1.0)
    a.add_patch(plt.Rectangle((5.4, 0.6), 0.18, 0.8, fc="0.6", ec="k", lw=0.6))
    a.text(5.5, 0.35, "pix1", ha="center", fontsize=7)
    # escritura: {línea y-1 leída, píxel nuevo}
    a.annotate("", (3.7, 2.6), (5.9, 1.0), arrowprops={"arrowstyle": "->", "lw": 0.6, "ls": "--",
                                                       "connectionstyle": "arc3,rad=-0.2"})
    a.text(3.4, 1.7, "escribe\n{rd[y−1], pix1}", fontsize=7, ha="center")
    for r, (yy, nom) in enumerate(((4.3, "y−2"), (3.1, "y−1"), (1.0, "y"))):
        flecha(a, 5.6, yy if r < 2 else 1.0, 7.0, yy)
        for c in range(3):
            a.add_patch(plt.Rectangle((7.0 + 1.2 * c, yy - 0.4), 1.0, 0.8, fc="0.92", ec="k", lw=0.6))
            a.text(7.5 + 1.2 * c, yy, f"w{3 * r + 2 - c}", ha="center", va="center", fontsize=7)
        a.text(10.75, yy, f"línea {nom}", va="center", fontsize=7)
        for c in range(2):
            flecha(a, 8.0 + 1.2 * c, yy, 8.2 + 1.2 * c, yy)
    a.text(8.7, 5.25, "registros de la ventana (columna nueva a la izquierda)", ha="center", fontsize=7)
    guardar(fig, "ventana", comas=False)


# ---------------------------------------------------------------- imágenes del modelo
@figura
def sobel_foto():
    img = C.SOBEL.lee_pgm()
    out = a_imagen(C.SOBEL.sobel(img))
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.25))
    imagen(a, img, "entrada: 160 × 120, 8 bits (CC0)")
    imagen(b, out, "salida de sobel (modelo = HDL bit a bit)")
    guardar(fig, "sobel-foto", comas=False)


@figura
def respuesta_sobel():
    u = np.linspace(0, np.pi, 200)
    U, V = np.meshgrid(u, u)
    H = C.respuesta_sobel(U, V) / 8
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3), gridspec_kw={"width_ratios": [1, 1.25]})
    cs = a.contour(U, V, H, levels=[0.05, 0.1, 0.2, 0.3, 0.4, 0.5], colors="k", linewidths=0.6)
    a.clabel(cs, fmt=lambda v: coma(round(v, 2)), fontsize=7)
    a.set_xlabel("u (rad/píxel), dirección x")
    a.set_ylabel("v (rad/píxel), dirección y")
    a.set_title("|Hₓ(u, v)| / 8")
    for v, est in ((0, "-"), (np.pi / 4, "--"), (np.pi / 2, "-."), (3 * np.pi / 4, ":")):
        b.plot(u, C.respuesta_sobel(u, v) / 8, est, color="k",
               label=f"v = {['0', 'π/4', 'π/2', '3π/4'][int(round(4 * v / np.pi))]}")
    b.plot(u[u < 1.15], u[u < 1.15], color=G1, lw=0.6)
    b.text(1.17, 1.1, "u: derivada ideal", fontsize=7, color=G1, va="center")
    b.set_ylim(0, 1.5)
    b.set_xlabel("u (rad/píxel)")
    b.legend(loc="upper right", fontsize=7)
    b.set_title("cortes; con v = π la respuesta es nula")
    guardar(fig, "respuesta-sobel")


@figura
def mediana_foto():
    img = C.SOBEL.lee_pgm()
    sucia = C.MEDIANA.sal_y_pimienta(img, 0.1)
    med = a_imagen(C.MEDIANA.mediana(sucia))
    fig, ax = plt.subplots(2, 2, figsize=(5.0, 4.2))
    imagen(ax[0, 0], sucia, "entrada con 10 % de sal y pimienta")
    imagen(ax[0, 1], med, "salida de mediana (33b)")
    imagen(ax[1, 0], a_imagen(C.SOBEL.sobel(sucia)), "Sobel de la entrada")
    imagen(ax[1, 1], a_imagen(C.SOBEL.sobel(med)), "Sobel tras la mediana")
    guardar(fig, "mediana-foto", comas=False)


@figura
def mediana_error():
    p = np.linspace(0.001, 0.5, 300)
    fig, a = plt.subplots(figsize=(5.0, 2.3))
    for k, est in ((3, ":"), (9, "-"), (25, "--")):
        a.semilogy(p, [C.p_mediana(x, k) for x in p], est, color="k",
                   label={3: "k = 3 (fila de 3)", 9: "k = 9 (3 × 3)", 25: "k = 25 (5 × 5)"}[k])
    a.semilogy(p, p, color=G2, lw=0.6, label="sin filtrar: p")
    pm = [0.1, 0.2, 0.3, 0.4, 0.5]
    a.semilogy(pm, [max(C.error_mediana_medido(x), 1e-7) for x in pm], "o", ms=3.5, mfc="white",
               color="k", label="medido: modelo de 33b, foto de prueba")
    a.set_ylim(1e-6, 1)
    a.set_xlim(0, 0.92)
    a.set_xticks([0, 0.1, 0.2, 0.3, 0.4, 0.5])
    a.set_xlabel("densidad de impulsos p")
    a.set_ylabel("P(salida = impulso)")
    a.legend(loc="lower right", fontsize=7)
    guardar(fig, "mediana-error")


@figura
def seguimiento():
    seg = C.seguimiento()
    fondo = np.max([np.array(C.CENTRO.escena(*C.CENTRO.trayectoria(k), semilla=k)) for k in range(8)], axis=0)
    fig, a = plt.subplots(figsize=(5.0, 2.6))
    a.imshow(fondo[:90], cmap="gray", vmin=0, vmax=400, interpolation="nearest")
    for k, (v, c, (x0, x1, y0, y1), n) in enumerate(seg):
        a.add_patch(plt.Rectangle((x0 - 0.5, y0 - 0.5), x1 - x0 + 1, y1 - y0 + 1, fc="none", ec="k", lw=0.6))
        a.text(c[0], y0 - 3, str(k), ha="center", fontsize=7)
    a.plot([c[0] for _, c, _, _ in seg], [c[1] for _, c, _, _ in seg], "k.-", ms=4, lw=0.6)
    a.set_xlabel("x (píxel)")
    a.set_ylabel("y (píxel)")
    guardar(fig, "seguimiento")


# ---------------------------------------------------------------- diagramas de tiempos
@figura
def ondas_ventana():
    ondas.dibujar("33a-ventana-linea", PNG / "33-ondas-ventana.png",
                  [("clk", "reloj"), ("val_e", "bit"), ("col", "analogica"), ("fila", "bus"),
                   ("dentro", "bit"), ("val_s", "bit")], desde=312, hasta=332, formato="d")


@figura
def ondas_captura():
    ondas.dibujar("33c-captura-inicio", PNG / "33-ondas-captura.png",
                  [("clk", "reloj"), ("vsync", "bit"), ("href", "bit"), ("d", "analogica"),
                   ("val", "bit"), ("sof", "bit"), ("pix", "bus")], desde=34, hasta=60)


# ---------------------------------------------------------------- 33e, 33f y 33g: salidas del RTL (evidencia/imagenes)
@figura
def convolucion_foto():
    img = C.SOBEL.lee_pgm()
    fig, ax = plt.subplots(2, 3, figsize=(5.4, 3.0))
    imagen(ax[0, 0], img, "entrada (CC0)")
    for a, nom, tit in ((ax[0, 1], "media", "media 3 × 3"), (ax[0, 2], "gauss", "gaussiano 1-2-1"),
                        (ax[1, 0], "realce", "realce"), (ax[1, 1], "laplaciano", "Laplaciano + 128")):
        imagen(a, C.lee_pgm(f"33e-{nom}"), tit)
    b = ax[1, 2]
    fila, x = 60, np.arange(40, 100)
    b.plot(x, np.array(img[fila - 1])[x - 1], color=G2, lw=1.4, label="entrada")
    b.plot(x, np.array(C.lee_pgm("33e-gauss")[fila])[x], "k-", lw=0.8, label="gaussiano")
    b.plot(x, np.array(C.lee_pgm("33e-realce")[fila])[x], "k:", lw=0.8, label="realce")
    b.set_xlabel("columna (línea 59)", fontsize=7)
    b.set_ylabel("nivel", fontsize=7)
    b.tick_params(labelsize=7)
    b.set_ylim(-5, 300)
    b.legend(loc="upper center", fontsize=7, ncol=3, handlelength=1.2, columnspacing=0.6,
             bbox_to_anchor=(0.5, 1.22))
    guardar(fig, "convolucion-foto", comas=False)


@figura
def morfologia_foto():
    fig, ax = plt.subplots(2, 3, figsize=(5.4, 3.6))
    imagen(ax[0, 0], C.MORF.motas(C.SOBEL.lee_pgm(), 0.06), "entrada con motas (6 %)")
    for a, nom, tit in ((ax[0, 1], "umbral", "umbral 100"), (ax[0, 2], "erosion", "erosión"),
                        (ax[1, 0], "dilatacion", "dilatación"), (ax[1, 1], "apertura", "apertura (2 pasadas)"),
                        (ax[1, 2], "cierre", "cierre (2 pasadas)")):
        imagen(a, C.lee_pgm(f"33f-{nom}"), tit)
    guardar(fig, "morfologia-foto", comas=False)


@figura
def ecualizacion_foto():
    e = C.ecu_foto()
    fig = plt.figure(figsize=(5.4, 3.3))
    gs = fig.add_gridspec(2, 3, height_ratios=[1.25, 1])
    for k, (nom, tit) in enumerate((("entrada", "entrada: niveles 71 a 150"), ("ecualizada", "ecualizada (33g)"),
                                    ("gamma", "gamma 0,5 (tabla cargada)"))):
        a = fig.add_subplot(gs[0, k])
        imagen(a, C.a_filas(e[nom]), tit)
    for k, nom in enumerate(("entrada", "ecualizada")):
        a = fig.add_subplot(gs[1, k])
        h = np.bincount(e[nom], minlength=256)
        a.bar(np.arange(256), h, width=1.0, color="0.3")
        a2 = a.twinx()
        a2.plot(np.arange(256), np.cumsum(h) / len(e[nom]), "k-", lw=0.8)
        a2.plot([0, 255], [0, 1], color=G1, ls=":", lw=0.7)
        a2.set_ylim(0, 1.05)
        a2.yaxis.set_major_formatter(plt.FuncFormatter(coma))
        a2.tick_params(labelsize=7)
        a2.spines[["top"]].set_visible(False)
        a.set_xlim(0, 255)
        a.set_xlabel("nivel", fontsize=7)
        a.set_title(f"histograma y CDF: {nom}", fontsize=7)
        a.tick_params(labelsize=7)
        a.set_yticks([])
    a = fig.add_subplot(gs[1, 2])
    img = C.ECU.bajo_contraste(C.SOBEL.lee_pgm())
    a.plot(np.arange(256), C.ECU.tabla_ecualiza(img), "k-", lw=0.9)
    a.plot(np.arange(256), C.ECU.gamma(0.5), "k--", lw=0.8)
    a.plot([0, 255], [0, 255], color=G2, lw=0.6)
    a.text(95, 235, "ecualiza", ha="center", va="center", fontsize=7)
    a.text(58, 178, "gamma 0,5", ha="center", va="center", fontsize=7)
    a.text(215, 172, "identidad", ha="center", va="center", fontsize=7, color=G1)
    a.set_xlim(0, 255)
    a.set_ylim(0, 260)
    a.set_xlabel("nivel de entrada", fontsize=7)
    a.set_title("tablas", fontsize=7)
    a.tick_params(labelsize=7)
    a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    guardar(fig, "ecualizacion-foto", comas=False)


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in sys.argv[1:] or FIG:
        FIG[nombre]()
