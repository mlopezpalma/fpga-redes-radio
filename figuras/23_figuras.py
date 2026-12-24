"""Figuras grandes del capítulo 23: un paquete USB en la línea, la arquitectura de 23a, la tolerancia medida
en los dos bancos, las implementaciones de USB por caudal, PCIe por generación, el bit CAN, la lectura QSPI y
los diagramas de tiempos de las trazas del banco (evidencia/trazas/23a-usb-lazo.json y 23b-can-arbitraje.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/22-<nombre>.png.
Uso: python figuras/23_figuras.py [nombre ...]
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

from calculos import cap23 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"
U = C.USB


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
    fig.savefig(PNG / f"23-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


# ---------------------------------------------------------------- USB
@figura
def paquete_usb():
    """DATA0 con un byte 0xFF: SYNC, PID, dato, CRC16 y EOP, con el bit de relleno marcado."""
    datos = U.datos_con_crc("DATA0", [0xFF])
    crudos = U.bits_lsb([0x80] + datos)
    rell = U.rellena(crudos)
    est = U.nrzi(rell) + [U.SE0, U.SE0, U.J]
    # posición de cada bit de relleno
    marcas, unos, k = [], 0, 0
    for b in crudos:
        k += 1
        unos = unos + 1 if b else 0
        if unos == 6:
            marcas.append(k)
            k += 1
            unos = 0
    fig, a = plt.subplots(figsize=(5.4, 2.0))
    n = len(est)
    for i, e in enumerate(est):
        dp, dn = U.NIVELES[e]
        a.plot([i, i + 1], [2.0 + 0.7 * dp] * 2, "k", lw=0.9)
        a.plot([i, i + 1], [0.9 + 0.7 * dn] * 2, "k", lw=0.9)
        if i and est[i - 1] != e:
            a.plot([i, i], [2.0, 2.7], "k", lw=0.9)
            a.plot([i, i], [0.9, 1.6], "k", lw=0.9)
        if i < len(rell):
            a.text(i + 0.5, 0.35, str(rell[i]), ha="center", fontsize=7,
                   fontweight="bold" if i in marcas else "normal")
    for m in marcas:
        a.add_patch(plt.Rectangle((m, 0.15), 1, 2.7, fc="0.85", ec="none", zorder=0))
    tramos = [(0, 8, "SYNC"), (8, 16, "PID DATA0"), (16, 25, "0xFF + relleno"), (25, len(rell), "CRC16"),
              (len(rell), n, "EOP")]
    for x0, x1, t in tramos:
        a.annotate("", (x0, 3.05), (x1, 3.05), arrowprops={"arrowstyle": "<->", "lw": 0.5})
        a.text((x0 + x1) / 2, 3.2, t, ha="center", fontsize=7)
    a.text(-0.5, 2.35, "D+", ha="right", va="center")
    a.text(-0.5, 1.25, "D−", ha="right", va="center")
    a.text(-0.5, 0.35, "bit", ha="right", va="center", fontsize=7)
    a.set_xlim(-3, n + 0.5)
    a.set_ylim(0, 3.5)
    a.axis("off")
    guardar(fig, "paquete-usb", comas=False)


@figura
def arquitectura_usb():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.set_xlim(0, 12.6)
    a.set_ylim(0, 5.6)
    a.axis("off")
    # emisor
    a.text(0.2, 4.35, "tx_dato\ntx_val\ntx_ultimo", fontsize=7, va="center")
    caja(a, 1.7, 3.8, 1.9, 1.1, "registro\nde 16 bits", gris="0.92", fs=7)
    caja(a, 4.0, 3.8, 1.7, 1.1, "relleno:\ncuenta 6 unos", fs=7)
    caja(a, 6.1, 3.8, 1.5, 1.1, "NRZI:\n0 cambia", fs=7)
    caja(a, 8.0, 3.8, 1.6, 1.1, "SE0, SE0, J\n(EOP)", fs=7)
    caja(a, 4.0, 2.4, 1.7, 0.9, "CRC16\n(LFSR)", fs=7)
    for x0, x1 in ((1.45, 1.7), (3.6, 4.0), (5.7, 6.1), (7.6, 8.0), (9.6, 10.3)):
        flecha(a, x0, 4.35, x1, 4.35)
    flecha(a, 2.65, 3.8, 4.0, 2.85)
    flecha(a, 4.85, 3.3, 3.0, 3.8)
    a.text(10.4, 4.35, "D+, D−, oe\n(cada 4 ciclos)", fontsize=7, va="center")
    a.text(6.3, 5.3, "emisor: un bit cada 4 ciclos de 48 MHz", ha="center", fontsize=7)
    # receptor
    a.text(10.4, 1.2, "D+, D−", fontsize=7, va="center")
    caja(a, 8.3, 0.7, 1.75, 1.0, "sincroni-\nzador de\n2 etapas", gris="0.92", fs=7)
    caja(a, 6.2, 0.7, 1.9, 1.0, "fase a 1 en\ncada cambio;\nmuestra en S", fs=7)
    caja(a, 4.2, 0.7, 1.7, 1.0, "NRZI inverso,\nquita relleno,\nSYNC y EOP", fs=7)
    caja(a, 2.1, 0.7, 1.7, 1.0, "byte, CRC5\ny CRC16\n(residuos)", fs=7)
    for x0, x1 in ((10.3, 10.05), (8.3, 8.1), (6.3, 5.9), (4.2, 3.8), (2.1, 1.6)):
        flecha(a, x0, 1.2, x1, 1.2)
    a.text(0.2, 1.2, "rx_dato\nrx_val\nrx_fin", fontsize=7, va="center")
    a.text(6.3, 0.2, "receptor: 4 muestras por bit, se recoloca en cada cambio", ha="center", fontsize=7)
    guardar(fig, "arquitectura-usb", comas=False)


@figura
def ondas_usb():
    ondas.dibujar("23a-usb-lazo", PNG / "23-ondas-usb.png",
                  [("oe", "bit"), ("dp_o", "bit"), ("dn_o", "bit"), ("tx_listo", "bit"), ("rx_activo", "bit"),
                   ("rx_val", "bit"), ("rx_dato", "bus"), ("rx_fin", "bit")], desde=0, hasta=150)


def _barrido(nombre, clave=-1):
    import json
    d = json.loads((C.EVID / "trazas" / f"{nombre}.json").read_text())
    por = {}
    for f in d["filas"]:
        por.setdefault(f[0], []).append(f[clave])
    x = sorted(por)
    return np.array(x), np.array([np.mean(por[e]) for e in x])


@figura
def tolerancia_usb():
    fig, a = plt.subplots(figsize=(5.2, 2.0))
    x, y = _barrido("23a-usb-tolerancia")
    a.plot(100 * x, 100 * y, "o-", ms=2.5, color="k", label="banco de 23a (8 fases)")
    pos, neg = U.tolerancia(4, 2, 7)
    for v in (pos, -neg):
        a.axvline(100 * v, color="k", ls="--", lw=0.7)
    p1, n1 = U.tolerancia(4, 1, 7)
    for v in (p1, -n1):
        a.axvline(100 * v, color=G1, ls=":", lw=0.8)
    a.axvspan(-0.25, 0.25, color=G2, lw=0)
    a.text(100 * pos + 0.3, 50, "ε₊ con s = 2", fontsize=7)
    a.text(-100 * neg - 0.3, 50, "ε₋ con s = 2", fontsize=7, ha="right")
    a.text(0.4, 12, "±0,25 %\n(norma)", fontsize=7)
    a.set_xlabel("desviación ε de la velocidad del emisor (%)")
    a.set_ylabel("paquetes correctos (%)")
    a.set_ylim(-5, 125)
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "tolerancia-usb")


@figura
def implementaciones():
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    filas = [
        ("UART 115 200 Bd", C.UART_BAUD / 10, "0.85"),
        ("FS interrupt, HID de 8 B", 8e3, "0.85"),
        ("FS interrupt, 64 B", 64e3, "0.85"),
        ("FS isócrona, 1023 B", 1023e3, "0.6"),
        ("FS bulk (CDC), 19 × 64 B", C.caudal_trama(64, C.SOBRE_BULK_FS)[0], "0.6"),
        ("FT232H, FIFO síncrono", C.FT232H_MBS * 1e6, "0.35"),
        ("HS bulk (ULPI), 13 × 512 B", C.caudal_trama(512, C.SOBRE_BULK_HS, bps=C.HS_BPS, t=C.MICRO_S)[0],
         "0.35"),
        ("FT601, FIFO de 32 bits", C.FT601_MHZ * C.FT601_BITS / 8 * 1e6, "0.15"),
    ]
    for i, (t, v, g) in enumerate(filas):
        a.barh(i, v, color=g, ec="k", lw=0.4)
        a.text(v * 1.25, i, coma(round(v / 1e3, 1)) + " kB/s" if v < 1e6 else coma(round(v / 1e6, 1)) + " MB/s",
               va="center", fontsize=7)
    a.set_xscale("log")
    a.set_xlim(3e3, 4e9)
    a.set_yticks(range(len(filas)))
    a.set_yticklabels([f[0] for f in filas], fontsize=7)
    a.invert_yaxis()
    a.set_xlabel("caudal útil máximo (bytes/s, escala logarítmica)")
    guardar(fig, "implementaciones", comas=False)


# ---------------------------------------------------------------- PCIe
@figura
def pcie_generaciones():
    fig, a = plt.subplots(figsize=(5.2, 2.1))
    carriles = [1, 2, 4, 8, 16]
    ancho = 0.18
    for j, (g, gris) in enumerate(((1, "0.85"), (2, "0.6"), (3, "0.35"), (4, "0.1"))):
        v = [C.caudal_pcie(256, g, c) / 1e9 for c in carriles]
        a.bar(np.arange(5) + (j - 1.5) * ancho, v, ancho, color=gris, ec="k", lw=0.3, label=f"Gen {g}")
    a.set_yscale("log")
    a.set_xticks(range(5))
    a.set_xticklabels([f"× {c}" for c in carriles])
    a.set_xlabel("carriles")
    a.set_ylabel("GB/s útiles con P = 256 B")
    a.legend(loc="upper left", ncol=4, fontsize=7)
    a.set_ylim(0.1, 200)
    guardar(fig, "pcie-generaciones", comas=False)


# ---------------------------------------------------------------- CAN
@figura
def can_bit():
    fig, a = plt.subplots(figsize=(5.2, 1.7))
    segs = [("SYNC", 1, "0.4"), ("PROP_SEG", C.PROP, "0.7"), ("PHASE_SEG1", C.PS1, "0.85"),
            ("PHASE_SEG2", C.PS2, "white")]
    x = 0
    for t, n, g in segs:
        for k in range(n):
            a.add_patch(plt.Rectangle((x + k, 0.6), 1, 0.6, fc=g, ec="k", lw=0.5))
        a.text(x + n / 2, 1.45, t, ha="center", fontsize=7)
        x += n
    pm = 1 + C.TSEG1
    a.annotate("punto de muestreo", (pm, 0.6), (pm, 0.05), ha="center", fontsize=7,
               arrowprops={"arrowstyle": "->", "lw": 0.7})
    a.annotate("", (0, 1.85), (C.NBT, 1.85), arrowprops={"arrowstyle": "<->", "lw": 0.5})
    a.text(C.NBT / 2, 1.95, f"bit nominal: NBT = {C.NBT} tq; tq = BRP / f_clk", ha="center", fontsize=7)
    a.annotate("", (pm - C.SJW, 0.45), (pm + C.SJW, 0.45), arrowprops={"arrowstyle": "<->", "lw": 0.5})
    a.text(pm + C.SJW + 0.2, 0.3, f"± SJW = {C.SJW} tq", fontsize=7)
    a.set_xlim(-0.5, C.NBT + 2.5)
    a.set_ylim(0, 2.3)
    a.axis("off")
    guardar(fig, "can-bit", comas=False)


@figura
def ondas_can():
    ondas.dibujar("23b-can-arbitraje", PNG / "23-ondas-can.png",
                  [("a_tx", "bit"), ("b_tx", "bit"), ("bus", "bit"), ("a_pm", "bit"), ("a_perdido", "bit")],
                  desde=0, hasta=340)


@figura
def tolerancia_can():
    fig, a = plt.subplots(figsize=(5.2, 1.9))
    x, y = _barrido("23b-can-tolerancia")
    a.plot(100 * x, 100 * y, "s-", ms=2.5, color="k", label="banco de 23b (A → B y B → A)")
    lim = 2 * C.CAN.tolerancia(C.PS1, C.PS2, C.SJW, C.NBT)[1]
    for v in (lim, -lim):
        a.axvline(100 * v, color="k", ls="--", lw=0.7)
    a.text(100 * lim + 0.3, 40, "2·df, condición II", fontsize=7)
    a.set_xlabel("diferencia Δ entre los relojes de B y de A (%)")
    a.set_ylabel("rondas correctas (%)")
    a.set_ylim(-5, 125)
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "tolerancia-can")


# ---------------------------------------------------------------- QSPI
@figura
def qspi_caudal():
    fig, a = plt.subplots(figsize=(5.2, 2.1))
    N = np.logspace(0, 5, 80)
    estilos = [":", "-.", "--", "-", "-"]
    for (m, ls), g in zip(zip(C.QSPI_MODOS, estilos), ("k", "k", G1, G1, "k")):
        a.semilogx(N, [C.caudal_qspi(x, m) / 1e6 for x in N], ls, color=g, label=m)
    a.set_xlabel("bytes por lectura N")
    a.set_ylabel("MB/s")
    a.legend(loc="upper left", fontsize=7, ncol=2)
    a.set_ylim(0, 85)
    guardar(fig, "qspi-caudal")


if __name__ == "__main__":
    for n in (sys.argv[1:] or FIG):
        FIG[n]()
