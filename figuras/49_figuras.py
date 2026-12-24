"""Figuras grandes del capítulo 49: la ruta de datos de la Pluto, el formato del bus LVDS, la arquitectura y el
diagrama de tiempos de 49a (traza evidencia/trazas/49a-lvds-iq-arranque.json), los espectros de los errores de
alineamiento, el rechazo de imagen, el presupuesto de caudal y una trama de ADS-B.
Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/44-<nombre>.png.
Uso: python figuras/49_figuras.py [nombre ...]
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

from calculos import cap49 as C  # noqa: E402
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
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"49-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1, ls="-"):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7, "ls": ls})


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.16, h, fc="0.6", ec="k", lw=0.6))


@figura
def pluto():
    fig, a = plt.subplots(figsize=(5.5, 3.6))
    a.set_xlim(-0.1, 12)
    a.set_ylim(0, 8)
    a.axis("off")
    a.add_patch(plt.Rectangle((1.95, 2.6), 9.95, 5.3, fc="none", ec="k", lw=0.6, ls="--"))
    a.text(2.05, 7.6, "Zynq XC7Z010 de la Pluto", fontsize=7)
    a.add_patch(plt.Rectangle((2.05, 4.95), 9.75, 2.5, fc="0.96", ec=G1, lw=0.5))
    a.text(2.15, 7.15, "lógica programable (projects/pluto)", fontsize=7, color=G1)
    caja(a, 0.0, 5.2, 1.7, 1.7, "AD9363\n2 × 2\n12 bits", gris="0.88")
    a.text(0.0, 7.2, "antenas\nRx y Tx", fontsize=7)
    flecha(a, 1.7, 6.5, 2.2, 6.5)
    flecha(a, 2.2, 5.6, 1.7, 5.6)
    caja(a, 2.2, 5.15, 1.9, 1.8, "axi_ad9361\ninterfaz\nCMOS")
    caja(a, 4.4, 6.1, 2.2, 0.85, "rx_fir_decimator\n↓8", gris="0.92")
    caja(a, 4.4, 5.15, 2.2, 0.85, "tx_fir_interpolator\n↑8", gris="0.92")
    caja(a, 6.9, 6.1, 1.9, 0.85, "util_cpack2")
    caja(a, 6.9, 5.15, 1.9, 0.85, "util_upack2")
    caja(a, 9.1, 5.15, 2.5, 1.8, "axi_dmac\nRx y Tx")
    for x0, x1, y in ((4.1, 4.4, 6.52), (6.6, 6.9, 6.52), (8.8, 9.1, 6.52)):
        flecha(a, x0, y, x1, y)
    for x0, x1, y in ((9.1, 8.8, 5.57), (6.9, 6.6, 5.57), (4.4, 4.1, 5.57)):
        flecha(a, x0, y, x1, y)
    caja(a, 2.2, 2.85, 4.4, 1.5, "Cortex-A9: Linux,\ncontrolador IIO e iiod", gris="0.88")
    caja(a, 9.1, 2.85, 2.5, 1.5, "DDR3L\n512 MB")
    flecha(a, 10.35, 5.15, 10.35, 4.35)
    flecha(a, 9.1, 3.6, 6.6, 3.6)
    caja(a, 2.2, 0.1, 3.6, 1.7, "PC: libiio,\npyadi-iio, GNU Radio", gris="0.92")
    caja(a, 7.0, 0.1, 4.6, 1.7, "Kria KV260 o KR260:\nlibiio y DMA a su lógica")
    flecha(a, 4.0, 2.85, 4.0, 1.8)
    flecha(a, 5.8, 2.85, 7.6, 1.8, ls="--")
    a.text(4.1, 2.2, "USB 2.0", fontsize=7)
    a.text(6.9, 2.3, "USB o Ethernet", fontsize=7)
    guardar(fig, "pluto", comas=False)


@figura
def trama():
    fig, axs = plt.subplots(2, 1, figsize=(5.4, 2.5))
    for a, dos, tit in ((axs[0], 0, "1R1T: 2 ciclos de DATA_CLK por muestra"),
                        (axs[1], 1, "2R2T: 4 ciclos de DATA_CLK por muestra de los dos canales")):
        w, f = C.LVDS.palabras([(0, 0, 0, 0)], dos)
        n = len(w)
        et = (["I MSB", "Q MSB", "I LSB", "Q LSB"] if not dos else
              ["I1 MSB", "Q1 MSB", "I1 LSB", "Q1 LSB", "I2 MSB", "Q2 MSB", "I2 LSB", "Q2 LSB"])
        xs, ys = [], []
        for k in range(n // 2):
            xs += [k, k, k + 0.5, k + 0.5, k + 1]
            ys += [2.6, 3.2, 3.2, 2.6, 2.6]
        a.plot(xs, ys, "k", lw=0.6)
        for k in range(n):
            a.add_patch(plt.Polygon([(k * 0.5 + .03, 1.75), (k * 0.5 + .08, 2.2), (k * 0.5 + .45, 2.2),
                                     (k * 0.5 + .5, 1.75), (k * 0.5 + .45, 1.3), (k * 0.5 + .08, 1.3)],
                                    fc="0.92" if "Q" in et[k] else "white", ec="k", lw=0.5))
            a.text(k * 0.5 + 0.26, 1.75, et[k], ha="center", va="center", fontsize=7)
        fx, fy = [], []
        for k in range(n):
            fx += [k * 0.5, k * 0.5 + 0.5]
            fy += [0.2 + 0.6 * f[k]] * 2
        a.plot(fx, fy, "k", lw=0.8)
        a.text(-0.08, 2.9, "DATA_CLK", ha="right", va="center", fontsize=7)
        a.text(-0.08, 1.75, "Rx_D[5:0]", ha="right", va="center", fontsize=7)
        a.text(-0.08, 0.5, "Rx_FRAME", ha="right", va="center", fontsize=7)
        a.set_title(tit, fontsize=7, loc="left")
        a.set_xlim(-1.0, 4.3)
        a.set_ylim(0, 3.4)
        a.axis("off")
    guardar(fig, "trama", comas=False)


@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.5, 2.6))
    a.set_xlim(0, 13.2)
    a.set_ylim(-0.2, 5)
    a.axis("off")
    a.text(0.0, 4.3, "tras los IDDR", fontsize=7, color=G1)
    for y, t in ((3.4, "d_r"), (2.8, "d_f"), (2.2, "fr_r"), (1.6, "fr_f")):
        a.text(0.0, y, t, fontsize=7, va="center")
        flecha(a, 0.6, y, 1.2, y)
    registro(a, 1.2, 1.3, 2.4)
    caja(a, 1.7, 2.95, 1.6, 0.8, "bajada\nanterior")
    registro(a, 3.45, 2.95, 0.8)
    caja(a, 4.0, 1.5, 2.3, 2.25, "par alineado\nfase 0: {r, f}\nfase 1: {p_f, r}", gris="0.92")
    caja(a, 3.6, -0.1, 3.1, 1.1, "¿la trama sube\ndentro del par?\nsí: fase ← ¬fase")
    flecha(a, 5.15, 1.0, 5.15, 1.5)
    registro(a, 6.5, 1.3, 2.4)
    caja(a, 7.0, 2.45, 2.9, 1.3, "posición 0–3\ninicio = fa ∧ ¬fb_ant\ncomprueba la trama")
    caja(a, 7.0, 0.9, 2.9, 1.3, "MSB → im, qm\nLSB → {im, a}, {qm, b}", gris="0.92")
    registro(a, 10.1, 0.9, 2.85)
    for x, et in ((1.3, "etapa 1"), (6.6, "etapa 2"), (10.2, "etapa 3")):
        a.text(x, 4.0, et, fontsize=7, ha="center")
    for y, t in ((3.4, "i0, q0, i1, q1"), (2.6, "val"), (1.8, "err"), (1.2, "eng")):
        flecha(a, 10.3, y, 10.9, y)
        a.text(11.0, y, t, fontsize=7, va="center")
    flecha(a, 1.4, 2.5, 1.7, 3.3)
    flecha(a, 1.4, 2.5, 4.0, 2.5)
    flecha(a, 3.6, 3.35, 4.0, 3.35)
    flecha(a, 6.3, 2.6, 6.5, 2.6)
    flecha(a, 6.7, 2.6, 7.0, 3.0)
    flecha(a, 6.7, 2.0, 7.0, 1.6)
    flecha(a, 9.9, 1.6, 10.1, 1.6)
    flecha(a, 9.9, 3.1, 10.1, 3.1)
    guardar(fig, "arquitectura", comas=False)


@figura
def ondas_lvds():
    ondas.dibujar("49a-lvds-iq-arranque", PNG / "49-ondas-lvds.png",
                  [("clk", "reloj"), ("rst", "bit"), ("fr_r", "bit"), ("fr_f", "bit"), ("d_r", "bus"),
                   ("d_f", "bus"), ("fase", "bit"), ("eng", "bit"), ("val", "bit"), ("i0", "bus"),
                   ("q0", "bus")], desde=0, hasta=30, ancho_in=5.4, formato="d")


@figura
def desalineado():
    n, k = 4096, 300
    i, q = C.tono(n, k)
    casos = [("bien alineado (49a)", i, q),
             ("una palabra tarde, sin mirar Rx_FRAME", *C.desentrama_ciego(i, q, 1)),
             ("dos palabras tarde: mitades de muestras vecinas", *C.desentrama_ciego(i, q, 2)),
             ("I y Q intercambiadas", q, i)]
    fig, axs = plt.subplots(4, 1, figsize=(5.4, 4.6), sharex=True)
    f = np.fft.fftshift(np.fft.fftfreq(len(i)))
    for a, (tit, ii, qq) in zip(axs, casos):
        d = np.fft.fftshift(C.espectro_db(np.asarray(ii), np.asarray(qq)))
        ff = np.fft.fftshift(np.fft.fftfreq(len(d)))
        a.plot(ff, np.maximum(d, -100), "k", lw=0.5)
        a.axvline(k / n, color=G1, lw=0.5, ls=":")
        a.set_ylim(-100, 5)
        a.set_ylabel("dB")
        a.set_title(tit, fontsize=7, loc="left")
    axs[-1].set_xlabel("f / fs (el tono enviado está en la línea de puntos)")
    guardar(fig, "desalineado")


@figura
def imagen():
    fig, a = plt.subplots(figsize=(5.2, 2.6))
    n = 1024
    for k, est in ((32, "k"), (128, G1)):
        i, q = C.tono(n, k)
        x = i + 1j * np.roll(q, 1)
        d = np.fft.fftshift(20 * np.log10(np.abs(np.fft.fft(x)) / n / 1800 + 1e-9))
        f = np.fft.fftshift(np.fft.fftfreq(n))
        a.plot(f, np.maximum(d, -120), color=est, lw=0.6,
               label=f"tono en fs/{n // k}")
        a.plot([-k / n], [-C.rechazo_teo(k / n)], "o", color=est, mfc="white", ms=4)
    a.set_xlabel("f / fs")
    a.set_ylabel("dB respecto del tono")
    a.set_ylim(-125, 8)
    a.legend(loc="upper left")
    a.text(0.22, -30, "círculos: altura de la imagen\nsegún la ecuación", fontsize=7)
    guardar(fig, "imagen")


@figura
def caudal():
    fig, a = plt.subplots(figsize=(5.2, 2.6))
    fs = np.logspace(-1, np.log10(61.44), 200)
    for nc, est in ((1, "-"), (2, "--")):
        a.loglog(fs, 32 * nc * fs, "k", ls=est, label=f"{nc} canal{'es' if nc > 1 else ''} al PC")
    a.loglog(fs, 32 * fs / C.DECIM, color=G1, label="1 canal con el diezmador ×8 en la PL")
    a.axhline(480, color="k", lw=0.5, ls=":")
    a.text(0.12, 540, "USB 2.0 nominal", fontsize=7)
    a.axhline(128, color=G1, lw=0.5, ls=":")
    a.text(0.12, 145, "4 MS/s sin pérdidas, según ADI", fontsize=7, color=G1)
    a.axvline(2, color=G2, lw=0.5)
    a.text(0.75, 3000, "ADS-B, 2 MS/s", fontsize=7)
    a.set_xlabel("fs del AD9363 (MS/s)")
    a.set_ylabel("caudal (Mbit/s)")
    a.legend(loc="lower right")
    guardar(fig, "caudal", comas=False)


@figura
def adsb():
    env, bits = C.adsb_muestras(fs=2e6)
    rng = np.random.default_rng(44)
    n = len(env)
    x = env * np.exp(1j * 0.7) + 0.08 * (rng.standard_normal(n) + 1j * rng.standard_normal(n))
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.4, 3.0))
    t = np.arange(n) / 2
    a.step(t, np.abs(x), "k", where="post", lw=0.5)
    a.set_xlim(0, 120)
    a.set_ylabel("|x|")
    a.set_title("trama completa: 8 µs de preámbulo y 112 bits (ejemplo de Sun, 2021)", fontsize=7, loc="left")
    m = 48
    b.step(t[:m], np.abs(x[:m]), "k", where="post", lw=0.7)
    b.plot(t[:m], np.abs(x[:m]), "k.", ms=3)
    for p in (0, 1, 3.5, 4.5):
        b.axvspan(p, p + 0.5, color="0.9")
    for k in range(16):
        b.text(8 + k + 0.5, 1.25, bits[k], ha="center", fontsize=7)
    b.text(0.2, 1.25, "preámbulo", fontsize=7)
    b.set_xlim(0, 24)
    b.set_ylim(0, 1.45)
    b.set_xlabel("tiempo (µs); dos muestras por µs")
    b.set_ylabel("|x|")
    guardar(fig, "adsb")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
