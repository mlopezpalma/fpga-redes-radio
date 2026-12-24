"""Figuras grandes del capítulo 57: el flujo de hls4ml, el plegado, la arquitectura de 57a, los
barridos medidos con Vitis HLS (ReuseFactor y bits), la comparación con el RTL a mano de 53a y el
diagrama de tiempos de la traza del banco (evidencia/trazas/57a-mlp-caudal.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/51-<nombre>.png.
Uso: python figuras/57_figuras.py [nombre ...]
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

from calculos import cap57 as C  # noqa: E402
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
            if comas and a.get_xscale() == "linear" and not getattr(a, "etiquetas_x", False):
                a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
            if comas and a.get_yscale() == "linear":
                a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.4)
    fig.savefig(PNG / f"57-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h, w=0.16):
    a.add_patch(plt.Rectangle((x, y), w, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.12):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, (y0 + y1) / 2 + dy, texto, ha="center", fontsize=7)


# ---------------------------------------------------------------- el flujo
@figura
def flujo():
    fig, a = plt.subplots(figsize=(5.4, 3.0))
    a.set_xlim(0, 12)
    a.set_ylim(0, 6.6)
    a.axis("off")
    caja(a, 0.1, 5.1, 2.6, 1.2, "PyTorch\nentrena.py\n(coma flotante)", gris="0.92")
    caja(a, 3.4, 5.1, 3.6, 1.2, "hls4ml\nconfig: ReuseFactor,\nStrategy, ap_fixed<W,I>")
    caja(a, 7.7, 5.1, 4.2, 1.2, "C++ con las plantillas\nnnet_utils (myproject.cpp)\nhm.predict(): simulación en C")
    flecha(a, 2.7, 5.7, 3.4, 5.7)
    flecha(a, 7.0, 5.7, 7.7, 5.7)
    caja(a, 7.7, 3.0, 4.2, 1.3, "Vitis HLS 2024.2\ncsynth para el K26\nlatencia, II, recursos", gris="0.92")
    flecha(a, 9.8, 5.1, 9.8, 4.3)
    caja(a, 3.4, 3.0, 3.6, 1.3, "RTL generado\nVerilog y VHDL\n+ envoltorio")
    flecha(a, 7.7, 3.65, 7.0, 3.65)
    caja(a, 0.1, 0.4, 3.6, 1.5, "banco cocotb\nIcarus y GHDL\nbit a bit contra modelo.py")
    caja(a, 4.3, 0.4, 3.4, 1.5, "yosys y nextpnr\n7 familias;\nVivado en el K26")
    caja(a, 8.3, 0.4, 3.6, 1.5, "modelo.py en enteros\n(la especificación)", gris="0.92")
    flecha(a, 4.3, 3.0, 2.2, 1.9)
    flecha(a, 5.6, 3.0, 5.8, 1.9)
    a.annotate("", (10.1, 1.9), (10.1, 5.1), arrowprops={"arrowstyle": "<->", "lw": 0.7, "ls": "--"})
    a.text(10.25, 2.4, "mismos\nlogits", fontsize=7)
    guardar(fig, "flujo", comas=False)


# ---------------------------------------------------------------- plegado
@figura
def plegado():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.6))
    for ax in (a, b):
        ax.set_xlim(0, 6)
        ax.set_ylim(0, 6.2)
        ax.axis("off")
    a.set_title("R = 1: un multiplicador por peso", fontsize=7.5)
    for k in range(4):
        y = 4.9 - 1.15 * k
        a.text(0.1, y + 0.3, f"$x_{k + 1}$", fontsize=7.5)
        caja(a, 0.8, y, 1.5, 0.6, f"× $w_{{j{k + 1}}}$", fs=7)
        flecha(a, 0.45, y + 0.3, 0.8, y + 0.3)
        flecha(a, 2.3, y + 0.3, 3.2, 3.2 + 0.3 * (1.5 - k) / 1.5)
    caja(a, 3.2, 2.5, 1.2, 1.5, "árbol\nde\nsumas", fs=7)
    registro(a, 4.6, 2.5, 1.5)
    flecha(a, 4.76, 3.25, 5.6, 3.25)
    a.text(5.2, 3.45, "$y_j$", fontsize=7.5)
    a.text(0.1, 0.2, "constantes: sumas y desplazamientos;\n1 ciclo por imagen", fontsize=7)
    b.set_title("R = 4: un multiplicador usado 4 veces", fontsize=7.5)
    caja(b, 0.1, 4.0, 1.5, 1.4, "ROM\nde pesos\n(BRAM)", gris="0.92", fs=7)
    caja(b, 0.1, 1.8, 1.5, 1.4, "x₁…x₄\nselector\nk", fs=7)
    caja(b, 0.1, 0.3, 1.5, 0.9, "contador\nk = 0…3", fs=7)
    flecha(b, 0.85, 1.2, 0.85, 1.8)
    b.annotate("", (1.6, 4.3), (1.6, 1.0), arrowprops={"arrowstyle": "->", "lw": 0.6, "ls": ":"})
    caja(b, 2.3, 2.8, 1.0, 0.9, "×", fs=9)
    flecha(b, 1.6, 4.7, 2.5, 3.7, "$w_{jk}$", dy=0.2)
    flecha(b, 1.6, 2.5, 2.4, 2.8, "$x_k$", dy=-0.35)
    caja(b, 3.7, 2.8, 0.9, 0.9, "+", fs=9)
    flecha(b, 3.3, 3.25, 3.7, 3.25)
    registro(b, 4.8, 2.8, 0.9)
    b.plot([4.96, 5.2, 5.2, 4.15, 4.15], [3.25, 3.25, 2.3, 2.3, 2.8], "k", lw=0.7)
    flecha(b, 5.2, 3.25, 5.8, 3.25)
    b.text(5.45, 3.45, "$y_j$", fontsize=7.5)
    b.text(3.6, 1.6, "acumulador:\n4 ciclos por imagen", fontsize=7)
    guardar(fig, "plegado", comas=False)


# ---------------------------------------------------------------- arquitectura de 57a
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.set_xlim(-0.6, 15.25)
    a.set_ylim(0, 6.2)
    a.axis("off")
    a.text(-0.6, 3.3, "x: 64 ×\n5 bits", fontsize=7, va="center")
    flecha(a, 0.45, 3.3, 0.95, 3.3)
    caja(a, 0.95, 1.3, 4.8, 4.0, "", gris="0.96")
    a.text(3.35, 4.95, "capa 1 (dense_resource)", ha="center", fontsize=7)
    caja(a, 1.1, 3.5, 2.0, 1.1, "ROM W1\n8 palabras\nde 958 bits", gris="0.88", fs=7)
    caja(a, 1.1, 1.6, 2.0, 1.1, "8 selectores\nde x\n(5 bits)", fs=7)
    caja(a, 3.4, 2.5, 2.2, 1.3, f"{C.CEN['recursos']['dsp'] - 10} DSP\n+ 60 en LUT\n16 acumul.", fs=7)
    flecha(a, 3.1, 4.0, 3.5, 3.8)
    flecha(a, 3.1, 2.1, 3.5, 2.5)
    registro(a, 5.9, 2.5, 1.3)
    caja(a, 6.3, 2.5, 1.4, 1.3, "ReLU\ntrunca y\nsatura", fs=7)
    caja(a, 8.05, 2.7, 0.9, 0.9, "FIFO\n2", fs=7)
    flecha(a, 7.7, 3.15, 8.05, 3.15)
    caja(a, 9.15, 1.3, 4.3, 4.0, "", gris="0.96")
    a.text(11.3, 4.95, "capa 2 (dense_resource)", ha="center", fontsize=7)
    caja(a, 9.3, 3.5, 1.8, 1.1, "ROM W2\n8 palabras", gris="0.88", fs=7)
    caja(a, 11.3, 2.5, 2.0, 1.3, "10 DSP\n+ 10 en LUT\n10 acumul.", fs=7)
    flecha(a, 8.95, 3.15, 9.4, 3.0)
    flecha(a, 11.1, 4.0, 11.4, 3.8)
    registro(a, 13.6, 2.5, 1.3)
    flecha(a, 13.78, 3.15, 14.15, 3.15)
    a.text(14.2, 3.15, "z: 10 ×\n21 bits", fontsize=7, va="center")
    a.text(7.35, 0.5, f"R = 8: cada capa tarda 8 ciclos; las dos trabajan a la vez (DATAFLOW): II = 8, "
           f"latencia {C.CEN['latencia_ciclos']} ciclos", ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- barrido de R medido
@figura
def rf_medido():
    fig, ax = plt.subplots(1, 3, figsize=(5.4, 2.2))
    R = list(C.R_RES)
    Rl = list(C.R_LAT)
    a, b, c = ax
    a.plot(Rl, [C.rf("latency", r)["recursos"]["lut"] / 1000 for r in Rl], "s-", mfc="white", mec="k",
           color=G1, ms=3, label="Latency")
    a.plot(R, [C.rf("resource", r)["recursos"]["lut"] / 1000 for r in R], "ko-", ms=3, label="Resource")
    a.set_ylabel("miles de LUT")
    a.legend(loc="center right", fontsize=7)
    b.plot(R, [C.rf("resource", r)["recursos"]["dsp"] for r in R], "ko-", ms=3, label="DSP")
    b.plot(R, [C.rf("resource", r)["recursos"]["bram_18k"] for r in R], "^-", color=G1, ms=3,
           label="BRAM 18K")
    b.set_yscale("log")
    b.legend(loc="upper right", fontsize=7)
    c.plot(R, [C.rf("resource", r)["latencia_ciclos"] for r in R], "ko-", ms=3, label="latencia")
    c.plot(R, [C.rf("resource", r)["intervalo"] for r in R], "^-", color=G1, ms=3, label="II")
    c.set_yscale("log")
    c.set_ylabel("ciclos")
    c.legend(loc="upper left", fontsize=7)
    for x in ax:
        x.set_xscale("log", base=2)
        x.set_xticks(Rl, [str(r) for r in Rl], fontsize=7)
        x.set_xlabel("ReuseFactor R")
    guardar(fig, "rf-medido")


# ---------------------------------------------------------------- precisión
@figura
def precision():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.2))
    Ws = list(range(4, 17))
    pr = [100 * C.EXA["por_bits"][str(W)]["prec"] for W in Ws]
    a.plot(Ws, pr, "ko-", ms=3, label="modelo en enteros")
    hw = [W for W in Ws if "iguales_hls4ml" in C.EXA["por_bits"][str(W)]]
    a.plot(hw, [100 * C.EXA["por_bits"][str(W)]["prec"] for W in hw], "s", mfc="none", mec="k", ms=6,
           label="= simulación de hls4ml")
    a.axhline(100 * C.EXA["prec_float"], color=G1, ls="--", lw=0.7, label="coma flotante")
    a.set_ylim(90, 98)
    a.set_xlabel("bits W de pesos y activaciones")
    a.set_ylabel("exactitud (%)")
    a.legend(loc="lower right", fontsize=7)
    Wb = [4, 6, 8, 10, 12, 16]
    lut = [C.BITS[f"bits-w{W}"]["recursos"]["lut"] / 1000 for W in Wb]
    dsp = [C.BITS[f"bits-w{W}"]["recursos"]["dsp"] for W in Wb]
    b.plot(Wb, lut, "ko-", ms=3, label="miles de LUT")
    b2 = b.twinx()
    b2.plot(Wb, dsp, "^--", color=G1, ms=3, label="DSP")
    b2.spines[["top"]].set_visible(False)
    b2.set_ylabel("DSP")
    b.set_xlabel("bits W (R = 1, Latency)")
    b.set_ylabel("miles de LUT")
    b.legend(loc="upper left", fontsize=7)
    b2.legend(loc="center left", fontsize=7)
    guardar(fig, "precision")


# ---------------------------------------------------------------- 53a: hls4ml frente al RTL a mano
@figura
def comparacion_48():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3))
    e3, e7 = C.M48["mlp48-rf3136"], C.M48["mlp48-rf784"]
    h48 = C.P48["ciclos_por_imagen"][0] if C.P48 else None
    nombres = ["53a a mano\nP = 8", "hls4ml\nR = 3136", "hls4ml\nR = 784"]
    lat = [h48, e3["latencia_ciclos"], e7["latencia_ciclos"]]
    ii = [h48, e3["intervalo"], e7["intervalo"]]
    x = np.arange(3)
    a.bar(x - 0.18, lat, 0.36, color="0.3", label="latencia")
    a.bar(x + 0.18, ii, 0.36, color=G2, label="ciclos entre imágenes")
    a.set_xticks(x, nombres, fontsize=7)
    a.etiquetas_x = True
    a.set_ylabel("ciclos")
    a.set_ylim(0, 4500)
    a.legend(loc="upper center", fontsize=7, ncol=2)
    k48 = C.B48.get("sintesis", {}).get("kria", {}).get("recursos")
    rec = ["lut", "ff", "dsp", "bram_18k"]
    et = ["LUT/1000", "FF/1000", "DSP", "BRAM 18K"]
    v3 = [e3["recursos"]["lut"] / 1000, e3["recursos"]["ff"] / 1000, e3["recursos"]["dsp"],
          e3["recursos"]["bram_18k"]]
    xx = np.arange(4)
    if k48:
        vh = [k48["lut"] / 1000, k48["ff"] / 1000, k48["dsp"], k48["bram"]]
        b.bar(xx - 0.18, vh, 0.36, color="0.3", label="53a (Vivado rutado)")
        b.bar(xx + 0.18, v3, 0.36, color=G2, label="hls4ml R = 3136 (csynth)")
    else:
        b.bar(xx, v3, 0.5, color=G2, label="hls4ml R = 3136 (csynth)")
    b.set_xticks(xx, et, fontsize=7)
    b.etiquetas_x = True
    b.set_ylim(0, 1.3 * b.get_ylim()[1])
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "comparacion-48")


# ---------------------------------------------------------------- diagrama de tiempos
@figura
def ondas_caudal():
    ondas.dibujar("57a-mlp-caudal", PNG / "57-ondas.png",
                  [("clk", "reloj"), ("rst", "bit"), ("x_valido", "bit"), ("x_listo", "bit"),
                   ("z_valido", "bit")], desde=0, hasta=44, ancho_in=5.2)


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
