"""Gráficas pequeñas del capítulo 20: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap20.py (modelos de 20a y 20b, y evidencia del banco).
Salida: png/20-g-<nombre>.png.   Uso: python figuras/20_graficas.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap20 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"


def grafica(f):
    GRAFICAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def panel(n=2, **kw):
    return plt.subplots(1, n, figsize=(4.6, 1.8), layout="constrained", **kw)


def ley(ax, ncol=2, **kw):
    """Leyenda encima del panel, fuera de los datos."""
    ax.legend(loc="lower left", bbox_to_anchor=(0, 1.0), ncol=ncol, fontsize=7, borderaxespad=0.2,
              handlelength=1.6, columnspacing=1.0, **kw)


def guardar(fig, nombre, fijos=()):
    """fijos: ejes ("a.x", "b.y"...) con etiquetas propias, que no se tocan."""
    for nom, a in zip("abc", fig.axes):
        a.spines[["top", "right"]].set_visible(False)
        if a.get_xscale() == "linear" and f"{nom}.x" not in fijos:
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear" and f"{nom}.y" not in fijos:
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
        for eje, esc in ((a.xaxis, a.get_xscale()), (a.yaxis, a.get_yscale())):
            if esc == "log":
                eje.set_major_formatter(plt.FuncFormatter(coma))
                eje.set_minor_formatter(plt.NullFormatter())
    fig.get_layout_engine().set(w_pad=0.03, h_pad=0.03, wspace=0.08)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"20-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def direccion():
    fig, (a, b) = panel()
    k = np.arange(8)
    for raf, mk, nom in ((C.AXI.INCR, "o", "INCR"), (C.AXI.WRAP, "s", "WRAP"), (C.AXI.FIXED, "^", "FIXED")):
        d = C.AXI.direcciones(0xF4, 7, 2, raf)
        a.plot(k, d, mk + "-", color="k" if raf == C.AXI.INCR else (G1 if raf == C.AXI.WRAP else G2),
               ms=3, label=nom)
    w = C.frontera_wrap(0xF4, 8, 2)
    a.axhspan(w, w + 32, color="0.93", zorder=0)
    a.set_yticks([0xE0, 0xF0, 0x100, 0x110])
    a.set_yticklabels(["0xE0", "0xF0", "0x100", "0x110"])
    a.set_xlabel("dato k")
    a.set_ylabel("dirección $A_k$")
    ley(a)
    # derecha: dirección dentro del bloque de WRAP para n = 4, 8, 16 desde el mismo inicio
    for n, c in ((4, "k"), (8, G1), (16, G2)):
        d = np.array(C.AXI.direcciones(0x38, n - 1, 2, C.AXI.WRAP))
        b.plot(np.arange(n), (d - C.frontera_wrap(0x38, n, 2)) // 4, "o-", ms=2.2, color=c,
               label=f"n = {n}")
    b.set_xlabel("dato k")
    b.set_ylabel("palabra en el bloque")
    ley(b)
    guardar(fig, "direccion", fijos=("a.y",))


@grafica
def carril():
    fig, axs = panel()
    casos = [(0x201, 7, 0, "bytes desde 0x201"), (0x302, 5, 1, "medias palabras desde 0x302")]
    for ax, (a0, n, s, tit) in zip(axs, casos):
        for k, d in enumerate(C.AXI.direcciones(a0, n, s, C.AXI.INCR)):
            lo, hi = C.AXI.carriles(d, s, 4)
            for c in range(4):
                ax.add_patch(plt.Rectangle((k, c), 0.9, 0.9, facecolor="0.35" if lo <= c <= hi else "0.95",
                                           edgecolor="k", lw=0.4))
        ax.set_xlim(-0.2, n + 1.1)
        ax.set_ylim(-0.2, 4.1)
        ax.set_xticks(np.arange(n + 1) + 0.45)
        ax.set_xticklabels([str(j) for j in range(n + 1)])
        ax.set_yticks(np.arange(4) + 0.45)
        ax.set_yticklabels(["0", "1", "2", "3"])
        ax.set_xlabel("dato k")
        ax.set_ylabel("carril (byte)")
        ax.set_title(tit, fontsize=7)
    guardar(fig, "carril", fijos=("a.x", "a.y", "b.x", "b.y"))


@grafica
def cuatrok():
    fig, (a, b) = panel()
    n = np.arange(1, 257)
    for s, c, nom in ((2, "k", "32 bits"), (3, G1, "64 bits"), (4, G2, "128 bits")):
        a.plot(n, [C.p_cruce(x, s) for x in n], color=c, label=nom)
    for x in (16, 64, 128, 256):
        a.plot(x, C.p_cruce_mc(x, 2, 4000), "o", color="k", ms=2.5, mfc="w")
    a.set_xlabel("datos por ráfaga n")
    a.set_ylabel("P(cruza 4 KB)")
    a.legend(loc="upper left")
    # derecha: una transferencia de 8 KB desde 0x0F00 partida en ráfagas
    tr = C.trozos_4k(0x0F00, 8192, 3)
    for j, (a0, m) in enumerate(tr):
        b.barh(0, m * 8, left=a0, height=0.5, color="0.6" if j % 2 else "0.85", edgecolor="k", lw=0.5)
        b.text(a0 + m * 4 if m >= 64 else a0 - 60, 0.3 if m < 64 else 0, str(m),
               ha="center" if m >= 64 else "right", va="bottom" if m < 64 else "center", fontsize=7)
    for f in range(0x1000, 0x3000, 0x1000):
        b.axvline(f, color="k", ls=":", lw=0.7)
    b.set_yticks([])
    b.set_xticks([0x1000, 0x2000, 0x3000])
    b.set_xticklabels(["4 KB", "8 KB", "12 KB"])
    b.set_xlabel("dirección (datos de 64 bits por ráfaga)")
    b.set_ylim(-0.6, 0.9)
    b.set_xlim(0x0C00, 0x3100)
    guardar(fig, "cuatrok", fijos=("b.x",))


@grafica
def una():
    fig, (a, b) = panel()
    cl, _ = C.c_medido()
    n = np.arange(1, 257)
    for L, c in ((0, "k"), (10, G1), (50, G2)):
        a.semilogx(n, C.eta(n, cl, L), color=c, label=f"L = {L}")
    m = C.medidas_20a()
    a.semilogx([x["n"] for x in m], [x["n"] / x["ciclos_lectura"] for x in m], "o", color="k", ms=2.5,
               mfc="w", label="20a medido")
    a.set_xlabel("datos por ráfaga n")
    a.set_ylabel("eficiencia η")
    ley(a)
    L = np.arange(0, 201)
    for nn, c in ((4, "k"), (16, G1), (256, G2)):
        b.plot(L, C.eta(nn, cl, L), color=c, label=f"n = {nn}")
    b.set_xlabel("latencia de la memoria L (ciclos)")
    b.set_ylabel("eficiencia η")
    ley(b)
    guardar(fig, "una")


@grafica
def pendientes():
    fig, (a, b) = panel()
    cl, _ = C.c_medido()
    N = np.arange(1, 17)
    for nn, c in ((4, "k"), (16, G1)):
        a.step(N, C.eta(nn, cl, 30, N), where="mid", color=c, label=f"n = {nn}")
        a.axvline(C.n_pendientes(nn, cl, 30), color=c, ls=":", lw=0.7)
    a.set_xlabel("ráfagas pendientes N")
    a.set_ylabel("η con L = 30")
    ley(a)
    L = np.arange(0, 201)
    for nn, c in ((1, "k"), (4, G1), (16, G2), (64, "0.2")):
        b.plot(L, [C.n_pendientes(nn, cl, x) for x in L], color=c, ls="-" if nn != 64 else "--",
               label=f"n = {nn}")
    b.set_yscale("log")
    b.set_xlabel("latencia L (ciclos)")
    b.set_ylabel("N* necesarias")
    ley(b)
    guardar(fig, "pendientes")


@grafica
def orden():
    fig, (a, b) = panel()
    k = np.arange(1, 17)
    a.plot(k, [C.armonico(j) for j in k], "k", label="mismo ID: $H_k$")
    a.plot(k, [C.orden_mc(j, 4000) for j in k], "o",
           color="k", ms=2.5, mfc="w", label="Monte Carlo")
    a.axhline(1, color=G1, ls="--", label="ID distintos")
    a.set_xlabel("posición k en la cola")
    a.set_ylabel("fin medio / τ")
    a.legend(loc="lower right", bbox_to_anchor=(1.0, 0.1), fontsize=7, handlelength=1.6)
    rng = np.random.default_rng(20)
    lat = rng.exponential(1.0, 8)
    fin = np.maximum.accumulate(lat)
    b.bar(np.arange(1, 9) - 0.18, lat, width=0.36, color="0.8", edgecolor="k", lw=0.4, label="latencia propia")
    b.bar(np.arange(1, 9) + 0.18, fin, width=0.36, color="0.35", edgecolor="k", lw=0.4, label="entrega en orden")
    b.set_xlabel("transacción (mismo ID)")
    b.set_ylabel("tiempo / τ")
    b.set_ylim(0, 1.05)
    b.legend(loc="upper left", ncol=1, fontsize=7, handlelength=1.6)
    guardar(fig, "orden")


@grafica
def buses():
    fig, (a, b) = panel(gridspec_kw={"width_ratios": [1.6, 1]})
    cl, _ = C.c_medido()
    n = np.arange(1, 65)
    est = {"apb": ("APB", "k", ":"), "wb_clasico": ("WB clásico", G1, "-."),
           "wb_segmentado": ("WB segm. / Avalon", "k", "-"), "axi_lite": ("AXI4-Lite", G2, "--"),
           "axi4": ("AXI4 ráfaga", G1, "-")}
    for bus, (nom, c, ls) in est.items():
        w = 1 if bus == "wb_clasico" else 0
        a.plot(n, 4 * n / C.ciclos_bus(bus, n, w=w, c=cl), color=c, ls=ls, label=nom)
    a.set_xlabel("palabras de 32 bits n")
    a.set_ylabel("bytes por ciclo")
    a.set_ylim(0, 4.3)
    a.legend(loc="lower left", bbox_to_anchor=(0, 1.0), ncol=2, fontsize=7, borderaxespad=0.2, handlelength=1.4, columnspacing=0.6)
    w = np.arange(0, 6)
    b.plot(w, 4 / (2 + w), "o-", color="k", ms=2.5, label="APB: 2 + w")
    b.plot(w, 4 / (1 + w), "s-", color=G1, ms=2.5, label="Avalon y WB\nclásico: 1 + w")
    b.set_xlabel("esperas por transferencia w")
    b.set_ylabel("bytes por ciclo")
    b.set_ylim(top=6.6)
    b.legend(loc="upper right", fontsize=7, handlelength=1.4, borderaxespad=0.1)
    guardar(fig, "buses")


def _arb():
    return C.medidas_20b()["arbitraje"]


@grafica
def peor_caso():
    fig, (a, b) = panel()
    a_ = _arb()
    B = a_["largo"]
    # el histograma completo sale del modelo (mismo comportamiento que el RTL, que da los máximos)
    for p, c in ((1.0, "0.35"), (0.1, "0.8")):
        r = C.SW.simula(m=4, s=1, ciclos=20000, largo=B, carga=[p] * 4, destinos=[[0]] * 4)
        e = np.concatenate(r["esperas"])
        a.hist(e, bins=np.arange(0.5, C.peor_rotatorio(4, B) + 2), color=c, edgecolor="k", lw=0.3,
               label=f"p = {coma(p)}", alpha=0.9)
    a.axvline(C.peor_rotatorio(4, B), color="k", ls="--", lw=0.8)
    a.set_yscale("log")
    a.set_xlabel("espera (ciclos)")
    a.set_ylabel("paquetes")
    a.legend(loc="upper center")
    M = np.arange(2, 9)
    for BB, c in ((1, "k"), (4, G1), (16, G2)):
        b.plot(M, [C.peor_rotatorio(m, BB) for m in M], "o-", color=c, ms=2.5, label=f"B = {BB}")
    rr_max = max(max(v for v in x["espera_max"] if v is not None)
                 for kk, x in a_["medidas"].items() if kk.startswith("rot"))
    b.plot(4, rr_max, "s", color="k", mfc="w", ms=4, label="20b medido")
    b.set_xlabel("maestros M")
    b.set_ylabel("espera máxima")
    b.legend(loc="upper left")
    guardar(fig, "peor-caso")


def _barrido(fija):
    ps = [0.02, 0.04, 0.06, 0.08, 0.1, 0.15, 0.2, 0.3, 0.5, 1.0]
    xs = [C.arbitraje_modelo(p, 4, fija=fija, ciclos=12000)[0] for p in ps]
    return ps, np.array(xs)


@grafica
def prioridad():
    fig, (a, b) = panel(sharey=True)
    mm = _arb()["medidas"]
    for ax, fija, tit in ((a, True, "prioridad fija"), (b, False, "turno rotatorio")):
        ps, xs = _barrido(fija)
        for i, c in enumerate(("k", G1, G2, "0.2")):
            ax.semilogx(ps, xs[:, i], color=c, ls="-" if i < 3 else "--", label=f"maestro {i}")
            pts = [(p, mm[f"{'fija' if fija else 'rotatorio'}_p{p}"]["servidos"][i])
                   for p in (0.02, 0.04, 0.06, 0.1, 1.0)]
            ax.semilogx(*zip(*pts), "o", color=c, ms=2.2, mfc="w")
        ax.set_title(tit, fontsize=7)
        ax.set_xlabel("probabilidad de paquete p")
    a.set_ylabel("datos por ciclo $X_k$")
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "prioridad")


@grafica
def jain():
    fig, (a, b) = panel()
    mm = _arb()["medidas"]
    for fija, c, mk, nom in ((False, "k", "o", "rotatorio"), (True, G1, "s", "fija")):
        ps, xs = _barrido(fija)
        a.semilogx(ps, [C.jain(x) for x in xs], color=c, label=nom)
        pts = [(p, C.jain(mm[f"{'fija' if fija else 'rotatorio'}_p{p}"]["servidos"]))
               for p in (0.02, 0.04, 0.06, 0.1, 1.0)]
        a.semilogx(*zip(*pts), mk, color=c, ms=2.5, mfc="w")
    a.axhline(0.25, color="k", ls=":", lw=0.7)
    a.set_xlabel("probabilidad de paquete p")
    a.set_ylabel("índice de Jain J")
    a.legend(loc="lower left")
    k = np.arange(1, 5)
    b.plot(k, [C.jain([1] * m + [0] * (4 - m)) for m in k], "o-", color="k", ms=2.5)
    b.set_xlabel("maestros servidos por igual (de 4)")
    b.set_ylabel("J")
    guardar(fig, "jain")


@grafica
def crossbar():
    fig, (a, b) = panel()
    c = C.medidas_20b()["caudal"]
    Bs = np.array([1, 4, 16])
    BB = np.linspace(1, 20, 100)
    a.plot(BB, BB / (BB + 1), color=G1, label="bus: B/(B+1)")
    a.plot(BB, 1.5 * BB / (BB + 1), color="k", label="crossbar: 1,5·B/(B+1)")
    a.plot(Bs, [c[f"bus_B{x}"] for x in Bs], "s", color=G1, ms=3, mfc="w")
    a.plot(Bs, [c[f"crossbar_B{x}"] for x in Bs], "o", color="k", ms=3, mfc="w", label="20b medido")
    a.set_xlabel("datos por paquete B")
    a.set_ylabel("datos por ciclo (total)")
    ley(a, ncol=1)
    N = np.arange(1, 9)
    b.plot(N, [C.servidas_frescas(n, n) / n for n in N], "k", label="destinos nuevos")
    b.plot(N, [C.crossbar_modelo(n, ciclos=8000) for n in N], "o--", color=G1, ms=2.5,
           label="con cola (modelo)")
    b.axhline(2 - np.sqrt(2), color=G1, ls=":", lw=0.7)
    b.axhline(1 - 1 / np.e, color="k", ls=":", lw=0.7)
    b.set_xlabel("puertos N (N × N)")
    b.set_ylabel("caudal por salida")
    ley(b, ncol=1)
    guardar(fig, "crossbar")


@grafica
def lut_mux():
    fig, (a, b) = panel(gridspec_kw={"width_ratios": [0.75, 1.25]})
    N = np.arange(2, 33)
    a.plot(N, [C.luts_mux(n, 4) for n in N], "k", label="LUT de 4")
    a.plot(N, [C.luts_mux(n, 6) for n in N], color=G1, label="LUT de 6")
    a.set_xlabel("entradas del multiplexor N")
    a.set_ylabel("LUT por bit")
    ley(a)
    P = np.arange(2, 17)
    for k, c in ((4, "k"), (6, G1)):
        b.plot(P, [C.luts_interconexion(p, p, 18, 1, k) for p in P], color=c, label=f"crossbar, LUT {k}")
        b.plot(P, [C.luts_interconexion(p, p, 18, 1, k, False) for p in P], color=c, ls="--",
               label=f"bus, LUT {k}")
    b.set_yscale("log")
    b.set_xlabel("maestros = esclavos")
    b.set_ylabel("LUT de la interconexión")
    b.legend(loc="lower left", bbox_to_anchor=(0, 1.0), ncol=2, fontsize=7, borderaxespad=0.2,
             handlelength=1.2, columnspacing=0.6)
    guardar(fig, "lut-mux")


@grafica
def cdc():
    fig, (a, b) = panel()
    D = np.arange(1, 13)
    for (fe, fl), c, mk in (((1, 1), "k", "o"), ((1, 0.5), G1, "s")):
        a.plot(D, [C.cota_cdc(d, fe, fl) for d in D], color=c, label=f"cota, $f_l/f_e$ = {coma(fl)}")
        a.plot(D, [np.mean([C.fifo_asincrona(d, fe, fl, fase=f, T=1500) for f in (0.13, 0.37, 0.71)])
                   for d in D], mk, color=c, ms=2.5, mfc="w")
    a.set_xlabel("profundidad D")
    a.set_ylabel("datos por ciclo de $f_e$")
    a.legend(loc="lower right")
    r = np.linspace(0.1, 1, 50)
    for s, c in ((2, "k"), (3, G1)):
        b.plot(r, [C.d_min_cdc(1, x, s) for x in r], color=c, label=f"s = {s}")
    b.set_xlabel("$f_l/f_e$")
    b.set_ylabel("profundidad mínima")
    b.legend(loc="upper left")
    guardar(fig, "cdc")


if __name__ == "__main__":
    for n in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[n.replace("-", "_")]()
