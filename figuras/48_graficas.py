"""Gráficas pequeñas del capítulo 48: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de los
modelos de hdl/48a-ofdm y hdl/48b-lora (por calculos/cap48.py), de evidencia/48-sim.json o de NumPy.
Salida: png/48-g-<nombre>.png.   Uso: python figuras/48_graficas.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap48 as C  # noqa: E402
from calculos import cap48_sim as S  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
O, M = C.OFDM, C.LORA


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
    fig.savefig(PNG / f"48-g-{nombre}.png", dpi=300)
    plt.close(fig)


def un_simbolo(semilla=43):
    rng = np.random.default_rng(semilla)
    re, im = O.simbolo(rng.integers(0, 4, len(O.DATOS)).tolist())
    return (re + 1j * im).astype(complex)


# ---------------------------------------------------------------- OFDM
@grafica
def simbolo():
    fig, (a, b) = panel(2)
    n = np.linspace(0, 64, 641)
    for k, ls in ((1, "-"), (2, "--"), (3, ":")):
        a.plot(n, np.cos(2 * np.pi * k * n / 64), color="k" if k == 1 else G1, ls=ls, label=f"k = {k}")
    a.set_xlabel("n (muestras)")
    a.set_ylabel("Re de $e^{j2\\pi kn/N}$")
    a.legend(loc="lower left", ncol=3, fontsize=7)
    a.set_ylim(-1.6, 1.3)
    x = un_simbolo()
    b.plot(np.arange(len(x)), x.real, color="k", lw=0.7, label="Re x[n]")
    b.plot(np.arange(len(x)), np.abs(x), color=G2, lw=0.7, label="|x[n]|")
    b.axvspan(0, 16, color="0.9")
    b.text(8, b.get_ylim()[1] * 0.85, "prefijo", ha="center", fontsize=7)
    b.set_xlabel("n (salida de 48a)")
    b.legend(loc="lower right", fontsize=7)
    guardar(fig, "simbolo")


@grafica
def ortogonal():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    N = 64
    d = np.linspace(-4.5, 4.5, 2001)
    n = np.arange(N)
    v = np.abs(np.exp(2j * np.pi * np.outer(d, n) / N).mean(axis=1))
    a.plot(d, v, color="k")
    di = np.arange(-4, 5)
    a.plot(di, [1 if x == 0 else 0 for x in di], "o", ms=3, color="k")
    a.set_xlabel("k − l (puede ser fraccionario: error de frecuencia)")
    a.set_ylabel("|suma|/N")
    a.annotate("enteros ≠ 0: exactamente 0", (2, 0), xytext=(2.2, 0.5), fontsize=7,
               arrowprops={"arrowstyle": "->", "lw": 0.5})
    guardar(fig, "ortogonal")


@grafica
def espectro():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    f = np.linspace(-3.5, 3.5, 1401)
    for k in range(-2, 3):
        a.plot(f, np.sinc(f - k), color="k" if k == 0 else G1, lw=0.9 if k == 0 else 0.6)
        a.plot(k, 1, "o", ms=2.5, color="k")
    for k in range(-2, 3):
        a.axvline(k, color=G2, lw=0.4, ls=":")
    a.axhline(0, color=G2, lw=0.4)
    a.set_xlabel("f·T (en separaciones Δf = 1/T)")
    a.set_ylabel("$S_k(f)/T$")
    guardar(fig, "espectro")


@grafica
def canal():
    fig, (a, b) = panel(2)
    h = C.canal_banco()
    a.stem(np.arange(len(h)), np.abs(h), linefmt="k-", markerfmt="ko", basefmt=" ")
    a.axvspan(-0.5, 16.5, color="0.93")
    a.set_xlim(-0.5, 18)
    a.text(13, 0.8, "cabe en\nel prefijo", ha="center", fontsize=7)
    a.set_xlabel("m (retardo en muestras)")
    a.set_ylabel("|h[m]|")
    x1, x2 = un_simbolo(1), un_simbolo(2)
    y = np.convolve(np.concatenate([x1, x2]), h)[:160]
    b.plot(np.arange(160), np.abs(y), color="k", lw=0.6)
    b.axvspan(80, 80 + len(h) - 1, color="0.8")
    b.axvspan(80, 96, color="0.93", zorder=0)
    b.annotate("ISI dentro\ndel prefijo", (85, 6000), xytext=(102, 8500), fontsize=7, va="center",
               arrowprops={"arrowstyle": "->", "lw": 0.5})
    b.set_ylim(0, 9600)
    b.set_xlabel("n (dos símbolos tras el canal)")
    b.set_ylabel("|y[n]|")
    guardar(fig, "canal")


@grafica
def circular():
    fig, (a, b) = panel(2, sharey=True)
    rng = np.random.default_rng(5)
    h = C.canal_banco()
    for ax, cp, tit in ((a, 16, "prefijo de 16 ≥ L − 1 = 9"), (b, 4, "prefijo de 4 < L − 1")):
        X = [np.exp(2j * np.pi * rng.integers(0, 4, 64) / 4) for _ in range(2)]
        x = [np.fft.ifft(Xk) for Xk in X]
        tx = np.concatenate([np.concatenate([xi[-cp:], xi]) for xi in x])
        y = np.convolve(tx, h)[64 + cp + cp:64 + cp + cp + 64]
        circ = np.fft.ifft(np.fft.fft(x[1]) * np.fft.fft(h, 64))
        ax.semilogy(np.arange(64), np.abs(y - circ) / np.sqrt(np.mean(np.abs(circ) ** 2)) + 1e-17,
                    color="k", lw=0.7)
        ax.set_title(tit, fontsize=7)
        ax.set_xlabel("n")
    a.set_ylabel("|lineal − circular| / rms")
    guardar(fig, "circular")


@grafica
def una_toma():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.4, 1]})
    H = np.fft.fft(C.canal_banco(), 64)
    k = np.arange(-32, 32)
    Hs = np.fft.fftshift(H)
    a.plot(k, 20 * np.log10(np.abs(Hs)), color="k")
    act = np.array([kk if kk < 32 else kk - 64 for kk in O.DATOS])
    a.plot(act, 20 * np.log10(np.abs(H[O.DATOS])), "o", ms=2, color="k")
    a.set_xlabel("subportadora k")
    a.set_ylabel("$|H_k|$ (dB)")
    rng = np.random.default_rng(3)
    datos = rng.integers(0, 4, 4 * 48).tolist()
    re, im = O.ofdm(datos)
    x = re + 1j * im
    y = np.convolve(x, C.canal_banco())[:len(x)]
    y = y + rng.standard_normal(len(y)) * 60 + 1j * rng.standard_normal(len(y)) * 60
    Y = np.fft.fft(y.reshape(-1, 80)[:, 16:], axis=1)
    Xe = (Y / H)[:, O.DATOS].ravel()
    Yd = Y[:, O.DATOS].ravel()
    b.plot(Yd.real / O.A, Yd.imag / O.A, ".", ms=1.5, color=G2, label="$Y_k$")
    b.plot(Xe.real / O.A, Xe.imag / O.A, ".", ms=1.5, color="k", label="$Y_k/H_k$")
    b.set_aspect("equal")
    b.set_xlim(-2.2, 2.2)
    b.set_ylim(-2.2, 2.2)
    b.legend(loc="upper left", fontsize=7, handletextpad=0.1, markerscale=3)
    guardar(fig, "una-toma")


@grafica
def eficiencia():
    fig, (a, b) = panel(2)
    r = np.linspace(0, 0.5, 200)
    a.plot(r, 100 / (1 + r), color="k")
    a.plot(0.25, 80, "o", ms=3, color="k")
    a.annotate("802.11a: 16/64", (0.25, 80), xytext=(0.28, 90), fontsize=7)
    a.set_xlabel("$N_{cp}/N$")
    a.set_ylabel("η (%)")
    b.plot(r, 10 * np.log10(1 + r), color="k")
    b.plot(0.25, 10 * np.log10(1.25), "o", ms=3, color="k")
    b.set_xlabel("$N_{cp}/N$")
    b.set_ylabel("pérdida de SNR (dB)")
    guardar(fig, "eficiencia")


@grafica
def papr():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    x = un_simbolo(11)[16:]
    p = np.abs(x) ** 2 / np.mean(np.abs(x) ** 2)
    a.plot(np.arange(64), p, color="k", lw=0.7)
    a.axhline(1, color=G1, ls="--", lw=0.6)
    a.axhline(p.max(), color=G2, lw=0.6)
    a.text(1, p.max() * 0.9, f"pico: PAPR = {10 * np.log10(p.max()):.1f} dB".replace(".", ","), fontsize=7,
           va="top")
    a.text(50, 1.2, "media = 1", fontsize=7)
    a.set_xlabel("n (un símbolo de 48a sin prefijo)")
    a.set_ylabel("$|x[n]|^2 / E|x|^2$")
    guardar(fig, "papr")


@grafica
def ccdf():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    p = C.sim()["papr"]
    g = np.linspace(3, 12, 200)
    a.semilogy(g, C.ccdf_papr(g, 52), color="k", label="teoría, $N_a$ = 52")
    a.semilogy(p["rejilla"], np.maximum(p["ccdf"], 1e-9), "o", ms=2.5, mfc="white", color="k",
               label=f"modelo de 48a ({p['n']} símbolos)")
    a.set_ylim(1e-4, 1.5)
    a.set_xlim(3, 12)
    a.set_xlabel("γ (dB)")
    a.set_ylabel("P(PAPR > γ)")
    a.legend(loc="lower left")
    guardar(fig, "ccdf")


# ---------------------------------------------------------------- DSSS
@grafica
def dsss():
    fig, (a, b) = panel(2)
    rng = np.random.default_rng(43)
    nc, snr = 11, -5.0
    sig = np.sqrt(1 / (2 * 10 ** (snr / 10)))
    d = rng.choice([-1, 1], 4000)
    r = d[:, None] * C.BARKER[None, :] + sig * np.sqrt(2) * rng.standard_normal((4000, nc))
    chip = (r * C.BARKER[None, :])[:, 0]
    z = (r * C.BARKER[None, :]).mean(axis=1)
    bins = np.linspace(-5, 5, 80)
    a.hist(chip, bins, color=G2, label="un chip", density=True)
    a.hist(z, bins, histtype="step", color="k", label="desensanchado", density=True)
    a.set_ylim(0, 0.55)
    a.legend(loc="upper center", fontsize=7, ncol=2)
    a.set_xlabel("variable de decisión (dato +1 o −1)")
    n = np.logspace(0, 3.2, 100)
    b.semilogx(n, 10 * np.log10(n), color="k")
    for nn in (11, 31, 127, 1023):
        b.plot(nn, 10 * np.log10(nn), "o", ms=2.5, color="k")
        b.annotate(str(nn), (nn, 10 * np.log10(nn)), xytext=(-12, 4), textcoords="offset points", fontsize=7)
    b.set_xlabel("$N_c$ (chips por bit)")
    b.set_ylabel("$G_p$ (dB)")
    guardar(fig, "dsss")


@grafica
def barker():
    fig, (a, b) = panel(2)
    a.step(np.arange(12), np.append(C.BARKER, C.BARKER[-1]), where="post", color="k")
    a.set_xlabel("chip i")
    a.set_xticks(range(0, 12, 2))
    a.set_ylabel("$c_i$")
    a.set_yticks([-1, 1])
    ac = C.autocorr_barker()
    m = np.arange(-10, 11)
    b.stem(m, ac, linefmt="k-", markerfmt="ko", basefmt=" ")
    b.set_xlabel("desplazamiento m (chips)")
    b.set_ylabel("R[m]")
    guardar(fig, "barker")


# ---------------------------------------------------------------- LoRa
@grafica
def chirp():
    fig, (a, b) = panel(2)
    Mm = 128
    for s, col, ls in ((0, "k", "-"), (40, G1, "--")):
        _, k = M.fases([s])
        a.step(np.arange(Mm), k - Mm // 2, where="post", color=col, ls=ls, label=f"s = {s}")
    a.set_xlabel("n (chip)")
    a.set_ylabel("k[n] − M/2  (×BW/M)")
    a.legend(loc="lower right", fontsize=7)
    re, im = M.chirp([0])
    b.plot(np.arange(Mm), re / 32767, color="k", lw=0.6)
    b.set_xlabel("n (chip)")
    b.set_ylabel("Re $x_0[n]$")
    guardar(fig, "chirp")


@grafica
def dechirp():
    fig, (a, b) = panel(2)
    re, im = M.chirp([40, 40])
    dr, di = M.dechirp(re, im)
    d = (dr + 1j * di)[128:]
    a.plot(np.arange(128), np.unwrap(np.angle(d)) / (2 * np.pi), color="k")
    a.set_xlabel("n (chip)")
    a.set_ylabel("fase / 2π (vueltas)")
    a.text(10, 25, "pendiente s/M = 40/128", fontsize=7)
    X = np.abs(np.fft.fft(d)) / 128
    b.plot(np.arange(128), X / X.max(), color="k", lw=0.7)
    b.plot(40, 1, "o", ms=3, color="k")
    b.set_xlabel("bin de la FFT")
    b.set_ylabel("|X| relativo")
    guardar(fig, "dechirp")


@grafica
def lora_tasa():
    fig, (a, b) = panel(2)
    sf = np.arange(6, 13)
    for bw, ls in ((125e3, "-"), (250e3, "--"), (500e3, ":")):
        a.semilogy(sf, 2.0 ** sf / bw * 1e3, "o", ls=ls, ms=2.5, color="k", label=f"{int(bw / 1e3)} kHz")
        b.semilogy(sf, sf * bw / 2.0 ** sf * 4 / 5, "o", ls=ls, ms=2.5, color="k")
    a.set_xlabel("SF")
    a.set_ylabel("$T_s$ (ms)")
    a.legend(loc="upper left", fontsize=7)
    b.set_xlabel("SF")
    b.set_ylabel("$R_b$ con CR = 4/5 (b/s)")
    guardar(fig, "lora-tasa")


@grafica
def ser():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    s = C.sim()["lora"]
    for sf in range(7, 13):
        x = np.arange(-27, -4, 0.5)
        a.semilogy(x, [max(C.ser_lora(v, sf), 1e-9) for v in x], color="k", lw=0.6)
        d = s[str(sf)]
        e = np.array(d["ser"])
        ok = e > 0
        a.semilogy(np.array(d["snr"])[ok], e[ok], "o", ms=2, mfc="white", color="k")
        a.text(C.SEMTECH_SNR[sf] - 6.5, 2e-1, f"SF{sf}", fontsize=7)
    a.set_ylim(1e-3, 1.2)
    a.set_xlim(-27, -5)
    a.set_xlabel("SNR por muestra (dB)")
    a.set_ylabel("SER")
    guardar(fig, "ser")


@grafica
def sensibilidad():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    sf = np.arange(6, 13)
    a.plot(sf, [C.sensibilidad(v) for v in sf], color="k", label="ecuación, NF = 7 dB, BW = 125 kHz")
    a.plot(sf, [C.SEMTECH_S125[v] for v in sf], "s", ms=3, mfc="white", color="k", label="hoja SX1276, tabla 10")
    a.set_xlabel("SF")
    a.set_ylabel("sensibilidad (dBm)")
    a.legend(loc="upper right", fontsize=7)
    guardar(fig, "sensibilidad")


# ---------------------------------------------------------------- red
@grafica
def cumulantes():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    rng = np.random.default_rng(431)
    marcas = ["o", "s", "^", "v", "D", "x", "+"]
    for c, m in zip(S.CLASES, marcas):
        pts = []
        for _ in range(40):
            x = S.senal(c, rng)
            x = x + np.sqrt(1 / (2 * 10)) * (rng.standard_normal(S.NS) + 1j * rng.standard_normal(S.NS))
            f = S.rasgos(x)
            pts.append((f[2], f[1]))
        pts = np.array(pts)
        a.plot(pts[:, 0], pts[:, 1], m, ms=2.5, mfc="none", color="k", mew=0.5, label=c)
    a.set_xlabel("$C_{42}/C_{21}^2$")
    a.set_ylabel("$|C_{40}|/C_{21}^2$")
    a.legend(loc="center left", bbox_to_anchor=(1.0, 0.5), fontsize=7, handletextpad=0.2)
    guardar(fig, "cumulantes")


@grafica
def entropia():
    fig, (a, b) = panel(2)
    z = np.linspace(0.001, 1, 200)
    a.plot(z, -np.log(z), color="k")
    a.set_xlabel("probabilidad de la clase correcta $p_y$")
    a.set_ylabel("pérdida $-\\ln p_y$")
    h = C.sim()["red"]["perdida"]
    b.plot(np.arange(1, len(h) + 1), h, color="k")
    b.set_xlabel("época")
    b.set_ylabel("pérdida media")
    guardar(fig, "entropia")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
