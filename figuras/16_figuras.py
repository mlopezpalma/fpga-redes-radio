"""Figuras grandes del capítulo 16: las celdas lógicas de cuatro fabricantes, el flujo abierto de Gowin con
Apicula, las tramas del bitstream de las Tang Nano, la regla de Rent de cinco diseños, la arquitectura de
16a-correlador, su diagrama de tiempos (evidencia/trazas/16a-correlador.json), la detección en el modelo y los
recursos por familia. Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/16-<nombre>.png.
Uso: python figuras/16_figuras.py [nombre ...]
"""
import math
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

from calculos import cap16 as C  # noqa: E402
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
    fig.savefig(PNG / f"16-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5, **kw):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.06",
                               fc=gris, ec="k", lw=0.7, **kw))
    if texto:
        a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h, w=0.16):
    a.add_patch(plt.Rectangle((x, y), w, h, fc="0.55", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", xy=(x1, y1), xytext=(x0, y0),
               arrowprops={"arrowstyle": "->", "lw": 0.7, "shrinkA": 0, "shrinkB": 0})


# ---------------------------------------------------------------- celdas
@figura
def celdas():
    fig, ejes = plt.subplots(1, 4, figsize=(5.4, 2.2))
    tit = ["Gowin: CLS", "Efinix: XLR", "GateMate: CPE", "PolarFire: LE"]
    for a, t in zip(ejes, tit):
        a.set_xlim(0, 2)
        a.set_ylim(0, 2.6)
        a.axis("off")
        a.set_title(t, fontsize=7.5)
    a = ejes[0]                       # dos LUT4, dos biestables, modo ALU; dos LUT4 → LUT5
    for y in (1.45, 0.35):
        caja(a, 0.15, y, 0.7, 0.6, "LUT4")
        registro(a, 1.35, y + 0.1, 0.4)
        flecha(a, 0.85, y + 0.3, 1.35, y + 0.3)
    caja(a, 0.95, 1.05, 0.35, 0.3, "MUX", fs=7)
    a.text(1.0, 2.25, "2 LUT4 + 2 FF\nmodos lógica, ALU,\nROM y SRAM", ha="center", fontsize=7)
    a.text(1.0, 0.05, "dos LUT4 + MUX = LUT5", ha="center", fontsize=7)
    a = ejes[1]                       # la misma celda: lógica o conmutador de rutado
    caja(a, 0.25, 1.35, 1.5, 0.6, "LUT4 / sumador\n/ registro")
    caja(a, 0.25, 0.35, 1.5, 0.6, "conmutador\nde rutado", gris="0.85")
    a.text(1.0, 1.08, "o bien", ha="center", fontsize=7)
    a.text(1.0, 2.25, "Efinity decide\nel papel de cada celda", ha="center", fontsize=7)
    a = ejes[2]                       # árbol de LUT2: una función de 8 entradas o dos de 4
    for i in range(4):
        caja(a, 0.1, 0.35 + 0.42 * i, 0.4, 0.32, "L2", fs=7)
    for i in range(2):
        caja(a, 0.7, 0.56 + 0.84 * i, 0.4, 0.32, "L2", fs=7)
        flecha(a, 0.5, 0.51 + 0.84 * i, 0.7, 0.66 + 0.84 * i)
        flecha(a, 0.5, 0.93 + 0.84 * i, 0.7, 0.78 + 0.84 * i)
    caja(a, 1.25, 0.98, 0.35, 0.32, "L2", fs=7)
    flecha(a, 1.1, 0.72, 1.25, 1.08)
    flecha(a, 1.1, 1.56, 1.25, 1.2)
    registro(a, 1.75, 0.98, 0.32)
    a.text(1.0, 2.25, "árbol de LUT2: 8 entradas\n(o dos de 4), 2 FF,\nmultiplicador 2 × 2", ha="center", fontsize=7)
    a = ejes[3]
    caja(a, 0.25, 0.9, 0.8, 0.7, "LUT4")
    registro(a, 1.45, 1.0, 0.5)
    flecha(a, 1.05, 1.25, 1.45, 1.25)
    a.text(1.0, 2.25, "LUT4 + FF;\nconfiguración\nno volátil (SONOS)", ha="center", fontsize=7)
    a.text(1.0, 0.45, "bloque matemático\n18 × 18 aparte", ha="center", fontsize=7)
    guardar(fig, "celdas", comas=False)


# ---------------------------------------------------------------- flujo abierto con Apicula
@figura
def flujo():
    fig, a = plt.subplots(figsize=(5.4, 2.2))
    a.set_xlim(0, 10)
    a.set_ylim(0, 4.2)
    a.axis("off")
    pasos = [("Verilog\n+ .cst", "white"), ("yosys\nsynth_gowin", "0.9"), ("nextpnr-\nhimbaechel", "0.9"),
             ("gowin_pack\n(Apicula)", "0.9"), (".fs", "white"), ("openFPGA-\nLoader", "0.9")]
    x = 0.1
    for i, (t, g) in enumerate(pasos):
        w = 1.4 if i != 4 else 0.55
        caja(a, x, 2.7, w, 0.9, t, gris=g, fs=7)
        if i:
            flecha(a, x - 0.25, 3.15, x, 3.15)
        x += w + 0.25
    a.text(0.1, 3.85, "Flujo abierto (este capítulo): todo se ejecuta aquí", fontsize=7.5)
    a.text(0.1, 2.2, "Cómo se aprendió el formato (Apicula)", fontsize=7.5)
    caja(a, 0.1, 0.6, 2.2, 1.2, "Gowin EDA genera\nbitstreams de diseños\nque difieren en algo", fs=7)
    caja(a, 2.6, 0.6, 2.2, 1.2, "se comparan\nbit a bit: qué\nbits cambian", fs=7)
    caja(a, 5.1, 0.6, 2.3, 1.2, "base de datos:\nbit ↔ función de LUT,\nbiestable o conmutador", fs=7, gris="0.9")
    caja(a, 7.7, 0.6, 2.2, 1.2, "gowin_pack la usa\npara escribir el .fs\nsin Gowin EDA", fs=7)
    for x0, x1 in ((2.3, 2.6), (4.8, 5.1), (7.4, 7.7)):
        flecha(a, x0, 1.2, x1, 1.2)
    guardar(fig, "flujo", comas=False)


# ---------------------------------------------------------------- tramas del bitstream
@figura
def tramas():
    pl = C.ev("16a-placas")
    d, filas = C.distancias()
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    for x, (n, et) in enumerate((("tang_nano_9k", "GW1NR-9 (Tang Nano 9K)"), ("tang_nano_20k", "GW2AR-18 (Tang Nano 20K)"))):
        p = pl[n]
        x0 = x * 4200
        a.add_patch(plt.Rectangle((x0, 0), p["bits_trama"] - 64, p["tramas"], fc="0.9", ec="k", lw=0.6))
        a.add_patch(plt.Rectangle((x0 + p["bits_trama"] - 64, 0), 64, p["tramas"], fc="0.35", ec="k", lw=0.6))
        a.text(x0 + (p["bits_trama"] - 64) / 2, p["tramas"] * 0.4,
               f"{et}\n{p['tramas']} tramas × {p['bits_trama']} bits", ha="center", va="center", fontsize=7)
    cab = d["lineas_cabecera"]
    tr = sorted({p[0] - cab for f in filas for p in f["dato"]})
    a.plot([2400], [tr[0]], "k*", ms=6)
    a.annotate("la LUT4 de X7Y26:\ntramas %d y %d" % (tr[0], tr[-1]), (2400, tr[0]),
               xytext=(150, 1420), fontsize=7, arrowprops={"arrowstyle": "->", "lw": 0.5})
    bt = pl["tang_nano_9k"]["bits_trama"]
    a.annotate("CRC-16 y relleno\nal final de cada trama", (bt - 30, 300), xytext=(2950, 1450), fontsize=7,
               arrowprops={"arrowstyle": "->", "lw": 0.5})
    a.set_xlim(-200, 7900)
    a.set_ylim(0, 1750)
    a.set_xticks([0, 1000, 2000, 4200, 5200, 6200, 7200], ["0", "1000", "2000", "0", "1000", "2000", "3000"])
    a.set_xlabel("bit dentro de la trama")
    a.set_ylabel("trama")
    a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    guardar(fig, "tramas", comas=False)


# ---------------------------------------------------------------- regla de Rent de cinco diseños
@figura
def rent():
    rt = C.ev("16a-rent")["disenos"]
    fig, a = plt.subplots(figsize=(5.0, 2.8))
    marcas = ["o", "s", "^", "D", "v"]
    for (n, v), m in zip(rt.items(), marcas):
        g = np.array([t["g"] for t in v["niveles"]])
        T = np.array([t["T"] for t in v["niveles"]])
        a.loglog(g, T, m, color="k", mfc="white", ms=3.5,
                 label=f"{n} ({v['celdas']} celdas): p = {coma(round(v['p'], 2))}")
        gg = np.logspace(0.3, math.log10(g.max()) - 0.3, 10)
        a.loglog(gg, v["t"] * gg ** v["p"], "-", color=G1, lw=0.6)
    a.set_xlabel("celdas del bloque, g")
    a.set_ylabel("terminales del bloque, T")
    a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    a.legend(fontsize=7, loc="upper left")
    guardar(fig, "rent", comas=False)


# ---------------------------------------------------------------- arquitectura de 16a
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.3))
    a.set_xlim(0, 10.6)
    a.set_ylim(0, 4.2)
    a.axis("off")
    caja(a, 0.2, 2.6, 1.3, 0.7, "contador k\n(LN bits)", fs=7)
    caja(a, 2.0, 2.6, 1.4, 0.7, "ROM c[k]\n64 × 8", gris="0.9", fs=7)
    flecha(a, 1.5, 2.95, 2.0, 2.95)
    registro(a, 3.6, 2.6, 0.7)
    a.text(3.68, 3.4, "c1", ha="center", fontsize=7)
    a.text(0.2, 1.2, "x (8 bits), val", fontsize=7)
    flecha(a, 1.6, 1.25, 3.6, 1.25)
    registro(a, 3.6, 0.9, 0.7)
    a.text(3.68, 0.7, "x1", ha="center", fontsize=7)
    caja(a, 4.3, 1.5, 1.2, 1.0, "×\n(DSP)", gris="0.9", fs=7)
    flecha(a, 3.76, 2.95, 4.3, 2.2)
    flecha(a, 3.76, 1.25, 4.3, 1.8)
    registro(a, 5.75, 1.65, 0.7)
    a.text(5.83, 2.45, "p2", ha="center", fontsize=7)
    flecha(a, 5.5, 2.0, 5.75, 2.0)
    caja(a, 6.3, 1.5, 1.4, 1.0, "+ (22 bits)\nprim ? 0 : y", fs=7)
    flecha(a, 5.91, 2.0, 6.3, 2.0)
    registro(a, 8.0, 1.65, 0.7)
    a.text(8.08, 2.45, "y", ha="center", fontsize=7)
    flecha(a, 7.7, 2.0, 8.0, 2.0)
    a.plot([8.08, 8.08, 7.0, 7.0], [1.65, 1.15, 1.15, 1.32], "k-", lw=0.6)
    flecha(a, 7.0, 1.32, 7.0, 1.5)
    flecha(a, 8.16, 2.0, 9.3, 2.0)
    a.text(9.35, 2.0, "y", va="center", fontsize=7)
    caja(a, 6.3, 3.1, 1.4, 0.6, "v1 → v2 → listo\nu1 → u2", fs=7)
    a.text(9.35, 3.4, "listo", va="center", fontsize=7)
    flecha(a, 7.7, 3.4, 9.3, 3.4)
    for x, t in ((3.0, "etapa 1"), (5.0, "etapa 2"), (7.4, "etapa 3")):
        a.text(x, 0.15, t, ha="center", fontsize=7, color=G1)
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- diagrama de tiempos
@figura
def ondas_correlador():
    ondas.dibujar("16a-correlador", PNG / "16-ondas.png",
                  [("clk", "reloj"), ("val", "bit"), ("x", "bus"), ("k", "bus"), ("p2", "bus"), ("y", "bus"),
                   ("listo", "bit")], desde=66, hasta=82, ancho_in=5.4, formato="d")


# ---------------------------------------------------------------- detección frente a la amplitud
@figura
def deteccion():
    c = np.array(C.COR.coeficientes())
    E = C.energia()
    rng = np.random.default_rng(16)
    a_s = np.linspace(0, 0.8, 17)
    fig, a = plt.subplots(figsize=(5.0, 2.4))
    for b, est, m in ((32, "-", "o"), (64, "--", "s")):
        sn = math.sqrt(((2 * b) ** 2 - 1) / 12)
        pd = []
        for amp in a_s:
            hits = 0
            for _ in range(400):
                x = np.clip(np.floor(amp * c + 0.5).astype(int) + rng.integers(-b, b, C.COR.N), -128, 127)
                hits += C.COR.bloques(list(x))[0] > E // 2
            pd.append(hits / 400)
        aa = np.linspace(0, 0.8, 200)
        teo = 0.5 * np.vectorize(math.erfc)((E / 2 - aa * E) / (sn * math.sqrt(E)) / math.sqrt(2))
        a.plot(aa, teo, est, color="k", lw=0.8, label=f"teoría, ruido uniforme ±{b}")
        a.plot(a_s, pd, m, color="k", mfc="white", ms=3, label=f"modelo de 16a, ±{b}")
    a.axvline(0.5, color=G2, lw=0.6)
    a.set_xlabel("amplitud del patrón a (x = a·c + ruido)")
    a.set_ylabel("probabilidad de detección")
    a.legend(fontsize=7, loc="lower right")
    guardar(fig, "deteccion")


# ---------------------------------------------------------------- recursos por familia
@figura
def recursos():
    s = C.ev("16a-correlador")["sintesis"]
    fams = [("ice40", "iCE40"), ("ecp5", "ECP5"), ("nexus", "Nexus"), ("gowin", "Gowin"), ("efinix", "Efinix"),
            ("gatemate", "GateMate"), ("intel", "Cyclone V"), ("xilinx", "AMD (yosys)"), ("kria", "K26 (Vivado)")]
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    x = np.arange(len(fams))
    for j, (k, g, et) in enumerate((("lut", "k", "LUT"), ("ff", "0.55", "biestables"),
                                    ("acarreo", "white", "acarreo"))):
        v = [s[f]["recursos"][k] for f, _ in fams]
        a.bar(x + (j - 1) * 0.27, v, 0.27, color=g, edgecolor="k", lw=0.4, label=et)
    for xi, (f, _) in enumerate(fams):
        r = s[f]["recursos"]
        t = ("DSP " if r["dsp"] else "sin DSP") + ("" if not r["dsp"] else str(int(r["dsp"])))
        t += f"\nBRAM {coma(r['bram'])}" if r["bram"] else ""
        a.text(xi, max(r["lut"], r["ff"]) + 8, t, ha="center", fontsize=7)
    a.set_xticks(x, [e for _, e in fams], rotation=25, fontsize=7)
    a.set_ylabel("celdas")
    a.set_ylim(0, 300)
    a.legend(fontsize=7, ncol=3, loc="upper left")
    guardar(fig, "recursos", comas=False)


if __name__ == "__main__":
    for n in sys.argv[1:] or FIG:
        FIG[n]()
