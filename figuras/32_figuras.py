"""Figuras grandes del capítulo 32: el cuadro de vídeo, la arquitectura de 32c, la disparidad y el espectro de
TMDS, el serializador, las imágenes decodificadas de la simulación de 32c y los diagramas de tiempos de las
trazas del banco (evidencia/trazas/32a-vga-timing-linea.json y 32b-tmds-arranque.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/27-<nombre>.png.
Uso: python figuras/32_figuras.py [nombre ...]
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

from calculos import cap32 as C  # noqa: E402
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


def guardar(fig, nombre, comas=True, marco=False):
    for a in fig.axes:
        if a.axison and not marco:
            a.spines[["top", "right"]].set_visible(False)
            if comas and a.get_xscale() == "linear" and a.get_gid() != "cat":
                a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
            if comas and a.get_yscale() == "linear":
                a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.4)
    fig.savefig(PNG / f"32-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.12):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, y0 + dy, texto, ha="center", fontsize=7)


@figura
def cuadro():
    """Una línea y un cuadro de 640 × 480 desde el modelo de 32a: de, hsync y vsync."""
    p = C.VGA.parametros("640x480@60")
    m = C.modo("640x480@60")
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.4, 3.5))
    h = np.arange(m["ht"])
    de = (h < 640).astype(int)
    hs = np.where((h >= 656) & (h < 752), 0, 1)
    a.step(h, 2.4 + 0.8 * de, "k", where="post")
    a.step(h, 0.8 * hs, "k", where="post")
    a.text(-15, 2.8, "de", ha="right", va="center")
    a.text(-15, 0.4, "hsync", ha="right", va="center")
    for x0, x1 in ((0, 640), (640, 656), (656, 752), (752, 800)):
        a.annotate("", (x1, 1.6), (x0, 1.6), arrowprops={"arrowstyle": "<->", "lw": 0.5})
    a.text(320, 1.75, "activa: 640", ha="center", fontsize=7)
    a.text(800, 3.7, "pórtico delantero 16 · sincronismo 96 · pórtico trasero 48", ha="right", fontsize=7)
    a.set_xlim(-60, 810)
    a.set_ylim(-0.2, 4.1)
    a.set_yticks([])
    a.spines["left"].set_visible(False)
    a.set_xlabel(f"píxel de la línea ({p['H_ACT']} + {p['H_FP']} + {p['H_SYNC']} + {p['H_BP']} = "
                 f"{m['ht']} ciclos de {C.cifras()['vga_mhz']})")
    v = np.arange(m["vt"])
    dev = (v < 480).astype(int)
    vs = np.where((v >= 490) & (v < 492), 0, 1)
    b.step(v, 2.4 + 0.8 * dev, "k", where="post")
    b.step(v, 0.8 * vs, "k", where="post")
    b.text(-10, 2.8, "líneas\nactivas", ha="right", va="center", fontsize=7)
    b.text(-10, 0.4, "vsync", ha="right", va="center")
    for x0, x1 in ((0, 480), (480, 490), (490, 492), (492, 525)):
        b.annotate("", (x1, 1.6), (x0, 1.6), arrowprops={"arrowstyle": "<->", "lw": 0.5})
    b.text(240, 1.75, "activas: 480", ha="center", fontsize=7)
    b.text(525, 3.7, "pórtico delantero 10 · sincronismo 2 · pórtico trasero 33", ha="right", fontsize=7)
    b.set_xlim(-50, 530)
    b.set_ylim(-0.2, 4.1)
    b.set_yticks([])
    b.spines["left"].set_visible(False)
    b.set_xlabel(f"línea del cuadro (480 + 10 + 2 + 33 = {m['vt']} líneas de {C.cifras()['vga_fh']})")
    guardar(fig, "cuadro")


@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.7))
    a.set_xlim(0, 13)
    a.set_ylim(0, 5.9)
    a.axis("off")
    caja(a, 0.1, 3.9, 1.85, 1.0, "PLL\n27 → 126 MHz", fs=7)
    caja(a, 2.35, 3.9, 1.6, 1.0, "CLKDIV ÷5\n25,2 MHz", fs=7)
    flecha(a, 1.95, 4.4, 2.35, 4.4)
    a.text(0.1, 3.55, "FCLK (bits, DDR)", fontsize=7)
    caja(a, 0.1, 1.5, 1.6, 1.6, "tiempos\n(32a)\ncontadores\nh, v", fs=7)
    registro(a, 1.85, 1.5, 1.6)
    flecha(a, 2.03, 2.3, 2.4, 2.3)
    caja(a, 2.4, 1.5, 1.5, 1.6, "patrón\nbarras,\nrampas,\ntablero", fs=7)
    registro(a, 4.05, 1.5, 1.6)
    for k, (y, t) in enumerate(((3.0, "B, hsync, vsync"), (2.15, "G"), (1.3, "R"))):
        flecha(a, 4.23, 2.3, 4.9, y + 0.25)
        caja(a, 4.9, y, 1.7, 0.5, f"TMDS (32b) {t[0]}", fs=7)
        registro(a, 6.75, y, 0.5)
        flecha(a, 6.93, y + 0.25, 7.5, y + 0.25)
        caja(a, 7.5, y, 1.1, 0.5, "OSER10", gris="0.9", fs=7)
        flecha(a, 8.6, y + 0.25, 9.2, y + 0.25)
        caja(a, 9.2, y, 1.6, 0.5, "TLVDS_OBUF", gris="0.9", fs=7)
        flecha(a, 10.8, y + 0.25, 11.2, y + 0.25)
        a.text(11.25, y + 0.25, f"canal {k}", va="center", fontsize=7)
    y = 0.45
    caja(a, 7.5, y, 1.1, 0.5, "OSER10", gris="0.9", fs=7)
    a.text(5.0, y + 0.25, "0000011111", va="center", fontsize=7)
    flecha(a, 6.5, y + 0.25, 7.5, y + 0.25)
    flecha(a, 8.6, y + 0.25, 9.2, y + 0.25)
    caja(a, 9.2, y, 1.6, 0.5, "TLVDS_OBUF", gris="0.9", fs=7)
    flecha(a, 10.8, y + 0.25, 11.2, y + 0.25)
    a.text(11.25, y + 0.25, "reloj", va="center", fontsize=7)
    a.text(3.6, 5.15, "dominio del reloj de píxel (1 carácter por ciclo)", ha="center", fontsize=7)
    a.text(9.4, 4.2, "bloque de E/S:\n2 bits por ciclo de FCLK", ha="center", fontsize=7)
    a.plot([7.3, 7.3], [0.2, 3.7], "k:", lw=0.6)
    a.text(0.1, 0.4, "gris oscuro = registro\n27c = lo que pasa el banco", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


@figura
def disparidad():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3))
    n = np.arange(1, 641)
    for s in range(20):
        cr, _ = C.linea_aleatoria(semilla=s)
        a.plot(n, cr, color="0.6", lw=0.4)
    _, tm = C.linea_aleatoria()
    a.plot(n, tm, "k", lw=0.7)
    a.plot(n, np.sqrt(8 * n), "k--", lw=0.7)
    a.plot(n, -np.sqrt(8 * n), "k--", lw=0.7)
    a.text(330, 62, "$\\pm\\sqrt{8n}$", fontsize=7.5)
    a.text(20, -95, "gris: 20 líneas sin codificar; negro: TMDS", fontsize=7)
    a.set_xlabel("carácter de la línea")
    a.set_ylabel("disparidad acumulada (bits)")
    a.set_ylim(-110, 110)
    for cual, est, lbl in (("aleatoria", "k-", "aleatoria"), ("rampa", "k--", "rampa 0–255"),
                           ("plana", "k:", "gris 0x40 fijo")):
        _, cnts = C.TMDS.secuencia([(1, 0, int(x)) for x in C.datos_imagen(cual, n=20000)])
        h = [cnts.count(v) / len(cnts) for v in range(-8, 9, 2)]
        b.plot(range(-8, 9, 2), h, est, marker="o", ms=2.5, label=lbl)
    b.set_xlabel("cnt tras cada carácter")
    b.set_ylabel("fracción de caracteres")
    b.set_xticks(range(-8, 9, 4))
    b.legend(loc="upper left")
    guardar(fig, "disparidad")


@figura
def espectro():
    fig, axs = plt.subplots(1, 3, figsize=(5.4, 2.1))
    for a, cual, t in zip(axs[:2], ("aleatoria", "rampa"), ("bytes aleatorios", "rampa 0–255")):
        for tm, est, lbl in ((False, "0.55", "sin codificar"), (True, "k", "TMDS")):
            f, p = C.psd(C.flujo_bits(C.datos_imagen(cual), tm), nseg=4096)
            p = p * np.sinc(f) ** 2
            a.plot(f[1:2048], 10 * np.log10(p[1:2048] + 1e-6), color=est, lw=0.6, label=lbl)
        a.set_xscale("log")
        a.set_xlim(2e-3, 0.5)
        a.set_ylim(-40, 25)
        a.set_title(t, fontsize=7.5)
        a.set_xlabel("$f\\,T_b$")
    axs[0].set_ylabel("$S(f)/T_b$ (dB)")
    axs[0].legend(loc="lower right", fontsize=7)
    b = axs[2]
    for k, cual in enumerate(("aleatoria", "rampa", "plana")):
        for tm, gris, dx in ((False, "white", -0.2), (True, "0.4", 0.2)):
            b.bar(k + dx, max(100 * C.potencia_baja(cual, tm), 1e-4), width=0.4, color=gris, ec="k", lw=0.5)
    b.set_yscale("log")
    b.set_ylim(1e-4, 100)
    b.set_xticks(range(3))
    b.set_xticklabels(["aleat.", "rampa", "gris\nfijo"], fontsize=7)
    b.set_gid("cat")
    b.set_ylabel("% de potencia bajo $f_b/100$")
    b.set_title("blanco: sin codificar\ngris: TMDS", fontsize=7)
    guardar(fig, "espectro")


@figura
def serializador():
    fig, a = plt.subplots(figsize=(5.4, 1.9))
    a.set_xlim(0, 12)
    a.set_ylim(0, 3.6)
    a.axis("off")
    q = C.TMDS.codifica(1, 0, 0x80, 0)[0]
    b = C.TMDS.bits(q, 10)
    caja(a, 0.2, 1.4, 1.8, 1.4, "carácter\nq[9:0]\n(reloj de\npíxel)", fs=7)
    flecha(a, 2.0, 2.1, 2.6, 2.1)
    caja(a, 2.6, 1.0, 2.6, 2.2, "OSER10\nD0…D9 → Q\nPCLK = FCLK/5\n2 bits por ciclo\nde FCLK (DDR)", gris="0.9",
         fs=7)
    flecha(a, 5.2, 2.1, 5.8, 2.1)
    for i, bit in enumerate(b):
        x = 6.0 + 0.55 * i
        a.add_patch(plt.Rectangle((x, 1.8), 0.55, 0.6, fc="0.85" if bit else "white", ec="k", lw=0.6))
        a.text(x + 0.275, 2.1, str(bit), ha="center", va="center", fontsize=7)
        a.text(x + 0.275, 2.6, f"q{i}", ha="center", fontsize=7)
    for k in range(5):
        x = 6.0 + 1.1 * k
        a.plot([x, x], [1.3, 1.65], "k", lw=0.6)
        a.text(x + 0.55, 1.4, "FCLK", ha="center", fontsize=7)
    a.text(6.0, 0.8, "un ciclo de FCLK = 2 bits; un carácter = 5 ciclos = 1 ciclo de píxel", fontsize=7)
    a.text(6.0, 3.1, "sale primero q0 (DVI 1.0, 3.2.3)", fontsize=7)
    a.text(0.2, 0.4, f"ejemplo: el byte 0x80 con cnt = 0 da q = 0x{q:03x}", fontsize=7)
    guardar(fig, "serializador", comas=False)


@figura
def imagenes():
    d = json.loads((C.REPO / "evidencia" / "trazas" / "32c-dvi-patron-imagenes.json").read_text())
    fig, axs = plt.subplots(1, 4, figsize=(5.4, 1.35))
    titulos = ("0: barras", "1: x, y, x XOR y", "2: tablero", "3: borde y rejilla")
    for a, sel, t in zip(axs, "0123", titulos):
        img = np.array(d["imagenes"][sel], dtype=float)
        lum = 0.299 * img[:, :, 0] + 0.587 * img[:, :, 1] + 0.114 * img[:, :, 2]
        a.imshow(lum, cmap="gray", vmin=0, vmax=255, interpolation="nearest")
        a.set_title(t, fontsize=7)
        a.set_xticks([])
        a.set_yticks([])
    guardar(fig, "imagenes", comas=False, marco=True)


@figura
def ondas_linea():
    ondas.dibujar("32a-vga-timing-linea", PNG / "32-ondas-linea.png",
                  [("de", "bit"), ("hsync", "bit"), ("vsync", "bit"), ("y", "bus")],
                  desde=620, hasta=830, ancho_in=5.2, formato="d")


@figura
def ondas_tmds():
    ondas.dibujar("32b-tmds-arranque", PNG / "32-ondas-tmds.png",
                  [("clk", "reloj"), ("rst", "bit"), ("de", "bit"), ("c", "bus"), ("d", "bus"),
                   ("q", "bus"), ("cnt", "bus")], desde=2, hasta=30, ancho_in=5.4, formato="x")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
