"""Gráficas pequeñas del capítulo 37: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de los
modelos de hdl/37a-hamming, hdl/37b-viterbi y hdl/37c-aleatorizador, de calculos/cap37.py y de las
simulaciones de evidencia/37-ber.json. Salida: png/37-g-<nombre>.png.
Uso: python figuras/37_graficas.py [nombre ...]
"""
import math
import random
import sys
from math import comb
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap37 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2, G3 = "0.45", "0.7", "0.88"
VIT, HAM, ALE = C.VIT, C.HAM, C.ALE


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
    fig.savefig(PNG / f"37-g-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- BPSK y Shannon
@grafica
def ber_bpsk():
    fig, (a, b) = panel(gridspec_kw={"width_ratios": [1, 1.25]})
    u = np.linspace(-4, 4, 400)
    f = np.exp(-u ** 2 / 2) / math.sqrt(2 * math.pi)
    x = 1.5
    a.plot(u, f, "k")
    a.fill_between(u[u >= x], f[u >= x], color=G2)
    a.axvline(x, color=G1, lw=0.6, ls="--")
    a.text(x + 0.15, 0.2, "Q(x): área\nmás allá de x")
    a.set_xlabel("u (en desviaciones típicas)")
    a.set_ylabel("densidad normal")
    e = np.linspace(0, 11, 200)
    b.semilogy(e, C.ber_bpsk(e), "k")
    e5 = C.ebn0_sin_codigo(1e-5)
    b.plot([e5], [1e-5], "o", ms=3, color="k")
    b.annotate(f"10⁻⁵ a {coma(round(e5, 2))} dB", (e5, 1e-5), xytext=(1.0, 1e-6),
               arrowprops={"arrowstyle": "-", "lw": 0.5})
    b.set_ylim(1e-7, 0.5)
    b.set_xlabel("Eb/N0 (dB)")
    b.set_ylabel("BER de BPSK sin código")
    guardar(fig, "ber-bpsk")


@grafica
def shannon():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    R = np.linspace(0.005, 2, 400)
    a.plot(R, 10 * np.log10(C.ebn0_shannon(R)), "k")
    a.fill_between(R, -3, 10 * np.log10(C.ebn0_shannon(R)), color=G3)
    a.axhline(10 * math.log10(math.log(2)), color=G1, ls="--", lw=0.6)
    a.text(1.1, -2.4, "límite R → 0: ln 2 = −1,59 dB")
    for r, et, dx, dy in ((0.5, "R = 1/2: 0 dB", 0.1, -1.4), (64 / 72, "R = 64/72: 1,36 dB", 0.25, -0.9)):
        v = 10 * math.log10(float(C.ebn0_shannon(r)))
        a.plot([r], [v], "o", ms=3, color="k")
        a.annotate(et, (r, v), xytext=(r + dx, v + dy), arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.text(0.08, 3.4, "posible\n(por encima)")
    a.text(1.7, 2.2, "imposible")
    a.set_ylim(-3, 6)
    a.set_xlabel("tasa R (bits de información por símbolo real)")
    a.set_ylabel("Eb/N0 mínima (dB)")
    guardar(fig, "shannon")


# ---------------------------------------------------------------- distancia y Hamming
@grafica
def distancia():
    fig, ejes = panel()
    for a, d in zip(ejes, (3, 4)):
        t = (d - 1) // 2
        a.plot([0, d], [0, 0], color=G2, lw=0.6)
        for i in range(d + 1):
            a.plot(i, 0, "o", ms=4, color="k" if i in (0, d) else "white", mec="k")
        for c in (0, d):
            a.add_patch(plt.Circle((c, 0), t + 0.25, fc=G3, ec=G1, lw=0.6, zorder=0))
        a.text(0, -0.75, "c₁", ha="center")
        a.text(d, -0.75, "c₂", ha="center")
        if d == 4:
            a.annotate("a 2 de los dos:\nse detecta, no se corrige", (2, 0), xytext=(2, 1.15), ha="center",
                       arrowprops={"arrowstyle": "-", "lw": 0.5})
        else:
            a.annotate("a 1 de c₁: se corrige", (1, 0), xytext=(1.5, 1.15), ha="center",
                       arrowprops={"arrowstyle": "-", "lw": 0.5})
        a.set_title(f"d_min = {d}: corrige t = {t}, detecta {d - 1}")
        a.set_xlim(-1.5, d + 1.5)
        a.set_ylim(-1.2, 1.8)
        a.set_aspect("equal")
        a.axis("off")
    guardar(fig, "distancia")


@grafica
def cota_hamming():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    k = np.unique(np.round(np.logspace(0, np.log10(256), 60)).astype(int))
    for t, est in ((1, "k-"), (2, "--")):
        a.step(k, [C.hamming_r(int(x), t) for x in k], est, where="post", color="k" if t == 1 else G1,
               label=f"t = {t}")
    a.plot([64], [7], "o", ms=3, color="k")
    a.annotate("(72, 64): 7 + 1 de paridad global", (64, 7), xytext=(3, 11),
               arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.plot([4], [3], "o", ms=3, color="k")
    a.annotate("(7, 4)", (4, 3), xytext=(6, 1.3), arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.set_xscale("log")
    a.set_xticks([1, 4, 16, 64, 256])
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    a.set_xlabel("bits de dato k")
    a.set_ylabel("bits de control r mínimos")
    a.legend(loc="upper left")
    guardar(fig, "cota-hamming")


@grafica
def sindrome():
    H = np.array(HAM.matriz_h(64))
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.imshow(1 - H, cmap="gray", aspect="auto", vmin=-0.4, vmax=1, interpolation="nearest")
    a.add_patch(plt.Rectangle((36.5, -0.5), 1, H.shape[0], fill=False, ec="k", lw=1.2))
    a.annotate("columna 37 = 0100101:\nel síndrome de un error en 37", (37, 3), xytext=(45, -1.6),
               annotation_clip=False, arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.set_yticks(range(8))
    a.set_yticklabels([f"s{j}" for j in range(7)] + ["global"])
    a.set_xticks([0, 1, 2, 4, 8, 16, 32, 64, 71])
    a.set_xlabel("posición en la palabra (negro = 1)")
    fig.tight_layout(pad=0.3)
    fig.savefig(PNG / "37-g-sindrome.png", dpi=300)
    plt.close(fig)


@grafica
def bloque():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    p = np.logspace(-8, -2, 200)
    a.loglog(p, C.p_bloque(64, 0, p), "--", color=G1, label="64 bits sin código (t = 0)")
    a.loglog(p, C.p_bloque(72, 1, p), "k", label="(72, 64) SECDED (t = 1)")
    a.plot([1e-6, 1e-6], [float(C.p_bloque(72, 1, 1e-6)), float(C.p_bloque(64, 0, 1e-6))], "k:", lw=0.6)
    a.text(1.4e-6, 1e-7, "× " + C.coma(float(C.p_bloque(64, 0, 1e-6) / C.p_bloque(72, 1, 1e-6)), 0))
    a.text(3e-5, 1e-11, "pendiente 2")
    a.text(1e-8, 1e-4, "pendiente 1")
    a.set_ylim(1e-14, 1)
    a.set_xlabel("probabilidad de error de un bit p")
    a.set_ylabel("palabra perdida")
    a.legend(loc="lower right", bbox_to_anchor=(1, 0.25))
    guardar(fig, "bloque")


# ---------------------------------------------------------------- convolucionales
@grafica
def conv():
    fig, ejes = plt.subplots(3, 1, figsize=(4.6, 1.8), sharex=True)
    n = np.arange(-1, 9)
    u = (n == 0).astype(int)
    c = VIT.codifica(list(u[1:]) + [0] * 2)
    c0 = [0] + [x for x, _ in c][:9]
    c1 = [0] + [y for _, y in c][:9]
    for a, v, et in zip(ejes, (u, c0, c1), ("u[n]", "c₀[n]", "c₁[n]")):
        ml, _, _ = a.stem(n, v, linefmt="k-", markerfmt="ko", basefmt=" ")
        ml.set_markersize(2.5)
        a.set_ylim(-0.2, 1.5)
        a.set_yticks([])
        a.set_ylabel(et, rotation=0, ha="right", va="center")
        a.spines[["left"]].set_visible(False)
    ejes[1].text(7.4, 0.6, "g₀ = 171₈")
    ejes[2].text(7.4, 0.6, "g₁ = 133₈")
    ejes[2].set_xlabel("n: un 1 aislado a la entrada saca los generadores (peso 5 + 5 = 10)")
    guardar(fig, "conv")


@grafica
def ganancia():
    fig, (a, b) = panel()
    ks = sorted(C.MEJORES)
    df = [min(C.espectro_pesos(k, *C.MEJORES[k], dmax=16)) for k in ks]
    a.bar(ks, df, color=G2, ec="k", lw=0.5, width=0.6)
    for k, d in zip(ks, df):
        a.text(k, d + 0.3, str(d), ha="center")
    a.set_ylim(0, 14.5)
    a.set_xlabel("K")
    a.set_ylabel("distancia libre")
    g = 10 * np.log10(0.5 * np.array(df))
    b.plot(ks, g, "ko-", ms=3, label="blanda: 10 log(R d)")
    b.plot(ks, g - 10 * math.log10(2), "o--", ms=3, color=G1, mfc="white", label="dura: 3 dB menos")
    b.set_xlabel("K")
    b.set_ylabel("ganancia asintótica (dB)")
    b.set_ylim(0, 9)
    b.legend(loc="lower right")
    guardar(fig, "ganancia")


@grafica
def union():
    fig, (a, b) = panel()
    esp = C.espectro_pesos(VIT.K, VIT.G0, VIT.G1, 24)
    e4 = 10 ** 0.4
    d = np.array(list(esp))
    t = np.array([bd * float(C.qfun(math.sqrt(2 * 0.5 * dd * e4))) for dd, (_, bd) in esp.items()])
    ml, _, _ = a.stem(d, t, linefmt="k-", markerfmt="ko", basefmt=" ")
    ml.set_markersize(2.5)
    a.set_yscale("log")
    a.set_xlabel("peso d del camino de error")
    a.set_ylabel("término B_d Q(·) a 4 dB")
    a.set_xticks([10, 14, 18, 22])
    x, y = C.curva("q3")
    e = np.linspace(1.5, 6, 100)
    b.semilogy(e, C.cota_union(e), "k", label="cota de la unión")
    b.semilogy(x, y, "o", ms=2.5, color="k", mfc="white", label="modelo de 37b, Q = 3")
    b.set_ylim(1e-7, 1e-1)
    b.set_xlim(1.5, 6)
    b.set_xlabel("Eb/N0 (dB)")
    b.set_ylabel("BER")
    b.legend(loc="lower left")
    guardar(fig, "union")


# ---------------------------------------------------------------- Viterbi
def enrejado_k3(r0, r1):
    """Métricas y decisiones de un enrejado K = 3 (generadores 7, 5) con el modelo de 37b."""
    m = [0, 13, 13, 13]
    hist, decs = [m], []
    for a, b in zip(r0, r1):
        m, d = VIT.acs(m, a, b, k=3, g0=0o7, g1=0o5, q=3, w=9)
        hist.append(m)
        decs.append(d)
    return hist, decs


@grafica
def acs():
    info = [1, 0, 1, 1, 0, 0]
    c = VIT.codifica(info, k=3, g0=0o7, g1=0o5)
    r0 = [7 * x for x, _ in c]
    r1 = [7 * y for _, y in c]
    r0[2], r1[3] = 3, 2                       # dos símbolos dudosos
    hist, decs = enrejado_k3(r0, r1)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    T = len(decs)
    for t in range(T):
        for j in range(4):
            p0 = (j << 1) & 3
            for b in (0, 1):
                p = p0 | b
                sel = ((decs[t] >> j) & 1) == b
                a.plot([t, t + 1], [p, j], color="k" if sel else G3, lw=1.0 if sel else 0.6, zorder=2 if sel else 1)
    for t in range(T + 1):
        for j in range(4):
            v = hist[t][j] % 512
            a.text(t, j + 0.22, str(v), ha="center", fontsize=7)
            a.plot(t, j, "o", ms=2.5, color="k", zorder=3)
    s = 0
    camino = [0]
    for t in range(T - 1, -1, -1):
        s = ((s << 1) & 3) | ((decs[t] >> s) & 1)
        camino.append(s)
    a.plot(range(T, -1, -1), camino, color="k", lw=2.4, alpha=0.35, zorder=0)
    a.set_yticks(range(4))
    a.set_yticklabels(["00", "01", "10", "11"])
    a.set_ylim(-0.4, 3.6)
    a.invert_yaxis()
    a.set_xlabel("paso n (K = 3, generadores 7 y 5; negro: rama superviviente; banda: el rastreo)")
    a.set_ylabel("estado")
    guardar(fig, "acs")


@grafica
def metrica():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    y = np.linspace(-3.5, 3.5, 500)
    sigma = math.sqrt(1 / (2 * 0.5 * 10 ** 0.3))      # 3 dB con tasa 1/2
    for mu, et, est in ((1, "bit 0 (+1)", "k-"), (-1, "bit 1 (−1)", "--")):
        a.plot(y, np.exp(-(y - mu) ** 2 / (2 * sigma ** 2)) / (sigma * math.sqrt(2 * math.pi)), est,
               color="k" if mu == 1 else G1, label=et)
    for u in np.arange(-1.5, 1.51, 0.5):
        a.axvline(u, color=G2, lw=0.5)
    for q in range(8):
        centro = -(q - 4 + 0.5) * 0.5
        a.text(max(min(centro, 2.6), -2.6), 0.62, str(q), ha="center")
    a.text(-3.4, 0.62, "r =")
    a.set_ylim(0, 0.7)
    a.set_xlabel("muestra recibida y (Eb/N0 = 3 dB); líneas: umbrales del cuantificador de 3 bits")
    a.set_ylabel("densidad")
    a.legend(loc="upper right", bbox_to_anchor=(1, 0.9))
    guardar(fig, "metrica")


@grafica
def modular():
    rng = random.Random(4)
    info = [rng.getrandbits(1) for _ in range(150)]
    c = VIT.codifica(info + [0] * 6)
    sigma = math.sqrt(1 / (2 * 0.5 * 10 ** 0.2))
    r0 = [VIT.cuantifica(1 - 2 * a + rng.gauss(0, sigma)) for a, _ in c]
    r1 = [VIT.cuantifica(1 - 2 * b + rng.gauss(0, sigma)) for _, b in c]
    # métricas verdaderas (sin módulo) y las del hardware (módulo 2^9)
    S = 64
    m = [0] + [VIT.PEN] * 63
    mm = list(m)
    lo, hi, h0, hm = [], [], [], []
    for a, b in zip(r0, r1):
        nuevo = []
        for j in range(S):
            u, p0 = j >> 5, (j << 1) & 63
            x = m[p0] + VIT.rama(a, b, *VIT.salidas(u, p0))
            y = m[p0 | 1] + VIT.rama(a, b, *VIT.salidas(u, p0 | 1))
            nuevo.append(min(x, y))
        m = nuevo
        mm, _ = VIT.acs(mm, a, b)
        assert all((v - w) % 512 == 0 for v, w in zip(m, mm))
        lo.append(min(m))
        hi.append(max(m))
        h0.append(m[0])
        hm.append(mm[0])
    t = np.arange(1, len(lo) + 1)
    fig, (a, b) = panel()
    a.fill_between(t, lo, hi, color=G3, label="de la menor a la mayor")
    a.plot(t, h0, "k", lw=0.7, label="estado 0")
    a.set_xlabel("paso n")
    a.set_ylabel("métrica verdadera")
    a.legend(loc="lower right")
    b.plot(t, hm, "k", lw=0.7, label="estado 0, módulo 2⁹")
    b.plot(t, np.array(hi) - np.array(lo), color=G1, lw=0.7, label="dispersión")
    b.axhline(256, color=G1, ls="--", lw=0.6)
    b.text(100, 150, "2⁸: límite de\nla comparación")
    b.set_ylim(0, 560)
    b.set_xlabel("paso n")
    b.legend(loc="upper left")
    guardar(fig, "modular")


# ---------------------------------------------------------------- Reed-Solomon
@grafica
def singleton():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    R = np.linspace(0, 1, 200)
    a.plot(R, 1 - R, "k", label="Singleton: δ ≤ 1 − R")
    dd = np.linspace(1e-4, 0.5, 300)
    h2 = lambda x: -x * np.log2(x) - (1 - x) * np.log2(1 - x)  # noqa: E731
    a.plot(1 - h2(dd / 2), dd, "--", color=G1, label="cota de Hamming, binarios")
    a.plot(1 - h2(dd), dd, ":", color=G1, label="Gilbert-Varshamov, binarios")
    for k in (191, 223, 239):
        a.plot(k / 255, (255 - k + 1) / 255, "o", ms=3, color="k")
    a.text(0.6, 0.33, "RS(255, k)")
    for r in (3, 4, 5, 6, 7):
        n = 2 ** r - 1
        a.plot((n - r) / n, 3 / n, "s", ms=2.5, color="k", mfc="white")
    a.text(0.42, 0.05, "Hamming (d = 3)")
    a.set_xlim(0, 1)
    a.set_ylim(0, 1)
    a.set_xlabel("tasa R = k/n")
    a.set_ylabel("δ = d_min / n")
    a.legend(loc="upper right")
    guardar(fig, "singleton")


@grafica
def rafaga():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    m, t = 8, 16
    b = np.arange(1, 160)
    a.step(b, np.ceil((b - 1) / m) + 1, "k", where="post", label="peor alineación: ⌈(b − 1)/m⌉ + 1")
    a.step(b, np.ceil(b / m), "--", color=G1, where="post", label="ráfaga alineada: ⌈b/m⌉")
    a.axhline(t, color=G1, lw=0.6)
    bmax = (t - 1) * m + 1
    a.axvline(bmax, color=G1, lw=0.6, ls=":")
    a.text(bmax + 3, 8.5, f"b ≤ {bmax} bits:\nse corrige siempre")
    a.text(3, t - 0.8, "t = 16 (RS(255, 223))", va="top")
    a.set_xlabel("longitud de la ráfaga b (bits), símbolos de m = 8 bits")
    a.set_ylabel("símbolos tocados")
    a.legend(loc="upper left")
    guardar(fig, "rafaga")


# ---------------------------------------------------------------- aleatorizador
@grafica
def aleatorizador():
    fig, (a, b) = panel()
    x = [1] * 40 + [0] * 40
    y = ALE.procesa(x, 0x5D)
    n = np.arange(len(x))
    a.step(n, np.array(x) + 1.4, "k", where="post", lw=0.7)
    a.step(n, y, "k", where="post", lw=0.7)
    a.text(81, 1.8, "x")
    a.text(81, 0.4, "y")
    a.set_yticks([])
    a.set_xlabel("n")
    a.spines[["left"]].set_visible(False)
    z = ALE.procesa([0] * 127 * 100)              # la secuencia del LFSR, cien periodos
    rachas, k = [], 1
    for i in range(1, len(z)):
        if z[i] == z[i - 1]:
            k += 1
        else:
            rachas.append(k)
            k = 1
    L = np.arange(1, 10)
    h = np.array([rachas.count(int(v)) for v in L]) / len(rachas)
    b.semilogy(L, h, "ko", ms=3, mfc="white", label="secuencia de 37c")
    b.semilogy(L, 2.0 ** -L, "k--", lw=0.6, label="bits al azar: 2⁻ᴸ")
    b.set_xlabel("longitud de racha L")
    b.set_ylabel("fracción de rachas")
    b.legend(loc="lower left")
    guardar(fig, "aleatorizador")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
