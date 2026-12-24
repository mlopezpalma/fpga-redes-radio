"""Figuras grandes del capítulo 35: la trama, el sistema, el caudal, la arquitectura de 35a-udp y los
diagramas de tiempos desde las trazas reales del banco (evidencia/trazas/35a-udp-trama.json y
35b-rgmii-arranque.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/30-<nombre>.png.
Uso: python figuras/35_figuras.py [nombre ...]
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
from matplotlib.patches import FancyBboxPatch  # noqa: E402
import numpy as np  # noqa: E402

import ondas  # noqa: E402
from calculos import cap35 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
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
    fig.savefig(PNG / f"35-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.06",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.14, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, (y0 + y1) / 2 + dy, texto, ha="center", fontsize=7)


# ---------------------------------------------------------------- la trama
@figura
def trama():
    """La trama como flujo de bytes, 8 por fila; los campos que no caben siguen en la fila de abajo."""
    campos = [("preámbulo 0x55 × 7", 7, "0.85"), ("SFD\n0xD5", 1, "0.6"), ("MAC destino", 6, "white"),
              ("MAC origen", 6, "white"), ("tipo\n0x0800", 2, "0.9"),
              ("ver. 4\nIHL 5", 1, "0.9"), ("TOS", 1, "white"), ("longitud\ntotal", 2, "white"),
              ("identifi-\ncación", 2, "0.75"), ("DF, sin\nfragmentos", 2, "white"), ("TTL", 1, "white"),
              ("protocolo\n17", 1, "white"), ("suma\nIPv4", 2, "0.6"), ("IP origen", 4, "white"),
              ("IP destino", 4, "white"), ("puerto\norigen", 2, "white"), ("puerto\ndestino", 2, "white"),
              ("longitud\nUDP", 2, "white"), ("suma UDP\n= 0", 2, "0.9"), ("carga: L bytes …", 8, "white"),
              ("FCS (CRC-32)", 4, "0.6")]
    ancho, alto = 8, 0.62
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    a.axis("off")
    pos = 0
    for n, b, g in campos:
        resto, primero = b, True
        while resto:
            fila, col = divmod(pos, ancho)
            trozo = min(resto, ancho - col)
            y = -fila * alto
            a.add_patch(plt.Rectangle((col, y), trozo, alto * 0.9, fc=g, ec="k", lw=0.6))
            a.text(col + trozo / 2, y + alto * 0.45, n if primero or "carga" not in n else "…", ha="center",
                   va="center", fontsize=7)
            pos += trozo
            resto -= trozo
            primero = False
    for f in range((pos + ancho - 1) // ancho):
        a.text(-0.15, -f * alto + alto * 0.45, f"{8 * f}", ha="right", va="center", fontsize=7, color=G1)
    a.set_xlim(-0.6, 8.1)
    a.set_ylim(-7 * alto - 0.05, alto)
    guardar(fig, "trama", comas=False)


# ---------------------------------------------------------------- el sistema
@figura
def sistema():
    fig, a = plt.subplots(figsize=(5.4, 1.9))
    a.axis("off")
    a.add_patch(plt.Rectangle((0.05, 0.25), 3.15, 1.55, fc="none", ec=G1, lw=0.6, ls="--"))
    a.text(0.1, 1.68, "FPGA (ECP5 de la Colorlight i5)", fontsize=7)
    caja(a, 0.15, 0.85, 0.8, 0.55, "muestras\n(contador)", "0.92")
    caja(a, 1.1, 0.85, 0.85, 0.55, "35a-udp\nMAC + UDP")
    caja(a, 2.2, 0.85, 0.85, 0.55, "35b\nRGMII + ODDR")
    caja(a, 1.15, 0.35, 0.85, 0.35, "PLL 25→125 MHz", "0.92")
    flecha(a, 0.95, 1.12, 1.1, 1.12)
    flecha(a, 1.95, 1.12, 2.2, 1.12)
    a.text(2.1, 1.5, "GMII", ha="center", fontsize=7)
    caja(a, 3.75, 0.75, 0.75, 0.75, "PHY\nB50612D", "0.8")
    flecha(a, 3.05, 1.12, 3.75, 1.12, "RGMII", dy=0.12)
    a.text(3.4, 0.88, "6 hilos", ha="center", fontsize=7)
    caja(a, 4.75, 0.85, 0.6, 0.55, "RJ45 y\ntrafo", "white")
    flecha(a, 4.5, 1.12, 4.75, 1.12)
    a.text(5.05, 0.5, "cable al PC\n(UDP 30001)", ha="center", fontsize=7)
    a.set_xlim(0, 5.4)
    a.set_ylim(0.1, 1.9)
    guardar(fig, "sistema", comas=False)


# ---------------------------------------------------------------- caudal de muestras
@figura
def caudal():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3), sharey=True)
    L = np.unique(np.round(np.logspace(0, np.log10(1472), 300)))
    for ax, R, nom in ((a, 1e9, "1 Gb/s (RGMII)"), (b, 1e8, "100 Mb/s (RMII)")):
        for bits, est in ((8, "k:"), (16, "k-"), (24, "k--")):
            ax.loglog(L, C.muestras_max(L, R, bits), est, label=f"{bits} bits")
            ax.axhline(R / bits, color=G2, lw=0.5)
        ax.axvline(C.CARGA_MIN, color=G2, lw=0.5)
        ax.set_title(nom, fontsize=7)
        ax.set_xlabel("carga L (bytes)")
    a.plot(1024, 1000 * 512, "ks", ms=4, mfc="white")
    a.annotate("Colorlight i5\n(35b, 1 trama/ms)", (1024, 512e3), (20, 2e5), fontsize=7,
               arrowprops={"arrowstyle": "->", "lw": 0.6})
    a.set_ylabel("muestras/s")
    b.legend(loc="lower right")
    guardar(fig, "caudal", comas=False)


# ---------------------------------------------------------------- arquitectura de 35a
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.axis("off")
    caja(a, 0.1, 1.85, 0.95, 0.5, "pos, activo\nident (etapa A)", "0.92")
    caja(a, 0.1, 0.95, 0.95, 0.5, "C_IP + ident\n→ suma IPv4")
    caja(a, 1.45, 1.85, 0.95, 0.5, "octeto(k)\n42 constantes")
    caja(a, 1.45, 0.95, 0.95, 0.5, "BRAM de la\ncarga (L bytes)", "0.85")
    caja(a, 1.45, 0.2, 0.95, 0.4, "tipo: PRE, SFD,\nCAB, CARGA, FCS")
    registro(a, 2.5, 1.85, 0.5)
    registro(a, 2.5, 0.95, 0.5)
    registro(a, 2.5, 0.2, 0.4)
    a.text(2.57, 2.45, "etapa B", ha="center", fontsize=7)
    caja(a, 2.85, 1.2, 0.6, 0.55, "mux\nbyte")
    caja(a, 3.75, 0.3, 0.95, 0.55, "CRC-32\n8 bits/ciclo", "0.85")
    registro(a, 4.8, 0.3, 0.55)
    caja(a, 3.75, 1.2, 0.75, 0.55, "~crc\n(FCS)")
    registro(a, 4.65, 1.2, 0.55)
    a.text(4.72, 1.85, "etapa C", ha="center", fontsize=7)
    flecha(a, 1.05, 2.1, 1.45, 2.1, "k")
    flecha(a, 1.05, 1.2, 1.45, 2.0)
    flecha(a, 2.4, 2.1, 2.5, 2.1)
    flecha(a, 2.4, 1.2, 2.5, 1.2)
    flecha(a, 2.64, 2.1, 2.95, 1.75)
    flecha(a, 2.64, 1.2, 2.85, 1.4)
    flecha(a, 2.64, 0.4, 3.05, 1.2)
    flecha(a, 3.45, 1.45, 4.65, 1.45)
    flecha(a, 3.15, 1.2, 3.75, 0.6)
    flecha(a, 4.94, 0.57, 5.15, 0.57)
    a.annotate("", (4.1, 1.2), (5.1, 0.57), arrowprops={"arrowstyle": "->", "lw": 0.6,
                                                         "connectionstyle": "arc3,rad=0.3"})
    flecha(a, 4.79, 1.47, 5.3, 1.47)
    a.text(5.32, 1.47, "txd\ntx_en", va="center", fontsize=7)
    a.text(0.1, 2.6, "escribe, dir, dato → BRAM;  envia → etapa A", fontsize=7)
    a.set_xlim(0, 5.8)
    a.set_ylim(0.1, 2.8)
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- diagramas de tiempos
def _inicio_traza():
    d = json.loads((TRAZAS / "35a-udp-trama.json").read_text())["datos"]
    return d["envia"].index(1), d["tx_en"].index(1), len(d["tx_en"]) - 1 - d["tx_en"][::-1].index(1)


TIPOS = {0: "PRE", 1: "SFD", 2: "CAB", 3: "CARGA", 4: "FCS", 5: "NADA"}


def cronograma(nombre, senales, desde, hasta, salida, alto=0.3):
    """Como ondas.dibujar, pero escribe el valor de cada ciclo en los buses (bytes en hexadecimal)."""
    d = json.loads((TRAZAS / f"{nombre}.json").read_text())["datos"]
    fig, a = plt.subplots(figsize=(5.4, 0.3 + alto * len(senales)))
    y = 0.0
    for n, tipo in reversed(senales):
        if tipo == "reloj":
            xs, ys = [], []
            for k in range(desde, hasta):
                xs += [k, k, k + 0.5, k + 0.5]
                ys += [0, 0.7, 0.7, 0]
            a.plot(xs, [y + v for v in ys], "k", lw=0.6)
        elif tipo == "bit":
            v = d[n][desde:hasta]
            a.step(range(desde, hasta + 1), [y + 0.7 * (x or 0) for x in v + v[-1:]], where="post",
                   color="k", lw=0.8)
        else:
            v = d[n][desde:hasta]
            k0 = 0
            for k in range(1, len(v) + 1):
                if k == len(v) or v[k] != v[k0]:
                    x0, x1 = desde + k0, desde + k
                    a.fill([x0 + .06, x0 + .2, x1 - .2, x1 - .06, x1 - .2, x0 + .2],
                           [y + .35, y + .7, y + .7, y + .35, y, y], fc="0.93", ec="k", lw=0.5)
                    val = v[k0]
                    txt = TIPOS.get(val, "?") if tipo == "tipo" else (f"{val:02X}" if tipo == "hex" else f"{val}")
                    if (x1 - x0) * 5.4 / (hasta - desde) > 0.06 * len(txt):
                        a.text((x0 + x1) / 2, y + .35, txt, ha="center", va="center", fontsize=7 if len(txt) < 3 else 7)
                    k0 = k
        a.text(desde - 0.5, y + 0.35, n, ha="right", va="center")
        y += 1.0
    a.set_xlim(desde - 0.3, hasta + 0.3)
    a.set_ylim(-0.2, y)
    a.set_yticks([])
    for sp in ("left", "right", "top"):
        a.spines[sp].set_visible(False)
    a.xaxis.set_major_locator(matplotlib.ticker.MaxNLocator(integer=True))
    a.set_xlabel("ciclo de reloj (125 MHz)")
    fig.tight_layout(pad=0.4)
    fig.savefig(salida, dpi=300)
    plt.close(fig)


def _inicio_traza():
    d = json.loads((TRAZAS / "35a-udp-trama.json").read_text())["datos"]
    return d["envia"].index(1), d["tx_en"].index(1), len(d["tx_en"]) - 1 - d["tx_en"][::-1].index(1)


@figura
def ondas_inicio():
    k0, k1, _ = _inicio_traza()
    cronograma("35a-udp-trama", [("clk", "reloj"), ("envia", "bit"), ("ocupado", "bit"), ("pos", "dec"),
                                 ("tipo", "tipo"), ("tx_en", "bit"), ("txd", "hex")],
               max(0, k0 - 1), k1 + 16, PNG / "35-ondas-inicio.png")


@figura
def ondas_fin():
    _, _, kf = _inicio_traza()
    cronograma("35a-udp-trama", [("clk", "reloj"), ("tipo", "tipo"), ("tx_en", "bit"),
                                 ("txd", "hex"), ("ocupado", "bit")],
               kf - 8, kf + 15, PNG / "35-ondas-fin.png")


@figura
def ondas_rgmii():
    d = json.loads((TRAZAS / "35b-rgmii-arranque.json").read_text())["datos"]
    k1 = d["ctl_sub"].index(1)
    k0, k2 = k1 - 3, k1 + 10
    fig, a = plt.subplots(figsize=(5.4, 1.7))
    y = {"TXC": 3.0, "TX_CTL": 1.8, "TXD[3:0]": 0.6}
    for n, yy in y.items():
        a.text(k0 - 0.3, yy + 0.3, n, ha="right", va="center")
    xs, ys = [], []
    for k in range(k0, k2):
        xs += [k, k, k + 0.5, k + 0.5]
        ys += [0, 0.6, 0.6, 0]
    a.plot(xs, [y["TXC"] + v for v in ys], "k", lw=0.6)
    xs, ys = [], []
    for k in range(k0, k2):
        for j, s in enumerate(("ctl_sub", "ctl_baj")):
            v = d[s][k] or 0
            xs += [k + 0.5 * j, k + 0.5 * j + 0.5]
            ys += [y["TX_CTL"] + 0.6 * v] * 2
    a.plot(xs, ys, "k", lw=0.8)
    for k in range(k0, k2):
        for j, s in enumerate(("d_sub", "d_baj")):
            v = d[s][k]
            x0 = k + 0.5 * j
            a.fill([x0 + .04, x0 + .1, x0 + .46, x0 + .5, x0 + .46, x0 + .1],
                   [y["TXD[3:0]"] + .3, y["TXD[3:0]"] + .6, y["TXD[3:0]"] + .6, y["TXD[3:0]"] + .3,
                    y["TXD[3:0]"], y["TXD[3:0]"]], fc="0.92" if j == 0 else "0.8", ec="k", lw=0.5)
            a.text(x0 + 0.27, y["TXD[3:0]"] + 0.3, "X" if v is None else f"{v:X}", ha="center",
                   va="center", fontsize=7)
    a.set_xlim(k0 - 0.5, k2 + 0.2)
    a.set_ylim(0, 3.8)
    a.set_yticks([])
    for s in ("left", "right", "top"):
        a.spines[s].set_visible(False)
    a.set_xlabel("ciclo de reloj de 125 MHz (traza de 35b-rgmii-tx; claro: subida, oscuro: bajada)")
    fig.tight_layout(pad=0.4)
    fig.savefig(PNG / "35-ondas-rgmii.png", dpi=300)
    plt.close(fig)


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
