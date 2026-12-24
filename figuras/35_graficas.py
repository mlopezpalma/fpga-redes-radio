"""Gráficas pequeñas del capítulo 35: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap35.py, que importa el modelo de hdl/35a-udp.
Salida: png/35-g-<nombre>.png.   Uso: python figuras/35_graficas.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap35 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.75"


def grafica(f):
    GRAFICAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def panel(n=2, **kw):
    return plt.subplots(1, n, figsize=(4.6, 1.8), **kw)


def guardar(fig, nombre):
    for a in fig.axes:
        a.spines[["top", "right"]].set_visible(False)
        if a.get_xscale() == "linear":
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"35-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def eficiencia():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.6, 1]})
    L = np.arange(1, 1473)
    a.plot(L, 100 * C.eficiencia(L), "k")
    a.plot(L, 100 * L / (L + C.SOBRE), ":", color=G1, label="sin relleno")
    for x in (C.CARGA_MIN, C.CARGA_MAX):
        a.axvline(x, color=G2, lw=0.6)
    a.text(C.CARGA_MIN * 1.15, 8, "18 B", fontsize=7)
    a.text(C.CARGA_MAX * 0.55, 8, "1472 B", fontsize=7)
    a.set_xscale("log")
    a.set_xlabel("carga L (bytes)")
    a.set_ylabel("η (%)")
    a.set_ylim(0, 100)
    a.legend(loc="upper left")
    partes = [("preámbulo", 8), ("Ethernet", 14), ("IPv4", 20), ("UDP", 8), ("FCS", 4), ("hueco", 12)]
    y = 0
    for i, (n, v) in enumerate(partes):
        b.barh(0, v, left=y, color=["0.3", "0.5", "0.65", "0.8", "0.5", "0.92"][i], ec="k", lw=0.5)
        ha = {"UDP": "right", "hueco": "left"}.get(n, "center")
        x = {"UDP": y + v, "hueco": y}.get(n, y + v / 2)
        b.text(x, 0.5 if i % 2 == 0 else -0.5, f"{n} {v}", ha=ha,
               va="bottom" if i % 2 == 0 else "top", fontsize=7)
        y += v
    b.set_xlim(0, 68)
    b.set_ylim(-1.3, 1.3)
    b.set_yticks([])
    b.set_xlabel("bytes de sobrecarga (66)")
    guardar(fig, "eficiencia")


@grafica
def muestras():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    L = np.arange(2, 1473, 2)
    for R, est, n in ((1e9, "k-", "1 Gb/s"), (1e8, "k--", "100 Mb/s")):
        a.plot(L, C.muestras_max(L, R, 16) / 1e6, est, label=f"{n}, 16 bits")
        a.axhline(R / 16 / 1e6, color=G2, lw=0.6)
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_xlabel("carga L (bytes)")
    a.set_ylabel("muestras/s (millones)")
    a.text(150, 30, "límite R/b", fontsize=7, color=G1)
    a.legend(loc="lower right")
    guardar(fig, "muestras")


@grafica
def tasa():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    filas = [("MII", 4, 1, 25e6), ("RMII", 2, 1, 50e6), ("GMII", 8, 1, 125e6), ("RGMII", 4, 2, 125e6)]
    for i, (n, nl, k, f) in enumerate(filas):
        r = C.tasa(nl, k, f) / 1e6
        a.barh(i, r, color="0.75" if r < 500 else "0.4", ec="k", lw=0.5)
        a.text(r + 15, i, f"{nl} líneas × {k} × {f / 1e6:g} MHz = {r:g} Mb/s", va="center", fontsize=7)
        a.text(-20, i, n, ha="right", va="center", fontsize=7)
    a.set_yticks([])
    a.set_xlim(0, 1900)
    a.set_xlabel("R (Mb/s)")
    guardar(fig, "tasa")


@grafica
def margen():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    tau = np.linspace(0, 4, 200)
    su, h = C.margenes(tau)
    a.plot(tau, su, "k-")
    a.plot(tau, h, "k--")
    a.text(3.98, 1.75, "preparación", ha="right", va="top", fontsize=7)
    a.text(3.98, -1.65, "mantenimiento", ha="right", va="top", fontsize=7)
    a.axhline(0, color=G1, lw=0.6)
    ok = np.minimum(su, h) >= 0
    a.fill_between(tau, -2.5, 2.5, where=ok, color="0.88")
    a.set_xlim(0, 4)
    a.vlines(2.0, -2.5, 2.5, color=G1, lw=0.6, ls=":")
    a.text(2.05, -2.2, "τ = T/4 = 2 ns", fontsize=7)
    a.text(1.55, 2.6, "ventana válida (gris)", fontsize=7)
    a.set_xlabel("retardo del reloj τ (ns)")
    a.set_ylabel("margen (ns)")
    a.set_ylim(-2.5, 3.2)
    guardar(fig, "margen")


@grafica
def suma():
    fig, (a, b) = panel(2)
    pal = C.U.palabras_ip(0)
    ent, pleg = C.suma_corrida(pal)
    k = np.arange(1, len(pal) + 1)
    a.step(k, np.array(ent) / 1e3, where="post", color="k", label="suma entera")
    a.step(k, np.array(pleg) / 1e3, where="post", color=G1, ls="--", label="plegada")
    a.axhline(65.535, color=G2, lw=0.6)
    a.set_xlabel("palabras sumadas")
    a.set_ylabel("suma (miles)")
    a.legend(loc="upper left")
    rng = np.random.default_rng(30)
    s = rng.integers(0, 1 << 20, 300)
    f = np.array([C.U.pliega(int(x)) for x in s])
    b.plot(s % 0xFFFF, f, "k.", ms=1.5)
    b.set_xlabel("S mod (2¹⁶ − 1)")
    b.set_ylabel("plegado de S")
    guardar(fig, "suma")


@grafica
def incremental():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    ids = np.arange(0, 300)
    hc = [C.U.suma_ip(b"".join(w.to_bytes(2, "big") for w in C.U.palabras_ip(int(i)))) for i in ids]
    a.plot(ids, np.array(hc) / 1e3, "k-", lw=0.8, label="suma calculada desde cero")
    inc = [hc[0]]
    for i in ids[1:]:
        inc.append(C.incremental(inc[-1], int(i) - 1, int(i)))
    a.plot(ids[::15], np.array(inc)[::15] / 1e3, "o", mfc="white", mec="k", ms=3, label="RFC 1624 paso a paso")
    a.set_xlabel("identificación")
    a.set_ylabel("suma IPv4 (miles)")
    a.legend(loc="upper right")
    guardar(fig, "incremental")


@grafica
def fcs():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    cuerpo = C.U.cabecera(0) + bytes(range(64))
    ceros = np.arange(0, 9)
    for ini, est, n in ((0, "s--", "registro inicial 0"), (0xFFFF_FFFF, "o-", "registro inicial 0xFFFFFFFF")):
        v = [C.U.crc32(bytes(int(z)) + cuerpo, ini) / 2 ** 32 for z in ceros]
        a.plot(ceros, v, "k" + est, ms=3, mfc="white", label=n)
    a.set_xlabel("bytes a cero añadidos delante")
    a.set_ylabel("CRC / 2³²")
    a.set_ylim(0, 1.15)
    a.legend(loc="upper left", ncol=2)
    guardar(fig, "fcs")


@grafica
def residuo():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    rng = np.random.default_rng(30)
    for i, est in enumerate(("o-", "s--", "^:")):
        carga = bytes(int(x) for x in rng.integers(0, 256, 30 + 20 * i))
        t = C.U.trama(carga, i)[8:]
        r = np.array(C.crc_corrido(t))[-14:] / 2 ** 32
        a.plot(np.arange(-13, 1), r, "k" + est, lw=0.6, ms=2.5, mfc="white", label=f"trama de {len(t)} B")
    a.axhline(C.U.RESIDUO / 2 ** 32, color=G1, lw=0.6)
    a.axvspan(-3.5, 0.5, color="0.92")
    a.text(-3.3, 0.06, "FCS", fontsize=7)
    a.text(-13, C.U.RESIDUO / 2 ** 32 + 0.04, "0xDEBB20E3", fontsize=7)
    a.set_xlabel("bytes hasta el final de la trama")
    a.set_ylabel("registro / 2³²")
    a.set_ylim(0, 1.25)
    a.legend(loc="upper center", ncol=3)
    guardar(fig, "residuo")


@grafica
def deteccion():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    d = C.deteccion()
    k = np.array(sorted(d))
    s = np.array([d[x][0] for x in k])
    c = np.array([d[x][1] for x in k])
    a.semilogy(k[s > 0], s[s > 0], "ko-", ms=3, label="suma IPv4 (16 bits)")
    a.semilogy(k[s == 0], np.full((s == 0).sum(), 1e-5), "ko", ms=3)
    a.semilogy(k, np.where(c > 0, c, 1e-5), "ks", ms=3, mfc="white", label="CRC-32 (0 en el eje: ninguno)")
    a.axhline(2 ** -16, color=G2, lw=0.6)
    a.text(1.1, 2 ** -16 * 1.4, "2⁻¹⁶", fontsize=7)
    a.set_ylim(0.7e-5, 0.1)
    a.set_xlabel("bits erróneos al azar en la cabecera")
    a.set_ylabel("fracción no detectada")
    a.legend(loc="upper right")
    guardar(fig, "deteccion")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
