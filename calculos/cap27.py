"""Cifras del capítulo 27 (Filtros IIR): {=cap27.clave}.

Todo sale de aquí: del modelo bit a bit de hdl/27a-biquad, de SciPy (diseños de referencia en coma flotante)
y de la evidencia del banco (evidencia/27a-biquad.json y las de las soluciones).
Las funciones de este módulo las usan también figuras/27_graficas.py y figuras/27_figuras.py.

Uso: python calculos/cap27.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from scipy import signal

sys.dont_write_bytecode = True   # importar el modelo no debe dejar __pycache__ en hdl/

REPO = Path(__file__).resolve().parents[1]
FS = 48000.0                     # audio: 48 kHz
C = 18                           # bits de los coeficientes de 27a (Q2.16)
FC = C - 2
W = 16


def _modelo(ruta):
    spec = importlib.util.spec_from_file_location("modelo_" + ruta.replace("/", "_").replace("-", "_"),
                                                  REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


BQ = _modelo("hdl/27a-biquad")
SUAVE = _modelo("soluciones/27-e10-suavizado")


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 and s.strip("0,") else "") + s


def db(v, dec=1):
    return coma(v, dec) + " dB"


# ---------------------------------------------------------------- diseños
def pico(f0, g_db, Q, fs=FS):
    """Ecualizador de pico de la Audio EQ Cookbook (Bristow-Johnson), normalizado: (b, a) reales."""
    A = 10 ** (g_db / 40)
    w = 2 * math.pi * f0 / fs
    al = math.sin(w) / (2 * Q)
    a0 = 1 + al / A
    b = np.array([1 + al * A, -2 * math.cos(w), 1 - al * A]) / a0
    a = np.array([1.0, -2 * math.cos(w) / a0, (1 - al / A) / a0])
    return b, a


def entero(b, a, c=C):
    """(b0, b1, b2, a1, a2) enteros del modelo."""
    return tuple(BQ.cuantifica(v, c) for v in (b[0], b[1], b[2], a[1], a[2]))


def real(coef, c=C):
    s = 2.0 ** (c - 2)
    return np.array(coef[:3]) / s, np.array([1.0, coef[3] / s, coef[4] / s])


def resonador(r, th, c=C):
    g = 1 - r
    return (BQ.cuantifica(g, c), 0, BQ.cuantifica(-g, c), BQ.cuantifica(-2 * r * math.cos(th), c),
            BQ.cuantifica(r * r, c))


BANDAS = [(100, 6, 1.0), (1000, -6, 1.0), (4000, 4, 1.4), (10000, -8, 1.0)]   # ecualizador de 4 bandas


def eliptico(sos=False):
    """Paso bajo de audio: 1 kHz con 0,5 dB de rizado, 60 dB desde 1,5 kHz (fs = 48 kHz)."""
    n, wn = signal.ellipord(1000, 1500, 0.5, 60, fs=FS)
    return n, signal.ellip(n, 0.5, 60, wn, fs=FS, output="sos" if sos else "ba")


def cuantifica_directa(a, bits):
    """Coeficientes de la forma directa con «bits» bits y la parte entera que necesiten."""
    ent = int(np.ceil(np.log2(np.max(np.abs(a))))) + 1
    fr = bits - 1 - ent
    return np.round(a * 2 ** fr) / 2 ** fr, fr


def ganancia_ruido(a1, a2):
    """Σ h² de 1/(1 + a1 z⁻¹ + a2 z⁻²), forma cerrada."""
    return (1 + a2) / ((1 - a2) * ((1 + a2) ** 2 - a1 ** 2))


def ganancia_ruido_num(a, num=(1.0,), n=400000):
    """Σ h² de num(z)/A(z), numérica: num = (1, -2, 1) con realimentación del error."""
    imp = np.zeros(n)
    imp[0] = 1
    return float(np.sum(signal.lfilter(list(num), a, imp) ** 2))


def ruido_medido(coef, n=200000, amp=4000, semilla=22, re=0):
    """Varianza (LSB²) de la diferencia entre el modelo bit a bit y el mismo filtro en coma flotante."""
    rng = np.random.default_rng(semilla)
    xs = rng.integers(-amp, amp, n)
    y = np.array([v for v, _ in BQ.biquad([int(v) for v in xs], coef, re=re)], dtype=float)
    b, a = real(coef)
    yf = signal.lfilter(b, a, xs.astype(float))
    e = (y - yf)[2000:]
    return float(np.var(e))


def ciclo_limite(coef, modo, x0=20000, n=4000):
    """Amplitud del ciclo límite (LSB) tras un impulso y n ceros; 0 si se apaga."""
    y = BQ.biquad([x0] + [0] * n, coef, modo, 1)
    return max(abs(v) for v, _ in y[-300:])


RMAX_MAPA = 0.995


def cota_jackson(a1, a2):
    """Estimación de la amplitud de los ciclos límite por redondeo (LSB): el mayor de los dos tipos, el que
    oscila (polo efectivo con r = 1) y el de continua o Nyquist (polo efectivo en z = ±1)."""
    return max(0.5 / (1 - a2) if a2 > 0 else 0.5, 0.5 / (1 - abs(a1) + a2))


def mapa_ciclos(n=2000, semilla=22):
    """Puntos (a1, a2) al azar del triángulo de estabilidad con polos de radio ≤ RMAX_MAPA, sin ceros
    (b = 1, 0, 0). Tras un impulso de 20 000 y los ceros que necesita la respuesta lineal para bajar de
    medio LSB (más un margen), mide la amplitud que queda redondeando y truncando hacia cero.
    Devuelve una lista de (a1, a2, amp_red, amp_mag)."""
    rng = random.Random(semilla)
    u = 1 << FC
    sal = []
    while len(sal) < n:
        a1, a2 = rng.randrange(-2 * u, 2 * u), rng.randrange(-u, u)
        rmax = float(np.max(np.abs(np.roots([1, a1 / u, a2 / u]))))
        if not BQ.estable(a1, a2) or rmax > RMAX_MAPA:
            continue
        m = int(1.5 * math.log(40000) / -math.log(max(rmax, 1e-3))) + 300
        coef = (u, 0, 0, a1, a2)
        sal.append((a1 / u, a2 / u, ciclo_limite(coef, 0, n=m), ciclo_limite(coef, 1, n=m)))
    return sal


def oscilacion(sat, a1=-1.2, a2=0.9, n=300):
    coef = (0, 0, 0, BQ.cuantifica(a1), BQ.cuantifica(a2))
    return [v for v, _ in BQ.biquad([0] * n, coef, 0, sat, estado=(0, 0, 30000, -30000))]


def normas(b, a, n=200000):
    imp = np.zeros(n)
    imp[0] = 1
    h = signal.lfilter(b, a, imp)
    _, H = signal.freqz(b, a, worN=1 << 16)
    return float(np.sum(np.abs(h))), float(np.max(np.abs(H))), float(np.sqrt(np.sum(h ** 2)))


def re_banda(f0):
    """Regla del capítulo: realimentar el error en las bandas graves (polos cerca de z = 1)."""
    return 1 if f0 <= FS / 32 else 0


def respuesta_modelo(coefs, n=1 << 15, x0=1 << 13, res=None):
    """Respuesta en frecuencia (dB) de una cascada de biquads del modelo bit a bit, desde su respuesta
    al impulso; res: realimentación del error de cada sección. Devuelve (f, dB)."""
    x = [x0] + [0] * (n - 1)
    for k, c in enumerate(coefs):
        x = [v for v, _ in BQ.biquad(x, c, re=(res[k] if res else 0))]
    H = np.fft.rfft(np.array(x, dtype=float) / x0)
    f = np.fft.rfftfreq(n, 1 / FS)
    return f, 20 * np.log10(np.abs(H) + 1e-12)


def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    # IIR frente a FIR con la misma plantilla
    n_iir, _ = eliptico()
    taps, _ = signal.kaiserord(60, 500 / (FS / 2))
    r["iir_orden"] = str(n_iir)
    r["iir_secciones"] = str(n_iir // 2)
    r["iir_mult"] = str(5 * (n_iir // 2))
    r["fir_taps"] = coma(int(taps))
    r["fir_mult"] = coma(int((taps + 1) // 2))
    r["fir_ratio"] = coma(int(round(((taps + 1) // 2) / (5 * (n_iir // 2)))))
    # un polo
    k = 4
    a = 1 - 2.0 ** -k
    r["polo_k4"] = coma(a, 4)
    r["tau_k4"] = coma(-1 / math.log(a), 2)
    r["tau_aprox_k4"] = coma(1 / (1 - a), 0)
    ys = SUAVE.suavizado([10000] * 200, 16, k)
    r["suave_63"] = str(next(i for i, v in enumerate(ys) if v >= 10000 * (1 - math.exp(-1))) + 1)
    # resonancia
    rr = 0.99
    bw_aprox = (1 - rr) * FS / math.pi
    b, aa = [1 - rr, 0, -(1 - rr)], [1, -2 * rr * math.cos(math.pi / 4), rr * rr]
    w, H = signal.freqz(b, aa, worN=1 << 20, fs=FS)
    m = np.abs(H) / np.max(np.abs(H))
    banda = w[m >= 1 / math.sqrt(2)]
    r["bw_aprox"] = coma(bw_aprox, 0) + " Hz"
    r["bw_exacto"] = coma(banda[-1] - banda[0], 0) + " Hz"
    r["q_res"] = coma((math.pi / 4) / (2 * (1 - rr)), 0)
    # bilineal
    fd = 10000.0
    fa = FS / math.pi * math.tan(math.pi * fd / FS)
    r["bil_fa"] = coma(fa / 1000, 2) + " kHz"
    r["bil_err"] = coma((fa - fd) / fd * 100, 0) + " %"
    # ecualizador de pico
    for nom, (f0, g, q) in (("1k", (1000, 6, 1.0)), ("100", (100, -12, 2.0))):
        b, aa = pico(f0, g, q)
        c = entero(b, aa)
        for i, n in enumerate(("b0", "b1", "b2", "a1", "a2")):
            r[f"pico{nom}_{n}"] = coma(c[i])
        for i, n in enumerate(("b0", "b1", "b2")):
            r[f"pico{nom}_{n}_r"] = coma(b[i], 6)
        r[f"pico{nom}_a1_r"] = coma(aa[1], 6)
        r[f"pico{nom}_a2_r"] = coma(aa[2], 6)
        p = np.roots(aa)[0]
        r[f"pico{nom}_r"] = coma(abs(p), 6)
        r[f"pico{nom}_th"] = coma(abs(np.angle(p)), 5)
    # el pico de +6 dB en 100 Hz del ecualizador, sin y con realimentación del error
    c6 = entero(*pico(100, 6, 1.0))
    for re in (0, 1):
        f, d = respuesta_modelo([c6], n=1 << 16, res=[re])
        r[f"eq100_re{re}"] = db(float(d[np.argmin(np.abs(f - 100))]), 1)
        y = BQ.biquad([1 << 13] + [0] * (1 << 16), c6, re=re)
        r[f"eq100_cola_re{re}"] = coma(y[-1][0])
    _, a6 = pico(100, 6, 1.0)
    r["eq100_cota_dc"] = coma(cota_jackson(a6[1], a6[2]), 0)
    r["eq100_a"] = coma(1 + a6[1] + a6[2], 6)
    r["eq_corte_re"] = coma(FS / 32 / 1000, 1) + " kHz"
    # sensibilidad del polo del pico de 100 Hz
    b, aa = pico(100, -12, 2.0)
    p = np.roots(aa)
    p = p[np.argmax(p.imag)]
    th = np.angle(p)
    r["sens_factor"] = coma(1 / (2 * abs(p) * math.sin(th)), 0)
    lsb = 2.0 ** -FC
    r["sens_lsb"] = "2⁻¹⁶"
    r["sens_dp_est"] = coma(lsb / (2 * abs(p) * math.sin(th)), 6)    # δa2 = 1 LSB
    pq = np.roots([1, aa[1], aa[2] + lsb])
    pq = pq[np.argmax(pq.imag)]
    r["sens_dp_real"] = coma(abs(pq - p), 6)
    r["sens_df"] = coma(abs(np.angle(pq) - th) * FS / (2 * math.pi), 2) + " Hz"
    r["sens_dist"] = coma(abs(1 - p), 4)
    # rejilla de 6 bits: espacio entre polos junto a z = 1
    r["rej_bits"] = "6"
    # alto orden: forma directa frente a cascada
    _, (bd, ad) = eliptico()
    sos = eliptico(sos=True)[1]
    r["el_rmax"] = coma(float(np.max(np.abs(np.roots(ad)))), 4)
    for bits in (18, 24, 32):
        aq, fr = cuantifica_directa(ad, bits)
        r[f"df{bits}_rmax"] = coma(float(np.max(np.abs(np.roots(aq)))), 4)
    r["df_ent"] = str(int(np.ceil(np.log2(np.max(np.abs(ad))))) + 1)
    r["df_amax"] = coma(float(np.max(np.abs(ad))), 1)
    sq = np.round(sos * 2 ** FC) / 2 ** FC
    w, h = signal.sosfreqz(sos, worN=8192, fs=FS)
    _, hq = signal.sosfreqz(sq, worN=8192, fs=FS)
    pas = w < 1000
    r["sos_desv"] = db(float(np.max(np.abs(20 * np.log10(np.abs(hq[pas]) / np.abs(h[pas]))))), 2)
    r["sos_rmax"] = coma(max(float(np.max(np.abs(np.roots(s[3:])))) for s in sq), 4)
    # ruido de redondeo: forma cerrada, numérica y medida en el modelo
    for nom, (rad, th) in (("r90", (0.9, math.pi / 4)), ("r99", (0.99, math.pi / 4)), ("r999", (0.999, math.pi / 4))):
        a1, a2 = -2 * rad * math.cos(th), rad * rad
        g = ganancia_ruido(a1, a2)
        r[f"g_{nom}"] = coma(g, 1)
        r[f"g_{nom}_db"] = db(10 * math.log10(g))
        coef = resonador(rad, th)
        _, aq = real(coef)
        gq = ganancia_ruido(aq[1], aq[2])
        r[f"sig_teo_{nom}"] = coma(gq / 12, 2)
        r[f"sig_med_{nom}"] = coma(ruido_medido(coef, n=1000000), 2)
    b, aa = pico(100, -12, 2.0)
    g = ganancia_ruido(aa[1], aa[2])
    r["g_pico100"] = coma(g, 0)
    r["g_pico100_bits"] = coma(0.5 * math.log2(g), 1)
    c100 = entero(*pico(100, -12, 2.0))
    s0, s1 = ruido_medido(c100), ruido_medido(c100, re=1)
    r["sig_pico100_med"] = coma(s0, 0)
    r["sig_pico100_teo"] = coma(g / 12, 0)
    r["sd_pico100"] = coma(math.sqrt(s0), 0)
    r["snr_pico100"] = db(20 * math.log10(32767 / math.sqrt(2) / math.sqrt(s0)), 0)
    g2 = ganancia_ruido_num(aa, (1, -2, 1))
    r["gef_pico100"] = coma(g2, 2)
    r["sig_ef_pico100_med"] = coma(s1, 3)
    r["sig_ef_pico100_teo"] = coma(g2 / 12, 3)
    r["mejora_ef"] = db(10 * math.log10(s0 / s1), 0)
    b, aa = pico(10000, -8, 1.0)
    r["g_pico10k"] = coma(ganancia_ruido_num(aa), 2)
    r["gef_pico10k"] = coma(ganancia_ruido_num(aa, (1, -2, 1)), 2)
    b, aa = pico(1000, 6, 1.0)
    r["g_pico1k"] = coma(ganancia_ruido(aa[1], aa[2]), 1)
    # escalado de un resonador sin ceros (b0 = 1)
    for nom, rad in (("r90", 0.9), ("r99", 0.99)):
        aa = [1, -2 * rad * math.cos(math.pi / 4), rad * rad]
        l1, li, l2 = normas([1.0], aa)
        r[f"l1_{nom}"] = coma(l1, 1)
        r[f"linf_{nom}"] = coma(li, 1)
        r[f"l2_{nom}"] = coma(l2, 1)
        r[f"bits_{nom}"] = str(math.ceil(math.log2(l1)))
    # ciclos límite
    coef = resonador(0.995, 0.3)
    r["cl_red"] = str(ciclo_limite(coef, 0))
    r["cl_mag"] = str(ciclo_limite(coef, 1))
    _, aq = real(coef)
    r["cl_cota"] = coma(0.5 / (1 - aq[2]), 1)
    mapa = mapa_ciclos()
    r["mapa_n"] = coma(len(mapa))
    r["mapa_red"] = coma(100 * sum(m[2] > 0 for m in mapa) / len(mapa), 0) + " %"
    r["mapa_mag"] = coma(100 * sum(m[3] > 0 for m in mapa) / len(mapa), 1) + " %"
    r["mapa_red_max"] = str(max(m[2] for m in mapa))
    r["mapa_mag_max"] = str(max(m[3] for m in mapa))
    r["mapa_rmax"] = coma(RMAX_MAPA, 3)
    viol = [m for m in mapa if m[2] > cota_jackson(m[0], m[1])]
    r["mapa_viol"] = coma(len(viol))
    r["mapa_viol_pc"] = coma(100 * len(viol) / len(mapa), 1) + " %"
    r["mapa_viol_max"] = coma(max(m[2] - cota_jackson(m[0], m[1]) for m in viol), 1) if viol else "0"
    r["mapa_complejos"] = coma(sum(m[0] ** 2 < 4 * m[1] for m in mapa))
    # desbordamiento
    o0, o1 = oscilacion(0), oscilacion(1)
    r["osc_wrap"] = ", ".join(coma(v) for v in o0[-3:])
    r["osc_sat_max"] = str(max(abs(v) for v in o1[-20:]))
    r["osc_suma"] = coma(1.2 + 0.9, 1)
    # look-ahead y reparto del DSP
    ev = evidencia("27a-biquad")["sintesis"]
    for fam in ("ice40", "ecp5"):
        if ev.get(fam, {}).get("fmax_mhz"):
            r[f"fmax_{fam}"] = coma(ev[fam]["fmax_mhz"], 0) + " MHz"
    for fam, s in ev.items():
        if "recursos" in s:
            for rec, v in s["recursos"].items():
                r[f"{rec}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
    k26 = ev.get("kria", {})
    if "wns_ns" in k26:
        r["wns_kria"] = coma(k26["wns_ns"], 2) + " ns"
        r["objetivo_kria"] = coma(k26["objetivo_mhz"]) + " MHz"
        r["fmax_kria"] = coma(k26["fmax_mhz"], 0) + " MHz"
    fe = ev["ecp5"]["fmax_mhz"] * 1e6
    r["secciones_dsp"] = coma(int(fe / (5 * FS)))
    r["muestras_ecp5"] = coma(fe / 1e6, 0) + " millones"
    for d, nom in (("27-e9-biquad-df2t", "df2t"), ("27-e10-suavizado", "suave")):
        try:
            es = evidencia(d).get("sintesis", {})
        except FileNotFoundError:
            continue
        for fam in ("ice40", "ecp5", "kria"):
            s = es.get(fam, {})
            if "recursos" in s:
                for rec, v in s["recursos"].items():
                    r[f"{rec}_{nom}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
            if s.get("fmax_mhz") and fam != "kria":
                r[f"fmax_{nom}_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
            if "wns_ns" in s:
                r[f"wns_{nom}_{fam}"] = coma(s["wns_ns"], 2) + " ns"
                r[f"objetivo_{nom}_{fam}"] = coma(s["objetivo_mhz"]) + " MHz"
    # ejercicios
    r["ej_a1"] = coma(-2 * 0.95 * math.cos(math.pi / 3), 4)
    r["ej_a2"] = coma(0.95 ** 2, 4)
    r["ej_bw"] = coma(0.05 * FS / math.pi, 0) + " Hz"
    g = ganancia_ruido(-2 * 0.95 * math.cos(math.pi / 3), 0.95 ** 2)
    r["ej_g"] = coma(g, 2)
    r["ej_g_db"] = db(10 * math.log10(g))
    r["ej_cota"] = coma(0.5 / (1 - 0.95 ** 2), 1)
    r["ej_n"] = coma(int(0.05 * FS))
    r["ej_k"] = str(math.ceil(math.log2(0.05 * FS)))   # τ ≈ 2^K ≥ 50 ms a 48 kHz → K
    r["ej_tau"] = coma(2 ** math.ceil(math.log2(0.05 * FS)) / FS * 1000, 1) + " ms"
    r["ej_secciones_27"] = coma(int(27e6 / (5 * FS)))
    l1, li, l2 = normas([1.0], [1, -2 * 0.95 * math.cos(math.pi / 3), 0.95 ** 2])
    r["ej_l1"] = coma(l1, 2)
    r["ej_bits_l1"] = str(math.ceil(math.log2(l1)))
    r["ej_bits_linf"] = str(math.ceil(math.log2(li)))
    r["ej_suma"] = coma(0.95 + 0.95 ** 2, 4)
    r["ej_cota2"] = coma(0.5 / (1 - 0.95 + 0.95 ** 2), 2)
    _, a100 = pico(100, -12, 2.0)
    r["gef1_pico100"] = coma(ganancia_ruido_num(a100, (1, -1)), 0)
    # ejercicio 11: las tres primeras salidas, con la suma exacta antes de dar la vuelta o saturar
    a1q, a2q = BQ.cuantifica(-1.2), BQ.cuantifica(0.9)
    y1, y2 = 30000, -30000
    for k, (v0, v1) in enumerate(zip(oscilacion(0, n=3), oscilacion(1, n=3))):
        r[f"ej11_y{k}_vuelta"] = coma(v0)
        r[f"ej11_y{k}_sat"] = coma(v1)
    s = (-a1q * y1 - a2q * y2 + (1 << (FC - 1))) >> FC
    r["ej11_suma0"] = coma(s)
    r["ej11_a1q"] = coma(a1q)
    r["ej11_a2q"] = coma(a2q)
    r["ej_linf"] = coma(li, 2)
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
