"""Figuras grandes del capítulo 50: arquitectura de 50a, ruta de la antena a la pantalla, un mensaje real de la
grabación modes1.bin, sensibilidad del detector, trayectoria decodificada y los diagramas de tiempos de la traza
del banco (evidencia/trazas/50a-adsb-preambulo.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/45-<nombre>.png.
Uso: python figuras/50_figuras.py [nombre ...]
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

from calculos import cap50 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"
M = C.M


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
    fig.savefig(PNG / f"50-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.15, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.1, fs=7):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, (y0 + y1) / 2 + dy, texto, ha="center", fontsize=fs)


@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.9))
    a.set_xlim(0, 13.3)
    a.set_ylim(0, 6.2)
    a.axis("off")
    a.text(0.0, 4.9, "I, Q\n12 bits", va="center", fontsize=7)
    flecha(a, 0.9, 4.9, 1.2, 4.9)
    caja(a, 1.2, 4.4, 1.9, 1.0, "|I|, |Q|\nmax + min/2")
    registro(a, 3.25, 4.4, 1.0)
    flecha(a, 3.1, 4.9, 3.25, 4.9)
    flecha(a, 3.4, 4.9, 3.8, 4.9)
    a.text(3.55, 5.55, "mag", ha="center", fontsize=7)
    caja(a, 3.8, 4.4, 2.6, 1.0, "ventana de 16\nregistros e₀ … e₁₅", gris="0.93")
    flecha(a, 6.4, 4.9, 6.8, 4.9)
    caja(a, 6.8, 4.2, 2.95, 1.4, "p = e₀+e₂+e₇+e₉\ns = e₄+e₅+e₁₁…e₁₄\n3p > 2K·s, p > umbral\nforma: 6 comparadores", fs=7)
    flecha(a, 9.75, 4.9, 10.35, 4.9, "det")
    caja(a, 10.35, 4.4, 2.75, 1.0, "FSM: datos, mitad,\nnbit (0 … 111)")
    # ruta de los bits
    flecha(a, 3.55, 4.4, 3.55, 2.6)
    caja(a, 2.6, 1.6, 2.4, 1.0, "a (primera mitad)\nbit = a > mag", gris="0.93")
    flecha(a, 5.0, 2.1, 5.5, 2.1, "bit")
    caja(a, 5.5, 2.5, 2.5, 0.9, "sr: 112 bits", gris="0.93")
    caja(a, 5.5, 0.9, 2.5, 1.2, "crc_paralelo (34c)\nW = 24, D = 1\nsolo los datos", fs=7)
    flecha(a, 8.0, 1.5, 9.05, 1.5, "paridad")
    flecha(a, 8.0, 2.95, 9.5, 2.2)
    a.text(8.25, 3.2, "sr[23:0]", fontsize=7)
    caja(a, 9.05, 1.2, 0.9, 1.0, "XOR", fs=7)
    flecha(a, 9.95, 1.7, 10.35, 1.7)
    caja(a, 10.35, 1.0, 2.75, 2.6, "registros de salida\nmsg (112)\nlargo\nsíndrome (24)\nmsg_val", gris="0.93", fs=7)
    flecha(a, 11.7, 4.4, 11.7, 3.6)
    a.text(11.85, 4.0, "fin", va="center", fontsize=7)
    a.text(0.1, 0.3, "Gris oscuro: registro de la etapa de magnitud. Latencia: 2 ciclos tras la última muestra.",
           fontsize=7)
    guardar(fig, "arquitectura", comas=False)


@figura
def ruta():
    fig, a = plt.subplots(figsize=(5.4, 2.8))
    a.set_xlim(0, 15.15)
    a.set_ylim(-0.9, 6.0)
    a.axis("off")
    caja(a, 0.0, 2.4, 1.9, 1.2, "antena\n1090 MHz", fs=7)
    caja(a, 2.35, 4.3, 3.5, 1.3, "RTL-SDR\nIQ de 8 bits,\n2 MS/s", gris="0.93", fs=7)
    caja(a, 2.35, 2.2, 3.5, 1.6, "ADALM-PLUTO\nAD9363\na 1090 MHz\nIQ 12 bits, 2 MS/s", gris="0.93", fs=7)
    flecha(a, 1.9, 3.3, 2.35, 4.7)
    flecha(a, 1.9, 3.0, 2.35, 3.0)
    caja(a, 6.55, 3.6, 3.25, 1.6, "PC\ncaptura_pluto.py\nmodelo de 50a", fs=7)
    flecha(a, 5.85, 4.9, 6.55, 4.6, "USB", dy=0.2)
    flecha(a, 5.85, 3.4, 6.55, 4.0)
    a.text(6.65, 3.1, "USB o Ethernet", fontsize=7, ha="left", va="center")
    caja(a, 6.55, 0.4, 3.25, 1.8, "Kria\n45a, corrector\ny formateador", gris="0.93", fs=7)
    flecha(a, 5.85, 2.5, 6.55, 1.4)
    a.text(4.1, 1.2, "AXI-Stream\n(cap. 49)", fontsize=7, ha="center")
    caja(a, 10.45, 2.1, 2.7, 1.6, "decodifica.py\nindicativo,\naltitud, CPR", fs=7)
    flecha(a, 9.8, 4.4, 10.45, 3.3)
    flecha(a, 9.8, 1.3, 10.45, 2.5)
    a.text(9.95, 1.2, "*8D…;", fontsize=7)
    caja(a, 13.5, 2.3, 1.55, 1.2, "tabla\ny mapa", fs=7)
    flecha(a, 13.15, 2.9, 13.5, 2.9)
    a.text(0.0, -0.15, "Gris: hardware. Medido aquí: el modelo y 50a con la grabación;\nla Pluto y la Kria quedan "
           "por comprobar en la placa.", fontsize=7, va="top")
    guardar(fig, "ruta", comas=False)


@figura
def mensaje_real():
    g = C.grabacion()
    m = g["m"]

    def calidad(f):
        t = f - 2 * 112 - 15
        return min(m[t + c] for c in M.PULSOS) / (1 + max(m[t + c] for c in M.SILENCIO))
    fin, h = max(((f, x) for f, x in g["buenos"] if len(x) == 28 and x.startswith("8D")),
                 key=lambda fx: calidad(fx[0]))
    t0 = fin - 2 * 112 - 15
    n = 16 + 2 * 20
    x = np.arange(-4, n)
    fig, a = plt.subplots(figsize=(5.4, 2.3))
    a.vlines(x * 0.5, 0, m[t0 + x], color="k", lw=1.2)
    a.axvspan(0, 8, color="0.92", lw=0)
    a.text(4, 1.08 * m[t0:t0 + n].max(), "preámbulo", ha="center")
    for c in M.PULSOS:
        a.plot(c * 0.5, m[t0 + c], "kv", ms=3)
    bits = M.bits_de_hex(h)
    for k in range(20):
        a.text(8.5 + k + 0.25, 1.08 * m[t0:t0 + n].max(), str(bits[k]), ha="center", fontsize=7)
        a.axvline(8 + k, color=G2, lw=0.3)
    a.set_xlabel("t (µs) desde el primer pulso; una barra por muestra de 0,5 µs")
    a.set_ylabel("magnitud max + min/2")
    a.set_ylim(0, 1.2 * m[t0:t0 + n].max())
    a.set_title(f"modes1.bin, muestra {t0}: {h[:8]}… (DF17, ICAO {h[2:8]})", fontsize=7)
    guardar(fig, "mensaje-real")


@figura
def deteccion():
    r = np.arange(8, 18.01, 1.0)
    rr = np.linspace(6, 18, 200)
    fig, a = plt.subplots(figsize=(5.0, 2.4))
    a.plot(rr, 100 * C.pmsg_teoria(rr), color=G1, lw=1.5, label="cota (1 − P$_b$)¹¹² (detector ideal)")
    for k, est in ((2, "^-"), (3, "s-"), (4, "o-"), (8, "d-")):
        a.plot(r, [100 * C.mensajes_modelo(float(x), k=k) for x in r], "k" + est, ms=3, mfc="white", lw=0.6,
               label=f"K = {k}")
    a.set_xlabel("ρ = A²/2σ² (dB)")
    a.set_ylabel("mensajes con síndrome cero (%)")
    a.legend(fontsize=7, loc="upper left")
    guardar(fig, "deteccion")


@figura
def mapa():
    g = C.grabacion()
    filas = [f for f in g["filas"] if "posicion" in f]
    la = np.array([f["posicion"][0] for f in filas])
    lo = np.array([f["posicion"][1] for f in filas])
    alt = np.array([f["altitud"] for f in filas])
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.4), gridspec_kw={"width_ratios": [1.1, 1]})
    a.plot(lo, la, "k.-", ms=2.5, lw=0.4)
    a.plot(lo[0], la[0], "ko", ms=4, mfc="white")
    a.text(lo[0] + 0.003, la[0], " primera", fontsize=7, va="center")
    a.text(lo[-1] + 0.003, la[-1], " última", fontsize=7, va="center")
    a.set_xlabel("longitud (°)")
    a.set_ylabel("latitud (°)")
    a.set_aspect(1 / np.cos(np.radians(la.mean())))
    av = next(iter(g["aviones"].values()))
    a.set_title(f"{av['indicativo']} ({next(iter(g['aviones']))})", fontsize=7)
    b.plot(range(len(alt)), alt, "k.", ms=2.5)
    b.set_xlabel("mensaje de posición n.º")
    b.set_ylabel("altitud (ft)")
    guardar(fig, "mapa")


@figura
def ondas_preambulo():
    ondas.dibujar("50a-adsb-preambulo", PNG / "50-ondas-preambulo.png",
                  [("clk", "reloj"), ("mag", "analogica"), ("det", "bit"), ("datos", "bit"), ("mitad", "bit"),
                   ("bit_ppm", "bit"), ("nbit", "bus")], desde=4, hasta=40, formato="d")


@figura
def ondas_fin():
    ondas.dibujar("50a-adsb-preambulo", PNG / "50-ondas-fin.png",
                  [("clk", "reloj"), ("mag", "analogica"), ("datos", "bit"), ("mitad", "bit"),
                   ("nbit", "bus"), ("msg_val", "bit")], desde=234, hasta=250, formato="d")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
