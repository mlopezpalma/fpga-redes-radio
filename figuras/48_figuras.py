"""Figuras grandes del capítulo 48: arquitecturas de 48a y 48b, espectro OFDM, canal y prefijo, PAPR, DSSS,
espectrograma y SER de LoRa, la red que reconoce la modulación y los diagramas de tiempos de las trazas del banco
(evidencia/trazas/48a-ofdm-arranque.json y 48b-chirp-arranque.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/43-<nombre>.png.
Uso: python figuras/48_figuras.py [nombre ...]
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

from calculos import cap48 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"
O, L = C.OFDM, C.LORA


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
    fig.savefig(PNG / f"48-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


# ---------------------------------------------------------------- arquitecturas
@figura
def arquitectura_ofdm():
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    a.set_xlim(0, 12.6)
    a.set_ylim(0.0, 4.6)
    a.axis("off")
    caja(a, 0.1, 2.4, 1.9, 1.4, "contador t\n0…79; k = t\npide si k es\nun dato", fs=7)
    flecha(a, 2.0, 3.1, 2.35, 3.1)
    caja(a, 2.35, 2.4, 1.6, 1.4, "QPSK ±A,\npiloto ±AP\no cero", fs=7)
    registro(a, 4.05, 2.4, 1.4)
    flecha(a, 4.23, 3.1, 4.6, 3.1)
    caja(a, 4.6, 2.4, 2.1, 1.4, "IFFT de 64\n(ifft64 de 28a)\n6 etapas SDF", gris="0.9", fs=7)
    flecha(a, 6.7, 3.1, 7.05, 3.1)
    caja(a, 7.05, 2.4, 2.1, 1.4, "BRAM 2 × 64\nescribe y_k en\nuna mitad", gris="0.9", fs=7)
    registro(a, 9.25, 2.4, 1.4)
    flecha(a, 9.43, 3.1, 9.8, 3.1)
    caja(a, 9.8, 2.4, 1.5, 1.4, "registro\nde salida", fs=7)
    flecha(a, 11.3, 3.1, 11.7, 3.1)
    a.text(11.75, 3.1, "sal_re\nsal_im", va="center", fontsize=7)
    caja(a, 7.05, 0.75, 2.1, 1.1, "lectura r = 0…79:\n48…63, 0…63", fs=7)
    flecha(a, 8.1, 1.85, 8.1, 2.4)
    a.annotate("", (7.05, 1.3), (5.9, 1.3), arrowprops={"arrowstyle": "->", "lw": 0.7})
    a.text(3.0, 1.3, "y_k = 63: símbolo completo,\ncambia de mitad", fontsize=7, va="center")
    for x, tx in ((1.05, "etapa 1"), (3.15, "subportadora"), (5.65, "etapa 2"), (8.1, "etapa 3"),
                  (10.55, "etapa 4")):
        a.text(x, 4.1, tx, ha="center", fontsize=7)
    a.text(6.3, 0.15, "rectángulo gris = registro; la IFFT avanza 64 de cada 80 ciclos y la salida, los 80",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-ofdm", comas=False)


@figura
def arquitectura_lora():
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    a.set_xlim(0, 12.6)
    a.set_ylim(0.0, 4.6)
    a.axis("off")
    a.text(0.0, 3.4, "x[n]", va="center", fontsize=7)
    flecha(a, 0.55, 3.4, 1.0, 3.4)
    caja(a, 1.0, 3.0, 1.3, 0.8, "retardo\n2 ciclos", fs=7)
    caja(a, 1.0, 1.3, 1.3, 1.3, "chirp s = 0\nn, fase p,\nBRAM M", gris="0.9", fs=7)
    flecha(a, 2.3, 3.4, 2.8, 3.4)
    flecha(a, 2.3, 1.95, 3.25, 2.9)
    caja(a, 2.8, 2.9, 1.6, 1.0, "x · conj(c)\n4 DSP", fs=7)
    registro(a, 4.5, 2.9, 1.0)
    flecha(a, 4.68, 3.4, 5.0, 3.4)
    caja(a, 5.0, 2.9, 1.4, 1.0, "redondeo\n>> 15, sat.", fs=7)
    registro(a, 6.5, 2.9, 1.0)
    flecha(a, 6.68, 3.4, 7.0, 3.4)
    caja(a, 7.0, 2.9, 1.8, 1.0, "FFT de M = 2ˢᶠ\n(fft de 28a)", gris="0.9", fs=7)
    flecha(a, 8.8, 3.4, 9.1, 3.4)
    caja(a, 9.1, 2.9, 1.3, 1.0, "re² + im²\n2 DSP", fs=7)
    registro(a, 10.5, 2.9, 1.0)
    flecha(a, 10.68, 3.4, 11.0, 3.4)
    caja(a, 11.0, 2.9, 1.3, 1.0, "máximo\ndel bloque", fs=7)
    flecha(a, 11.65, 2.9, 11.65, 2.2)
    a.text(11.65, 1.95, "sim, pico", ha="center", fontsize=7)
    a.text(1.65, 0.85, "el mismo generador de 48b\nque emite los símbolos", ha="center", fontsize=7)
    a.text(6.3, 0.15, "rectángulo gris = registro; ent_val avanza el chirp y la FFT: admite huecos",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-lora", comas=False)


# ---------------------------------------------------------------- OFDM
@figura
def espectro_ofdm():
    rng = np.random.default_rng(43)
    re, im = O.ofdm(rng.integers(0, 4, 400 * len(O.DATOS)).tolist())
    x = (re + 1j * im).astype(complex)
    nfft = 1024
    seg = x[:len(x) // nfft * nfft].reshape(-1, nfft) * np.hanning(nfft)
    P = np.fft.fftshift(np.mean(np.abs(np.fft.fft(seg, axis=1)) ** 2, axis=0))
    f = np.fft.fftshift(np.fft.fftfreq(nfft)) * 64
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.3, 3.4))
    d = 10 * np.log10(P / P.max())
    a.plot(f, d, color="k", lw=0.6)
    a.set_xlim(-32, 32)
    a.set_ylim(-60, 3)
    a.set_xlabel("frecuencia (en subportadoras, $f/\\Delta f$)")
    a.set_ylabel("dB")
    for k, p in O.PILOTOS.items():
        kk = k if k < 32 else k - 64
        a.annotate("piloto", (kk, 0), xytext=(kk, 9), ha="center", fontsize=7,
                   arrowprops={"arrowstyle": "->", "lw": 0.5})
    a.set_ylim(-60, 14)
    a.text(0, -45, "k = 0\nnula", ha="center", fontsize=7)
    a.text(29.5, -45, "guarda", ha="center", fontsize=7)
    a.text(-29.5, -45, "guarda", ha="center", fontsize=7)
    sel = (f > -6.5) & (f < 6.5)
    b.plot(f[sel], d[sel], color="k", lw=0.8)
    b.set_xlabel("ampliación cerca de continua")
    b.set_ylabel("dB")
    for k in range(-6, 7):
        b.axvline(k, color=G2, lw=0.4, ls=":")
    guardar(fig, "espectro-ofdm")


@figura
def canal_constelacion():
    rng = np.random.default_rng(431)
    h = C.canal_banco()
    H = np.fft.fft(h, 64)
    fig, ax = plt.subplots(1, 3, figsize=(5.4, 2.0))
    casos = [("sin ecualizar, prefijo 16", 16, False), ("ecualizado, prefijo 16", 16, True),
             ("ecualizado, prefijo 4", 4, True)]
    for a, (tit, cp, eq) in zip(ax, casos):
        X = (rng.choice([-1, 1], (60, 64)) + 1j * rng.choice([-1, 1], (60, 64))) / np.sqrt(2)
        x = np.fft.ifft(X, axis=1)
        tx = np.concatenate([np.concatenate([xi[-cp:], xi]) for xi in x])
        y = np.convolve(tx, h)[:len(tx)]
        y = y + (rng.standard_normal(len(y)) + 1j * rng.standard_normal(len(y))) * 10 ** (-30 / 20) / 8 / np.sqrt(2)
        Y = np.fft.fft(y.reshape(60, 64 + cp)[1:, cp:], axis=1)
        Z = (Y / H if eq else Y)[:, O.DATOS].ravel()
        a.plot(Z.real, Z.imag, ".", ms=1, color="k")
        a.set_aspect("equal")
        a.set_xlim(-2.2, 2.2)
        a.set_ylim(-2.2, 2.2)
        a.set_title(tit, fontsize=7)
        a.set_xticks([-2, 0, 2])
        a.set_yticks([-2, 0, 2])
    guardar(fig, "canal-constelacion")


@figura
def papr_ccdf():
    fig, a = plt.subplots(figsize=(5.2, 2.6))
    g = np.linspace(2, 13, 300)
    for n, ls in ((12, ":"), (52, "-"), (208, "--"), (832, "-.")):
        a.semilogy(g, C.ccdf_papr(g, n), color="k", ls=ls, label=f"$N_a$ = {n}")
    p = C.sim()["papr"]
    a.semilogy(p["rejilla"], np.maximum(p["ccdf"], 1e-9), "o", ms=3, mfc="white", color="k",
               label="modelo de 48a ($N_a$ = 52)")
    a.set_ylim(1e-4, 1.5)
    a.set_xlim(2, 13)
    a.set_xlabel("γ (dB)")
    a.set_ylabel("P(PAPR > γ)")
    a.legend(loc="lower left", fontsize=7)
    guardar(fig, "papr-ccdf")


# ---------------------------------------------------------------- DSSS
@figura
def dsss_interferencia():
    rng = np.random.default_rng(43)
    nc, sps, nb = 31, 2, 2000
    c = rng.choice([-1, 1], nb * nc)                              # código largo, aperiódico
    d = rng.choice([-1, 1], nb)
    chips = np.repeat(np.repeat(d, nc) * c, sps)
    n = np.arange(len(chips))
    tono = np.sqrt(10) * np.exp(2j * np.pi * 0.1 * n)               # 10 dB por encima de la señal
    r = chips + tono + 0.05 * (rng.standard_normal(len(n)) + 1j * rng.standard_normal(len(n)))
    ref = np.repeat(c, sps)
    des = r * ref

    def psd(x):
        seg = x[:len(x) // 2048 * 2048].reshape(-1, 2048) * np.hanning(2048)
        P = np.fft.fftshift(np.mean(np.abs(np.fft.fft(seg, axis=1)) ** 2, axis=0))
        return np.fft.fftshift(np.fft.fftfreq(2048)), 10 * np.log10(P / P.max())
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.1), sharey=True)
    for ax, x, tit in ((a, r, "recibido: señal ensanchada + tono"), (b, des, "tras multiplicar por el código")):
        f, P = psd(x)
        ax.plot(f, P, color="k", lw=0.5)
        ax.set_title(tit, fontsize=7)
        ax.set_xlabel("f / $f_s$")
        ax.set_xlim(-0.5, 0.5)
        ax.set_ylim(-60, 3)
    a.set_ylabel("dB")
    a.text(0.12, -6, "tono (+10 dB)", fontsize=7)
    a.text(-0.45, -45, "señal: $N_c$ = 31 chips por bit", fontsize=7)
    b.text(0.04, -6, "el dato, estrecho", fontsize=7)
    b.text(-0.45, -52, "el tono, ensanchado", fontsize=7)
    guardar(fig, "dsss-interferencia")


# ---------------------------------------------------------------- LoRa
@figura
def lora_espectrograma():
    sims = [0, 0, 0, 0, 40, 100, 7, 127]
    re, im = L.chirp(sims)
    x = (re + 1j * im) / 32767
    fig, a = plt.subplots(figsize=(5.3, 2.3))
    a.specgram(x, NFFT=32, noverlap=28, Fs=1.0, cmap="Greys", sides="twosided")
    a.set_xlabel("n (chips; 128 por símbolo, SF = 7)")
    a.set_ylabel("f / BW")
    for i, s in enumerate(sims):
        a.text(i * 128 + 64, 0.42, str(s), ha="center", fontsize=7, color="k",
               bbox={"fc": "white", "ec": "none", "pad": 0.5})
    a.set_xlim(0, len(sims) * 128)
    a.set_ylim(-0.5, 0.5)
    a.text(256, -0.47, "preámbulo: cuatro chirps de s = 0", ha="center", fontsize=7,
           bbox={"fc": "white", "ec": "none", "pad": 0.5})
    guardar(fig, "lora-espectrograma")


@figura
def lora_ser():
    s = C.sim()["lora"]
    fig, a = plt.subplots(figsize=(5.3, 2.8))
    for sf in range(7, 13):
        x = np.arange(-28, -4, 0.25)
        a.semilogy(x, [max(C.ser_lora(v, sf), 1e-9) for v in x], color="k", lw=0.6)
        d = s[str(sf)]
        e = np.array(d["ser"])
        ok = e > 0
        a.semilogy(np.array(d["snr"])[ok], e[ok], "o", ms=2.5, mfc="white", color="k")
        a.axvline(C.SEMTECH_SNR[sf], color=G2, lw=0.6, ls="--")
        a.text(C.SEMTECH_SNR[sf], 2.2, f"SF{sf}", fontsize=7, ha="center", color=G1)
    for clave, mk, et in (("hw7", "s", "modelo entero de 48b, SF = 7"),
                          ("hw7_recorte", "^", "ídem, con recorte de la entrada")):
        hw = s[clave]
        e = np.array(hw["ser"])
        ok = e > 0
        a.semilogy(np.array(hw["snr"])[ok], e[ok], mk, ms=3, color="k" if mk == "s" else G1, label=et)
    a.plot([], [], "o", ms=2.5, mfc="white", color="k", label="simulación en coma flotante")
    a.plot([], [], color="k", lw=0.6, label="teoría: integral de la SER")
    a.plot([], [], color=G2, ls="--", lw=0.6, label="SNR del demodulador, hoja SX1276")
    a.set_ylim(1e-3, 4)
    a.set_xlim(-28, -5)
    a.set_xlabel("SNR por muestra en el ancho de banda BW (dB)")
    a.set_ylabel("tasa de error de símbolo")
    a.legend(loc="lower left", fontsize=7)
    guardar(fig, "lora-ser")


# ---------------------------------------------------------------- red
@figura
def red_confusion():
    red = C.sim()["red"]
    clases = red["clases"]
    snrs = [int(s) for s in red["por_snr"]]
    fig = plt.figure(figsize=(5.4, 4.6))
    a = fig.add_subplot(2, 1, 1)
    marcas = ["o", "s", "^", "v", "D", "x", "+"]
    for i, (c, m) in enumerate(zip(clases, marcas)):
        acc = [np.array(red["por_snr"][str(s)]["confusion"])[i, i] / 400 * 100 for s in snrs]
        a.plot(snrs, acc, m + "-", ms=3, mfc="white", color=G1, lw=0.5, label=c)
    a.plot(snrs, [100 * red["por_snr"][str(s)]["acierto"] for s in snrs], "k-", lw=1.4, label="total")
    a.set_xlabel("SNR (dB)")
    a.set_ylabel("aciertos (%)")
    a.legend(loc="lower right", ncol=4, fontsize=7)
    a.set_ylim(0, 102)
    for j, s in enumerate(("-10", "0")):
        b = fig.add_subplot(2, 2, 3 + j)
        cm = np.array(red["por_snr"][s]["confusion"]) / 400 * 100
        b.imshow(cm, cmap="Greys", vmin=0, vmax=100)
        for (r, q), v in np.ndenumerate(cm):
            if v >= 1:
                b.text(q, r, f"{v:.0f}", ha="center", va="center", fontsize=7,
                       color="white" if v > 55 else "k")
        b.set_xticks(range(7))
        b.set_yticks(range(7))
        cortas = ["BPSK", "QPSK", "16Q", "FSK", "OFDM", "DSSS", "LoRa"]
        b.set_xticklabels(cortas, fontsize=7, rotation=90)
        b.set_yticklabels(cortas, fontsize=7)
        b.set_title(f"SNR = {s.replace('-', '−')} dB (% de cada fila)", fontsize=7)
        b.set_xlabel("decidida", fontsize=7)
        if j == 0:
            b.set_ylabel("verdadera", fontsize=7)
    guardar(fig, "red-confusion", comas=False)


# ---------------------------------------------------------------- diagramas de tiempos (trazas reales)
@figura
def ondas_ofdm():
    d = C.traza("48a-ofdm-arranque")["datos"]
    v0 = d["sal_val"].index(1)
    ondas.dibujar("48a-ofdm-arranque", PNG / "48-ondas-ofdm.png",
                  [("clk", "reloj"), ("pide", "bit"), ("sal_val", "bit"), ("sal_ini", "bit"),
                   ("sal_re", "analogica"), ("sal_im", "analogica")], desde=v0 - 8, hasta=v0 + 28,
                  ancho_in=5.4, formato="d")


@figura
def ondas_chirp():
    ondas.dibujar("48b-chirp-arranque", PNG / "48-ondas-chirp.png",
                  [("clk", "reloj"), ("en", "bit"), ("pide", "bit"), ("s", "bus"),
                   ("val", "bit"), ("ini", "bit"), ("re", "analogica"), ("im", "analogica")],
                  desde=116, hasta=148, ancho_in=5.4, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
