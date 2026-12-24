"""Figuras grandes del capítulo 42 (negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt).

Los números salen de calculos/cap42.py; el espectro del mezclador, del modelo de hdl/42a-mezclador-iq;
el diagrama de tiempos, de la traza del banco (evidencia/trazas/42a-mezclador-iq-arranque.json).
Salida: png/37-<nombre>.png.   Uso: python figuras/42_figuras.py [nombre ...]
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

from calculos import cap42 as C  # noqa: E402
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
    fig.savefig(PNG / f"42-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


@figura
def analitica():
    """Una señal de AM: la real, su analítica (Hilbert por FFT) y la de banda base, en tiempo y en frecuencia."""
    fs, n, fc = 1000.0, 1000, 120.0
    t = np.arange(n) / fs
    a_t = 1 + 0.5 * np.cos(2 * np.pi * 8 * t) + 0.3 * np.sin(2 * np.pi * 21 * t)
    fi_t = 0.9 * np.sin(2 * np.pi * 5 * t)
    x = a_t * np.cos(2 * np.pi * fc * t + fi_t)
    X = np.fft.fft(x)
    h = np.zeros(n)
    h[0] = 1
    h[1:n // 2] = 2
    h[n // 2] = 1
    xa = np.fft.ifft(X * h)                 # señal analítica: anula f < 0 y dobla f > 0
    s = xa * np.exp(-2j * np.pi * fc * t)   # envolvente compleja
    f = np.fft.fftshift(np.fft.fftfreq(n, 1 / fs))
    fig, ax = plt.subplots(2, 2, figsize=(5.4, 3.4), gridspec_kw={"width_ratios": [1, 1.3]})
    a = ax[0, 0]
    a.plot(t[:250] * 1e3, x[:250], color=G1, lw=0.5, label="x(t)")
    a.plot(t[:250] * 1e3, np.abs(xa[:250]), "k", label="|xₐ(t)| = a(t)")
    a.set_xlabel("t (ms)")
    a.legend(loc="lower left", fontsize=7, ncol=2)
    a.set_ylim(-2.2, 2.2)
    a = ax[1, 0]
    a.plot(s.real[:250], s.imag[:250], "k", lw=0.6)
    a.set_xlabel("I = Re s")
    a.set_ylabel("Q = Im s")
    a.set_aspect("equal")
    a.set_xlim(-2, 2)
    a.set_ylim(-1.6, 1.6)
    a = ax[0, 1]
    a.plot(f, np.fft.fftshift(np.abs(X)) / n, color=G1, label="x real")
    a.plot(f, np.fft.fftshift(np.abs(np.fft.fft(xa))) / n, "k", lw=0.6, label="xₐ analítica")
    a.set_xlabel("f (Hz)")
    a.legend(loc="upper left")
    a = ax[1, 1]
    a.plot(f, np.fft.fftshift(np.abs(np.fft.fft(s))) / n, "k", lw=0.6)
    a.set_xlabel("f (Hz)")
    a.text(-480, 0.8, r"$s = x_a\,e^{-j2\pi f_c t}$:" + "\nla analítica bajada a 0", fontsize=7)
    a.set_xlim(-500, 500)
    guardar(fig, "analitica")


@figura
def imagen_modelo():
    yi, yc = C.espectros_dos_tonos()
    n = len(yi)
    f = np.fft.fftshift(np.fft.fftfreq(n))
    fig, ax = plt.subplots(2, 1, figsize=(5.4, 3.2), sharex=True)
    for a, y, tx in ((ax[0], yi, "solo I (mezclador real)"), (ax[1], yc, "I + jQ (mezclador IQ)")):
        d = 20 * np.log10(np.maximum(np.fft.fftshift(y) / y.max(), 1e-9))
        a.plot(f, d, "k", lw=0.5)
        a.set_ylim(-130, 14)
        a.set_ylabel("dB")
        a.text(0.02, 0.88, tx, transform=a.transAxes, fontsize=7.5)
        for fm in (1 / 64, -1 / 64):
            a.axvline(fm, color=G2, lw=0.6, ls="--")
    for a, marcas in ((ax[0], ((1 / 64, "±Δ"), (-1 / 64, ""), (0.125, "2f₀ ± Δ"), (-0.125, "−2f₀ ± Δ"))),
                      (ax[1], ((1 / 64, "+Δ"), (-1 / 64, "−Δ"), (-0.125, "−2f₀ ± Δ")))):
        for fm, tx in marcas:
            a.text(fm + (0.012 if tx in ("+Δ", "±Δ") else -0.012 if tx == "−Δ" else 0), 4, tx, fontsize=7,
                   ha="left" if tx in ("+Δ", "±Δ") else "right" if tx == "−Δ" else "center")
    ax[1].set_xlabel("frecuencia / frecuencia de muestreo")
    guardar(fig, "imagen-modelo")


@figura
def irr():
    fi = np.linspace(0.02, 10, 500)
    fig, a = plt.subplots(figsize=(5.2, 2.5))
    for eps, ls in ((0.0, "-"), (0.01, "--"), (0.05, "-."), (0.10, ":")):
        a.plot(fi, [C.irr(eps, x) for x in fi], "k", ls=ls, label=f"ε = {coma(eps * 100)} %")
    a.axhline(C.rechazo_digital(), color=G1, lw=0.8)
    a.text(0.3, C.rechazo_digital() + 2, "mezclador digital de 42a (modelo)", fontsize=7)
    a.axhline(40, color=G2, lw=0.6)
    a.text(7.4, 41.5, "≈ 40 dB: analógico bueno", fontsize=7)
    a.set_xlabel("error de fase entre los osciladores I y Q, φ (grados)")
    a.set_ylabel("rechazo de imagen (dB)")
    a.set_ylim(15, 100)
    a.set_xlim(0, 10)
    a.legend(loc="upper right", bbox_to_anchor=(1, 0.8))
    guardar(fig, "irr")


@figura
def friis():
    g = np.linspace(0, 30, 300)
    pl = (C.AD9363["nf_800"], 0.0)
    cable = (C.CABLE_DB, -C.CABLE_DB)
    fig, a = plt.subplots(figsize=(5.2, 2.5))
    for nf, ls in ((0.5, "-"), (1.0, "--"), (2.0, ":")):
        a.plot(g, [C.friis_ruido([(nf, x), cable, pl]) for x in g], "k", ls=ls,
               label=f"LNA de {coma(nf)} dB en la antena")
    a.plot(g, [C.friis_ruido([cable, (1.0, x), pl]) for x in g], color=G1, ls="--",
           label="LNA de 1 dB tras el cable")
    a.axhline(C.friis_ruido([cable, pl]), color=G2, lw=0.8)
    a.text(0.5, C.friis_ruido([cable, pl]) + 0.1, "sin LNA: cable de 1 dB + Pluto", fontsize=7)
    a.set_xlabel("ganancia del LNA (dB)")
    a.set_ylabel("NF de la cadena (dB)")
    a.set_ylim(0, 6)
    a.legend(loc="upper right")
    guardar(fig, "friis")


@figura
def enlace():
    pt = C.AD9363["pmax_800"]
    s = C.sensibilidad(C.B_EJ, C.AD9363["nf_800"], C.SNR_EJ)
    pire = pt + C.DIPOLO_DBI
    perd = pire + C.DIPOLO_DBI - C.PERDIDAS_EJ - s - C.MARGEN_EJ
    dmax = C.d_max(perd, C.F_EJ)
    fig, a = plt.subplots(figsize=(5.4, 2.8))
    etapas = ["Pluto\n(salida)", "+ antena\n2,15 dBi", "− espacio\nlibre", "+ antena\n2,15 dBi",
              "− cables\ny conect.", "entrada\nreceptor"]
    for d, ls, tx in ((1e3, "--", "1 km"), (dmax, "-", "máxima")):
        niv = [pt, pire, pire - C.fspl(d, C.F_EJ), pire - C.fspl(d, C.F_EJ) + C.DIPOLO_DBI,
               pire - C.fspl(d, C.F_EJ) + C.DIPOLO_DBI - C.PERDIDAS_EJ]
        niv.append(niv[-1])
        a.step(range(6), niv, where="mid", color="k", ls=ls, label=f"d = {tx} ({coma(round(d / 1e3, 1))} km)")
        a.plot(range(6), niv, "o", ms=2.5, color="k")
    a.axhline(C.ruido_dbm(C.B_EJ), color=G2, lw=0.8)
    a.text(0.0, C.ruido_dbm(C.B_EJ) + 2, "kT₀B en 200 kHz", fontsize=7)
    a.axhline(s, color=G1, lw=0.8, ls=":")
    a.text(0.0, s + 2, "sensibilidad (NF 2,5 dB, SNR 10 dB)", fontsize=7)
    a.annotate("", (5.3, s), (5.3, s + C.MARGEN_EJ), arrowprops={"arrowstyle": "<->", "lw": 0.6})
    a.text(5.05, s + 3, "margen", fontsize=7, ha="right")
    a.set_xticks(range(6))
    a.set_xticklabels(etapas, fontsize=7)
    a.set_ylabel("nivel (dBm)")
    a.set_ylim(-130, 20)
    a.legend(loc="upper right")
    guardar(fig, "enlace", comas=False)


@figura
def bandas():
    """Límites de potencia de las bandas del capítulo (CNAF y Orden IET/1311/2013), en dBm de p.i.r.e."""
    fil = [("433,05–434,79 MHz (UN-30)", C.dbm(10e-3) + C.DIPOLO_DBI, "uso común: 10 mW p.r.a., ciclo ≤ 10 %"),
           ("868,0–868,6 MHz (UN-39)", C.dbm(25e-3) + C.DIPOLO_DBI, "uso común: 25 mW p.r.a., ciclo ≤ 1 %"),
           ("869,4–869,65 MHz (UN-39)", C.dbm(500e-3) + C.DIPOLO_DBI, "uso común: 500 mW p.r.a., ciclo ≤ 10 %"),
           ("2400–2483,5 MHz (UN-85)", C.dbm(100e-3), "uso común: 100 mW p.i.r.e. (datos)"),
           ("144–146 y 430–440 MHz", C.dbm(300), "radioaficionado con licencia: 300 W p.c.e.")]
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    for k, (nom, v, tx) in enumerate(fil):
        a.barh(k, v, color=G2 if k < 4 else "0.55", ec="k", lw=0.5)
        a.text(v + 1, k, tx, va="center", fontsize=7)
    pl = C.AD9363["pmax_800"] + C.DIPOLO_DBI
    a.axvline(pl, color="k", ls="--", lw=0.8)
    a.text(pl + 0.5, -0.62, "Pluto + dipolo", fontsize=7)
    a.set_yticks(range(len(fil)))
    a.set_yticklabels([f[0] for f in fil], fontsize=7)
    a.invert_yaxis()
    a.set_xlim(0, 110)
    a.set_xlabel("límite expresado como p.i.r.e. (dBm); p.r.a. = p.i.r.e. − 2,15 dB")
    guardar(fig, "bandas", comas=False)


@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.5))
    a.set_xlim(0, 12.4)
    a.set_ylim(0, 5)
    a.axis("off")
    a.text(0.0, 3.9, "FCW", va="center", fontsize=7.5)
    flecha(a, 0.6, 3.9, 0.9, 3.9)
    caja(a, 0.9, 3.4, 3.3, 1.0, "NCO de 43a: 4 etapas\nseno y coseno de 16 bits", gris="0.9", fs=7)
    a.text(0.0, 1.6, "x", va="center", fontsize=7.5)
    flecha(a, 0.3, 1.6, 0.9, 1.6)
    for k in range(4):
        registro(a, 1.0 + 0.8 * k, 1.2, 0.8)
    a.text(2.4, 0.75, "x espera 4 ciclos", ha="center", fontsize=7)
    flecha(a, 4.2, 3.9, 5.0, 3.9)
    caja(a, 5.0, 3.4, 1.6, 1.0, "× coseno\n(DSP)", fs=7)
    caja(a, 5.0, 1.1, 1.6, 1.0, "× seno\n(DSP)", fs=7)
    flecha(a, 4.2, 3.7, 4.6, 3.7)
    a.plot([4.6, 4.6], [3.7, 1.9], "k", lw=0.7)
    flecha(a, 4.6, 1.9, 5.0, 1.9)
    a.plot([4.4, 4.4], [1.6, 3.55], "k", lw=0.7)
    flecha(a, 4.4, 3.55, 5.0, 3.55)
    flecha(a, 4.4, 1.35, 5.0, 1.35)
    a.plot([3.58, 4.4], [1.6, 1.6], "k", lw=0.7)
    registro(a, 6.75, 3.4, 1.0)
    registro(a, 6.75, 1.1, 1.0)
    flecha(a, 6.6, 3.9, 6.75, 3.9)
    flecha(a, 6.6, 1.6, 6.75, 1.6)
    caja(a, 7.3, 3.4, 2.1, 1.0, "+ 2¹⁴, ≫ 15\nredondeo", fs=7)
    caja(a, 7.3, 1.1, 2.1, 1.0, r"2¹⁴ − p, ≫ 15" + "\n" + r"signo de $e^{-j\theta}$", fs=7)
    flecha(a, 6.93, 3.9, 7.3, 3.9)
    flecha(a, 6.93, 1.6, 7.3, 1.6)
    registro(a, 9.55, 3.4, 1.0)
    registro(a, 9.55, 1.1, 1.0)
    flecha(a, 9.4, 3.9, 9.55, 3.9)
    flecha(a, 9.4, 1.6, 9.55, 1.6)
    flecha(a, 9.73, 3.9, 10.3, 3.9)
    flecha(a, 9.73, 1.6, 10.3, 1.6)
    a.text(10.4, 3.9, "i (13 bits)", va="center", fontsize=7.5)
    a.text(10.4, 1.6, "q (13 bits)", va="center", fontsize=7.5)
    for x, tx in ((2.55, "ciclos 1–4"), (5.8, "ciclo 5"), (8.35, "ciclo 6")):
        a.text(x, 4.75, tx, ha="center", fontsize=7)
    a.text(6.2, 0.25, "rectángulo gris = registro; latencia de 6 ciclos de x[n] a (i[n], q[n])",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


@figura
def ondas_mezclador():
    ondas.dibujar("42a-mezclador-iq-arranque", PNG / "42-ondas.png",
                  [("clk", "reloj"), ("rst", "bit"), ("x", "bus"), ("coseno", "analogica"),
                   ("i", "analogica"), ("q", "analogica")], desde=0, hasta=20, ancho_in=5.3, formato="d")


if __name__ == "__main__":
    for n in sys.argv[1:] or FIG:
        FIG[n]()
