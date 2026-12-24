"""Figuras grandes del capítulo 4: formatos y anchuras, arquitectura de 04a, histogramas y deriva del redondeo,
saturación frente a vuelta y el diagrama de tiempos de la traza del banco (evidencia/trazas/04a-coma-fija-latencia).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/04-<nombre>.png.
Uso: python figuras/04_figuras.py [nombre ...]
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

from calculos import cap04 as C  # noqa: E402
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
    fig.savefig(PNG / f"04-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


# ---------------------------------------------------------------- formatos y anchuras
def bits(a, y, desde, hasta, punto, texto, signo=True, gris="white"):
    """Una fila de casillas de bit con pesos de 2^desde a 2^hasta; la coma va entre el peso 0 y el −1."""
    for p in range(desde, hasta + 1):
        x = -p
        fc = "0.55" if (signo and p == hasta) else gris
        a.add_patch(plt.Rectangle((x - 0.5, y - 0.35), 1, 0.7, fc=fc, ec="k", lw=0.4))
    if punto:
        a.plot(0.5, y - 0.3, "ko", ms=2.5)
    a.text(-hasta - 1.2, y, texto, ha="right", va="center", fontsize=7)


@figura
def formatos():
    fig, a = plt.subplots(figsize=(5.4, 2.5))
    bits(a, 5, -15, 0, True, "a: Q1.15")
    bits(a, 4, -12, 3, True, "b: Q4.12")
    bits(a, 2.7, -27, 4, True, "a·b: Q5.27")
    bits(a, 1.4, -15, 0, True, "y: Q1.15")
    a.add_patch(plt.Rectangle((15.5, 0.85), 12, 2.25, fc="none", ec="k", lw=0.6, ls=":"))
    a.text(21.5, 0.55, "se redondean: k = 12", ha="center", fontsize=7)
    a.add_patch(plt.Rectangle((-4.5, 2.3), 4, 0.8, fc="none", ec="k", lw=0.6, ls="--"))
    a.text(-2.5, 0.55, "saturar", ha="center", fontsize=7)
    a.axvline(0.5, color=G1, lw=0.5, ls=":")
    a.text(0.7, 5.75, "coma", fontsize=7)
    for p, et in ((4, "2⁴"), (0, "2⁰"), (-15, "2⁻¹⁵"), (-27, "2⁻²⁷")):
        a.text(-p, 6.25, et, ha="center", fontsize=7)
    a.text(-9, 0.0, "gris oscuro: bit de signo (peso negativo)", fontsize=7, ha="left")
    a.set_xlim(-15, 28.5)
    a.set_ylim(-0.4, 6.7)
    a.axis("off")
    guardar(fig, "formatos", comas=False)


# ---------------------------------------------------------------- arquitectura
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.1))
    a.set_xlim(0, 12.8)
    a.set_ylim(0.1, 4.6)
    a.axis("off")
    a.text(0.0, 3.4, "a", va="center")
    a.text(0.0, 2.6, "b", va="center")
    flecha(a, 0.3, 3.4, 0.9, 3.4)
    flecha(a, 0.3, 2.6, 0.9, 2.6)
    registro(a, 0.9, 2.2, 1.6)
    flecha(a, 1.08, 3.0, 1.5, 3.0)
    caja(a, 1.5, 2.2, 1.7, 1.6, "×\nWA·WB\n(DSP)", gris="0.9", fs=7)
    registro(a, 3.35, 2.2, 1.6)
    flecha(a, 3.53, 3.0, 4.0, 3.0)
    a.text(3.45, 3.95, "WA+WB bits", fontsize=7)
    caja(a, 4.0, 2.2, 1.6, 1.6, "+ desvío\nsegún\nmodo", fs=7)
    flecha(a, 5.6, 3.0, 6.0, 3.0)
    caja(a, 6.0, 2.2, 1.5, 1.6, ">>> k\n(cables)", fs=7)
    flecha(a, 7.5, 3.0, 7.9, 3.0)
    caja(a, 7.9, 2.2, 1.9, 1.6, "¿bits altos =\nsigno? si no:\nMAX/MIN o\nvuelta", fs=7)
    registro(a, 9.95, 2.2, 1.6)
    flecha(a, 10.13, 3.4, 10.8, 3.4)
    flecha(a, 10.13, 2.6, 10.8, 2.6)
    a.text(10.9, 3.4, "y", va="center")
    a.text(10.9, 2.6, "desb", va="center")
    a.text(4.0, 1.65, "modo, sat y la validez viajan en registros paralelos", fontsize=7)
    for x, tx in ((1.0, "etapa 1\nentrada"), (2.7, "etapa 2\nproducto"), (7.0, "etapa 3\nredondeo y saturación")):
        a.text(x, 4.15, tx, ha="center", fontsize=7)
    a.text(6.4, 1.05, "rectángulo gris = registro; latencia de 3 ciclos de val_ent a val_sal", ha="center",
           fontsize=7)
    a.text(6.4, 0.5, "el desvío es 0, ½ LSB, ½ LSB − 1 + bit k, o ½ LSB − signo: los cuatro modos",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- redondeo: histogramas y deriva
@figura
def histogramas():
    fig, ejes = plt.subplots(1, 4, figsize=(5.4, 1.7), sharey=True)
    for m, a in enumerate(ejes):
        e = C.errores(m, n=100_000)
        a.hist(e, bins=32, range=(-1, 1), density=True, color=G2, ec="k", lw=0.3)
        a.plot([np.mean(e)] * 2, [0, 1.15], color="k", lw=0.9)
        a.set_title(C.MODOS[m], fontsize=7)
        a.set_xlabel("error (LSB)")
        a.set_xlim(-1.05, 1.05)
        a.text(0, 1.42, f"media {coma(round(float(np.mean(e)), 4))}", fontsize=7, va="top", ha="center")
    ejes[0].set_ylabel("densidad")
    ejes[0].set_ylim(0, 1.45)
    guardar(fig, "histogramas")


@figura
def deriva():
    d = C.deriva()
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.0))
    n = np.arange(1, len(d[0]) + 1)
    estilos = {0: ("k", "-"), 1: ("k", "--"), 2: (G1, "-"), 3: (G1, ":")}
    for m in range(4):
        a.plot(n, d[m], color=estilos[m][0], ls=estilos[m][1], label=C.MODOS[m])
    a.set_xlabel("muestras sumadas")
    a.set_ylabel("error acumulado (LSB)")
    a.legend(loc="lower left")
    for m in (2, 3):
        b.plot(n, d[m], color=estilos[m][0], ls=estilos[m][1], label=C.MODOS[m])
    b.plot(n, np.sqrt(3 * n / 32), color=G2, lw=0.6)
    b.plot(n, -np.sqrt(3 * n / 32), color=G2, lw=0.6)
    b.set_xlabel("muestras sumadas")
    b.set_title("solo los insesgados; gris: ±√(3n/32)", fontsize=7)
    b.legend(loc="lower left")
    guardar(fig, "deriva")


# ---------------------------------------------------------------- saturación
@figura
def saturacion():
    x, ideal, sat, vuelta = C.seno_saturado()
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.0), gridspec_kw={"width_ratios": [1.2, 1]})
    k = np.arange(0, 230)
    a.plot(k, ideal[k] / 32768, color=G2, lw=2, label="ideal (1,3·x)")
    a.plot(k, vuelta[k] / 32768, color=G1, lw=0.7, label="da la vuelta")
    a.plot(k, sat[k] / 32768, color="k", lw=0.9, label="satura")
    a.set_xlabel("muestra")
    a.set_ylabel("y (fondo de escala = 1)")
    a.set_ylim(-1.5, 2.3)
    a.legend(loc="upper center", ncol=3, fontsize=7)
    w = np.hanning(len(x))
    for y, col, nombre in ((vuelta, G1, "da la vuelta"), (sat, "k", "satura")):
        Y = np.abs(np.fft.rfft(y * w))
        b.plot(20 * np.log10(Y / Y.max() + 1e-12), color=col, lw=0.6, label=nombre)
    b.set_xlim(0, 700)
    b.set_ylim(-110, 5)
    b.set_xlabel("bin de la FFT (tono en el 37)")
    b.set_ylabel("dB")
    b.legend(loc="upper right")
    guardar(fig, "saturacion")


# ---------------------------------------------------------------- diagrama de tiempos
@figura
def ondas_04a():
    ondas.dibujar("04a-coma-fija-latencia", PNG / "04-ondas.png",
                  [("clk", "reloj"), ("val_ent", "bit"), ("a", "bus"), ("b", "bus"), ("modo", "bus"),
                   ("sat", "bit"), ("val_sal", "bit"), ("y", "bus"), ("desb", "bit")],
                  desde=2, hasta=18, ancho_in=5.4, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
