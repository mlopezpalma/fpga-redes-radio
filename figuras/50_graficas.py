"""Gráficas pequeñas del capítulo 50: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen del modelo de
hdl/50a-adsb a través de calculos/cap50.py. Salida: png/50-g-<nombre>.png.
Uso: python figuras/50_graficas.py [nombre ...]
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap50 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
M = C.M


def grafica(f):
    GRAFICAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre):
    for a in fig.axes:
        a.spines[["top", "right"]].set_visible(False)
        if a.get_xscale() == "linear":
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"50-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def trama():
    """Chips del preámbulo y de los 6 primeros bits de 8D4840D6…, y las magnitudes de una trama con ruido."""
    h = "8D4840D6202CC371C32CE0576098"
    c = M.chips(h)[:28]
    i, q, ini = M.senal([h], amplitud=200, sigma=12, semilla=4, hueco=(10, 11))
    m = M.magnitudes(i, q)[ini[0]:ini[0] + 28]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    t = np.arange(28) * 0.5
    a.step(np.append(t, 14), np.append(c, c[-1]) * 200, "k", where="post", lw=0.8, label="chips × A")
    a.plot(t + 0.25, m, "o", ms=2.5, mfc="white", mec="k", label="muestras |z| (2 MS/s)")
    for k, b in enumerate(M.bits_de_hex(h)[:6]):
        a.text(8.5 + k, 252, str(b), ha="center")
    a.axvspan(0, 8, color="0.92", lw=0)
    a.text(4, 252, "preámbulo 8 µs", ha="center")
    a.set_ylim(-10, 345)
    a.set_xlabel("t (µs)")
    a.set_ylabel("magnitud")
    a.legend(loc="upper right", ncol=2, fontsize=7, borderaxespad=0.1)
    guardar(fig, "trama")


@grafica
def magnitud():
    th = np.linspace(0, 90, 901)
    e = 100 * C.error_magnitud(np.radians(th))
    fig, (a, b) = plt.subplots(1, 2, figsize=(4.6, 1.8))
    a.plot(th, e, "k")
    k = np.argmax(e)
    a.plot(th[k], e[k], "ko", ms=3)
    a.annotate(f"{coma(round(e[k], 1))} % en {coma(round(th[k], 1))}°", (th[k], e[k]), (34, 4), fontsize=7,
               arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.set_xlabel("ángulo de la muestra θ (°)")
    a.set_ylabel("error de max + min/2 (%)")
    a.set_ylim(-0.5, 13)
    z = np.exp(1j * np.radians(np.linspace(0, 360, 721)))
    r = np.maximum(abs(z.real), abs(z.imag)) + np.minimum(abs(z.real), abs(z.imag)) / 2
    b.plot(z.real, z.imag, color=G1, lw=0.7, label="|z| = 1")
    b.plot(r * z.real, r * z.imag, "k", lw=0.8, label="max + min/2 = 1")
    b.set_aspect("equal")
    b.set_xlim(-1.25, 1.25)
    b.set_ylim(-1.25, 1.25)
    b.set_xticks([-1, 0, 1])
    b.set_yticks([-1, 0, 1])
    b.legend(fontsize=7, loc="center", handlelength=1.2)
    guardar(fig, "magnitud")


@grafica
def forma():
    """Probabilidad de la condición de forma con ruido: medida con n ventanas, converge a (5/24)²."""
    rng = np.random.default_rng(8)
    n = 400_000
    m = rng.rayleigh(1.0, n + 15)
    v = [m[c:n + c] for c in range(10)]
    f = (v[0] > v[1]) & (v[2] > v[1]) & (v[2] > v[3]) & (v[7] > v[6]) & (v[7] > v[8]) & (v[9] > v[8])
    acum = np.cumsum(f) / np.arange(1, n + 1)
    fig, (a, b) = plt.subplots(1, 2, figsize=(4.6, 1.8), gridspec_kw={"width_ratios": [1, 1.6]})
    perms = ["1 0 3 2", "2 0 3 1", "2 1 3 0", "3 0 2 1", "3 1 2 0"]
    for k, p in enumerate(perms):
        y = [int(x) for x in p.split()]
        a.plot(np.arange(4) + 5 * (k % 3), np.array(y) - 5 * (k // 3), "k.-", ms=3, lw=0.6)
    a.set_title("las 5 de 24 ordenaciones\ncon v₀ > v₁ < v₂ > v₃", fontsize=7)
    a.axis("off")
    x = np.unique(np.logspace(1, np.log10(n), 300).astype(int))
    b.semilogx(x, 100 * acum[x - 1], "k", lw=0.7, label="medida")
    b.axhline(100 * (5 / 24) ** 2, color=G1, ls="--", label="(5/24)² = 4,34 %")
    b.set_ylim(0, 10)
    b.set_xlabel("ventanas de ruido")
    b.set_ylabel("P(forma) (%)")
    b.legend(fontsize=7)
    guardar(fig, "forma")


@grafica
def falsas():
    ks = [1, 2, 3, 4, 5, 6]
    f = [max(C.falsas(k), 0.3) for k in ks]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogy(ks, f, "ko-", ms=3, mfc="white", label="medidas en el modelo (1 s de ruido)")
    a.axhline(C.FS * (5 / 24) ** 2, color=G1, ls="--", label="cota $f_s\\,P_{forma}$")
    a.axvline(4, color=G2, lw=0.6)
    a.text(4.1, 2e3, "K = 4 en 50a", fontsize=7)
    a.set_xlabel("razón K entre pulsos y silencio")
    a.set_ylabel("falsas alarmas por segundo")
    a.set_ylim(0.2, 3e5)
    a.legend(fontsize=7, loc="lower left")
    guardar(fig, "falsas")


@grafica
def reinicio():
    r = C.razones_dentro()
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    vals, cuentas = np.unique(np.round(r, 3), return_counts=True)
    a.bar(vals, 100 * cuentas / len(r), width=0.06, color="k")
    for k, ls in ((3, "--"), (4, ":")):
        a.axvline(k, color=G1, ls=ls, lw=0.8)
        a.text(k + 0.05, 18, f"K = {k}", fontsize=7)
    a.set_xlabel("3p / 2s en ventanas dentro de datos limpios")
    a.set_ylabel("ventanas (%)")
    a.set_xlim(0, 4.6)
    guardar(fig, "reinicio")


@grafica
def desfase():
    taus = np.round(np.arange(0, 1.0001, 0.05), 2)
    fig, (a, b) = plt.subplots(1, 2, figsize=(4.6, 1.8), gridspec_kw={"width_ratios": [1, 1.5]})
    t = np.linspace(0, 1, 201)
    a.plot(t, np.abs(1 - 2 * t), "k")
    a.set_xlabel("retraso τ (muestras)")
    a.set_ylabel("margen / A")
    for rho, est in ((16, "ko-"), (20, "ks-"), (30, "k^-")):
        b.plot(taus, [100 * C.mensajes_desfase(float(x) % 1, rho_db=rho) for x in taus], est, ms=2.5,
               mfc="white", lw=0.6, label=f"ρ = {rho} dB")
    b.set_xlabel("retraso τ (muestras)")
    b.set_ylabel("mensajes buenos (%)")
    b.set_ylim(-5, 135)
    b.set_yticks([0, 20, 40, 60, 80, 100])
    b.legend(fontsize=7, loc="upper center", ncol=3, handlelength=1.5, columnspacing=0.8)
    guardar(fig, "desfase")


@grafica
def ber():
    r = np.arange(4, 14.01, 1.0)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    rr = np.linspace(4, 14, 200)
    a.semilogy(rr, C.pb_teoria(rr), "k", label="½ exp(−ρ/2)")
    a.semilogy(r, [C.pb_modelo(float(x), exacta=True) for x in r], "s", ms=3, mfc="white", mec=G1,
               label="|z| exacta")
    a.semilogy(r, [C.pb_modelo(float(x)) for x in r], "ko", ms=2.5, label="max + min/2 del modelo")
    a.set_xlabel("ρ = A²/2σ² (dB)")
    a.set_ylabel("P$_b$")
    a.set_ylim(1e-5, 0.3)
    a.legend(fontsize=7, loc="lower left")
    guardar(fig, "ber")


@grafica
def mensaje():
    r = np.arange(8, 16.01, 1.0)
    rr = np.linspace(6, 16, 200)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(rr, 100 * C.pmsg_teoria(rr), "k", label="(1 − P$_b$)¹¹²")
    a.plot(r, [100 * C.deteccion_modelo(float(x)) for x in r], "s--", color=G1, ms=3, mfc="white",
           label="P$_{det}$ medida (K = 4)")
    a.plot(r, [100 * C.mensajes_modelo(float(x)) for x in r], "ko-", ms=2.5, label="mensajes buenos (K = 4)")
    a.set_xlabel("ρ (dB)")
    a.set_ylabel("probabilidad (%)")
    a.legend(fontsize=7, loc="lower right")
    guardar(fig, "mensaje")


@grafica
def sindrome():
    s = C.sindromes_un_bit()
    fig, (a, b) = plt.subplots(1, 2, figsize=(4.6, 1.8), gridspec_kw={"width_ratios": [1.6, 1]})
    a.plot(range(112), np.array(s) / 2 ** 24, "k.", ms=2.5)
    a.set_xlabel("bit erróneo k (0 = el primero)")
    a.set_ylabel("síndrome / 2²⁴")
    pesos = [bin(x).count("1") for x in s]
    b.hist(pesos, bins=np.arange(0.5, 24.5, 1), color=G2, ec="k", lw=0.4)
    b.set_xlabel("unos del síndrome")
    b.set_ylabel("errores")
    guardar(fig, "sindrome")


@grafica
def cpr():
    """Zonas de latitud par (60) e impar (59) alrededor del ejemplo de Sun, y la latitud decodificada."""
    lat_e, lat_o, lat = 0.70953, 0.56578, 52.2572
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for i, (y, n) in enumerate(((1, 60), (0, 59))):
        d = 360 / n
        for j in range(6, 11):
            a.plot([j * d, j * d], [y - 0.3, y + 0.3], "k", lw=0.6)
            a.text((j + 0.5) * d, y + 0.38, f"j={j}", ha="center", fontsize=7)
        f = lat_e if n == 60 else lat_o
        a.plot((8 + f) * d, y, "ko" if n == 60 else "ks", ms=3.5, mfc="white")
        a.text(29.3, y, "par: dLat = 6°" if n == 60 else "impar: 6,1017°", va="center", fontsize=7)
    a.axvline(lat, color=G1, ls="--", lw=0.6)
    a.text(lat + 0.3, -0.75, f"{coma(lat)}°", fontsize=7)
    a.set_xlim(29, 67)
    a.set_ylim(-0.9, 1.6)
    a.set_yticks([])
    a.set_xlabel("latitud (°)")
    guardar(fig, "cpr")


@grafica
def nl():
    lat = np.linspace(0, 89.9, 4000)
    n = [C.D.nl(x) for x in lat]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.step(lat, n, "k", where="post", lw=0.7)
    for nom, la, dx, dy in (("Tenerife", 28.46, -24, -22), ("Madrid", 40.42, -22, -30),
                            ("A Coruña", 43.36, 4, 8)):
        a.plot(la, C.D.nl(la), "ko", ms=3, mfc="white")
        a.annotate(f"{nom}: {C.D.nl(la)}", (la, C.D.nl(la)), (la + dx, C.D.nl(la) + dy), fontsize=7,
                   arrowprops={"arrowstyle": "-", "lw": 0.4})
    a.set_xlabel("latitud (°)")
    a.set_ylabel("NL(lat)")
    a.set_ylim(0, 62)
    guardar(fig, "nl")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
