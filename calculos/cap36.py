"""Cifras del capítulo 36 (Enlaces rápidos): {=cap36.clave}.

Salen de los modelos de hdl/36a-8b10b, hdl/36b-alineador y hdl/36c-prbs, de la evidencia del banco
(evidencia/31*.json) o de NumPy y SciPy. Las funciones las usan también figuras/36_graficas.py y 36_figuras.py.

Uso: python calculos/cap36.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np
from scipy.special import erfc, erfcinv

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]
EVID = REPO / "evidencia"


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


M8 = _modelo("36a-8b10b")
MA = _modelo("36b-alineador")
MP = _modelo("36c-prbs")


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def pct(v, dec=1):
    return coma(100 * v, dec) + " %"


SUP = str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹")


def sci(v, dec=1):
    """1,0·10⁻¹² (texto, no fórmula)."""
    if v == 0:
        return "0"
    e = math.floor(math.log10(abs(v)))
    m = v / 10 ** e
    if round(m, dec) >= 10:
        m, e = m / 10, e + 1
    return f"{coma(m, dec)}·10{str(e).translate(SUP)}"


# ---------------------------------------------------------------- 8b/10b
K_VALIDOS = [28 | y << 5 for y in range(8)] + [x | 7 << 5 for x in M8.K_X7]


def caracteres(n, semilla=31, p_k=0.0):
    rng = np.random.default_rng(semilla)
    datos = rng.integers(0, 256, n)
    es_k = rng.random(n) < p_k
    ks = rng.choice(K_VALIDOS, n)
    return [(int(ks[i]), 1) if es_k[i] else (int(datos[i]), 0) for i in range(n)]


def bits_8b10b(n, semilla=31, p_k=0.0):
    """Bits (0/1) del flujo codificado de n caracteres al azar, en orden de línea."""
    sim = [s for s, _ in M8.codifica_flujo(caracteres(n, semilla, p_k))]
    return np.array([(s >> (9 - i)) & 1 for s in sim for i in range(10)], dtype=np.int8)


def bits_azar(n_bits, semilla=31):
    return np.random.default_rng(semilla).integers(0, 2, n_bits).astype(np.int8)


def rds(bits, inicio=-1):
    """Suma digital acumulada: +1 por cada uno, −1 por cada cero. RD− equivale a RDS = −1."""
    return inicio + np.cumsum(2 * bits.astype(np.int64) - 1)


def rachas(bits):
    cambios = np.flatnonzero(np.diff(bits)) + 1
    bordes = np.concatenate(([0], cambios, [len(bits)]))
    return np.diff(bordes)


def transiciones_minimas():
    """Mínimo de transiciones dentro de un símbolo válido (9 fronteras internas)."""
    return min(bin((s ^ (s >> 1)) & 0x1FF).count("1") for s in M8.TABLA)


def comas_desalineadas():
    """Recorre todos los pares de caracteres válidos (con su RD) y cuenta los que contienen la coma de
    7 bits fuera de su sitio. Devuelve (pares probados, lista de primeros caracteres que la producen)."""
    cars = [(b, 0) for b in range(256)] + [(b, 1) for b in K_VALIDOS]
    malos, n = set(), 0
    for rd in (0, 1):
        for c1 in cars:
            s1, rd1 = M8.codifica(c1[0], c1[1], rd)
            for c2 in cars:
                s2, _ = M8.codifica(c2[0], c2[1], rd1)
                w = (s1 << 10) | s2
                n += 1
                for o in range(1, 10):
                    if ((w >> (13 - o)) & 0x7F) in MA.COMAS:
                        malos.add(M8.nombre(*c1))
    return n, sorted(malos)


def eficiencia(m, n):
    return m / n


# ---------------------------------------------------------------- espectro
def psd(bits, nfft=1024):
    """Densidad espectral de la señal NRZ ±1 por bit (periodograma promediado); f en unidades de f_b.
    Normalizada para que la NRZ al azar dé sinc²(f)."""
    x = 2.0 * bits - 1
    m = len(x) // nfft
    X = np.fft.rfft(x[:m * nfft].reshape(m, nfft), axis=1)
    p = (np.abs(X) ** 2).mean(axis=0) / nfft
    f = np.arange(len(p)) / nfft
    return f, p * np.sinc(f) ** 2


def potencia_baja(bits, fmax=0.01, nfft=4096):
    f, p = psd(bits, nfft)
    sel = (f > 0) & (f <= fmax)
    return p[sel].sum() / p[1:].sum()


def deriva(bits, tau):
    """Error de línea base tras un acoplo en alterna de constante tau (en bits): v[n] sigue a la media."""
    from scipy.signal import lfilter
    return lfilter([1 / tau], [1, -(1 - 1 / tau)], 2.0 * bits - 1)


# ---------------------------------------------------------------- canal y ojo
def ojo_teorico(t_tau):
    return 1 - 2 * np.exp(-np.asarray(t_tau, dtype=float))


def muestras_canal(bits, t_tau):
    """Valor de la salida de un canal RC de primer orden al final de cada bit (entrada ±1)."""
    from scipy.signal import lfilter
    a = math.exp(-t_tau)
    return lfilter([1 - a], [1, -a], 2.0 * bits - 1)


def ojo_medido(bits, t_tau, salto=200):
    y = muestras_canal(bits, t_tau)[salto:]
    b = bits[salto:]
    return min(y[b == 1].min(), -y[b == 0].max())


def forma_onda(bits, t_tau, sobre=32):
    """Salida continua del canal RC muestreada sobre veces por bit."""
    from scipy.signal import lfilter
    x = np.repeat(2.0 * bits - 1, sobre)
    a = math.exp(-t_tau / sobre)
    return lfilter([1 - a], [1, -a], x)


# ---------------------------------------------------------------- BER y Q
def Q(x):
    return 0.5 * erfc(np.asarray(x, dtype=float) / math.sqrt(2))


def Qinv(p):
    return math.sqrt(2) * erfcinv(2 * p)


def Q_aprox(x):
    x = np.asarray(x, dtype=float)
    return np.exp(-x * x / 2) / (x * math.sqrt(2 * math.pi))


def ber_montecarlo(q, n=4_000_000, semilla=31):
    """Niveles ±1 con ruido gaussiano de sigma 1/q y umbral en cero: fracción de errores."""
    rng = np.random.default_rng(semilla)
    b = rng.integers(0, 2, n)
    y = 2.0 * b - 1 + rng.normal(0, 1 / q, n)
    return np.mean((y > 0) != (b == 1))


# ---------------------------------------------------------------- jitter
def banera(x, ui, dj, sigma, rho=0.5):
    """BER frente al instante de muestreo x (desde el flanco izquierdo), modelo dual-Dirac completo."""
    def lado(d):
        return 0.5 * (Q((d - dj / 2) / sigma) + Q((d + dj / 2) / sigma))
    return rho * (lado(x) + lado(ui - x))


def tj(ber, dj, sigma, rho=1.0):
    return dj + 2 * sigma * Qinv(ber / rho)


def pdf_sinusoidal(t, a):
    with np.errstate(divide="ignore", invalid="ignore"):
        p = np.where(np.abs(t) < a, 1 / (np.pi * np.sqrt(np.maximum(a * a - t * t, 1e-30))), 0.0)
    return p


def cola_convolucion(dj, sigma, n=40001, ancho=None):
    """CDF complementaria (cola derecha) del jitter sinusoidal de pico a pico dj más RJ gaussiano."""
    ancho = ancho or (dj / 2 + 9 * sigma)
    t = np.linspace(-ancho, ancho, n)
    dt = t[1] - t[0]
    # sinusoidal muestreado en fase uniforme: histograma exacto en lugar de la pdf con singularidades
    fases = np.linspace(0, 2 * np.pi, 200_000, endpoint=False)
    h, _ = np.histogram(dj / 2 * np.sin(fases), bins=n, range=(t[0] - dt / 2, t[-1] + dt / 2))
    g = np.exp(-0.5 * (t / sigma) ** 2)
    g /= g.sum()
    from scipy.signal import fftconvolve
    pdf = np.clip(fftconvolve(h / h.sum(), g, mode="same"), 0, None)
    cola = np.cumsum(pdf[::-1])[::-1]
    return t, pdf / dt, cola


# ---------------------------------------------------------------- PRBS
def prbs_bits(N=7, T=6):
    return np.array(MP.secuencia_bits(N, T), dtype=np.int8)


def autocorrelacion(bits):
    x = 2.0 * bits - 1
    n = len(x)
    return np.array([np.dot(x, np.roll(x, -k)) / n for k in range(n)])


def bits_confianza(ber, cl, errores=0):
    """Bits que hay que transmitir con a lo sumo «errores» errores para afirmar BER < ber con confianza cl
    (Poisson)."""
    from scipy.stats import chi2
    return chi2.ppf(cl, 2 * (errores + 1)) / 2 / ber


# ---------------------------------------------------------------- evidencia
def ev(d):
    return json.loads((EVID / f"{d}.json").read_text())


def cifras():
    r = {}
    # eficiencia y velocidades
    for (m, n), cl in (((8, 10), "8b10b"), ((64, 66), "64b66b"), ((128, 130), "128b130b")):
        r[f"ef_{cl}"] = pct(eficiencia(m, n), 2 if n > 10 else 0)
    r["pcie1_util"] = coma(2.5 * 0.8, 1) + " Gb/s"
    r["pcie2_util"] = coma(5 * 0.8, 1) + " Gb/s"
    r["pcie3_util"] = coma(8 * 128 / 130, 2) + " Gb/s"
    r["gbe_baud"] = coma(1e9 * 10 / 8 / 1e9, 2) + " Gbaudios"
    # propiedades medidas en el modelo
    b = bits_8b10b(100_000, p_k=0.02)
    s = rds(b)
    r["rds_min"], r["rds_max"] = coma(int(s.min())), coma(int(s.max()))
    fronteras = s[9::10]
    r["rds_frontera"] = ", ".join(coma(int(v)) for v in sorted(set(fronteras.tolist())))
    r["racha_max"] = coma(int(rachas(b).max()))
    r["n_simbolos"] = coma(len(M8.TABLA))
    r["trans_min"] = coma(transiciones_minimas())
    r["trans_media"] = coma(float(np.mean(np.diff(b) != 0)), 3)
    ba = bits_azar(1_000_000)
    sa = rds(ba, 0)
    r["rds_azar"] = coma(int(np.abs(sa).max()))
    r["rds_azar_teo"] = coma(math.sqrt(1_000_000), 0)
    r["racha_azar"] = coma(int(rachas(ba).max()))
    r["n_bits_azar"] = coma(1_000_000)
    r["n_bits_cod"] = coma(len(b))
    pares, malos = comas_desalineadas()
    r["pares_coma"] = coma(pares)
    r["comas_malas"] = ", ".join(malos) if malos else "ninguno"
    # espectro y deriva
    b2 = bits_8b10b(200_000)
    ba2 = bits_azar(len(b2))
    r["baja_azar"] = pct(potencia_baja(ba2), 2)
    r["baja_8b10b"] = pct(potencia_baja(b2), 3)
    for tau in (100, 1000):
        r[f"der_azar_{tau}"] = coma(float(np.abs(deriva(ba2, tau)).max()), 2)
        r[f"der_8b10b_{tau}"] = coma(float(np.abs(deriva(b2, tau)).max()), 3)
    # ojo
    r["ln2"] = coma(math.log(2), 3)
    for tt in (1, 2, 3):
        r[f"ojo_teo_{tt}"] = coma(float(ojo_teorico(tt)), 3)
        r[f"ojo_azar_{tt}"] = coma(ojo_medido(bits_azar(200_000), tt), 3)
        r[f"ojo_cod_{tt}"] = coma(ojo_medido(bits_8b10b(20_000), tt), 3)
    # BER y Q
    r["q_12"] = coma(Qinv(1e-12), 3)
    r["q_9"] = coma(Qinv(1e-9), 3)
    r["q_15"] = coma(Qinv(1e-15), 3)
    r["ber_q6"] = sci(float(Q(6)))
    r["ber_q7"] = sci(float(Q(7)))
    r["aprox_q7"] = pct(float(Q_aprox(7) / Q(7) - 1), 1)
    r["aprox_q3"] = pct(float(Q_aprox(3) / Q(3) - 1), 1)
    for q in (3, 4):
        r[f"mc_q{q}"] = sci(ber_montecarlo(q, n=20_000_000 if q == 4 else 4_000_000))
        r[f"teo_q{q}"] = sci(float(Q(q)))
    r["mc_n"] = coma(20_000_000)
    # jitter
    r["dos_q_12"] = coma(2 * Qinv(1e-12), 2)
    r["q_12_rho05"] = coma(Qinv(1e-12 / 0.5), 3)
    r["q_12_dd"] = coma(Qinv(2e-12 / 0.5), 3)
    ui25 = 1e12 / 2.5e9
    ui10 = 1e12 / 10e9
    r["ui_25"] = coma(ui25, 0) + " ps"
    r["ui_10"] = coma(ui10, 0) + " ps"
    r["tj_ej"] = coma(tj(1e-12, 20, 2), 1) + " ps"
    r["tj_ej_ui10"] = pct(tj(1e-12, 20, 2) / ui10, 0)
    r["ab_ej_10"] = coma(ui10 - tj(1e-12, 20, 2), 1) + " ps"
    r["tj_ej_9"] = coma(tj(1e-9, 20, 2), 1) + " ps"
    # dual-Dirac frente a la convolución exacta con un jitter sinusoidal de 20 ps y RJ de 2 ps
    t, pdf, cola = cola_convolucion(20.0, 2.0)
    obj = 1e-12
    x_exacto = t[np.argmin(np.abs(cola - obj))] if cola.min() < obj else float("nan")
    r["sj_exacto"] = coma(2 * x_exacto, 1) + " ps"
    # PRBS
    for N in (7, 15, 23, 31):
        r[f"periodo_{N}"] = coma((1 << N) - 1)
    pb = prbs_bits()
    r["unos_7"] = coma(int(pb.sum()))
    ac = autocorrelacion(pb)
    r["ac_7"] = coma(float(ac[1:].max()), 5)
    r["ac_7_teo"] = coma(-1 / 127, 5)
    r["raya_125"] = coma(1.25e9 / 127 / 1e6, 2) + " MHz"
    r["periodo31_10g"] = coma(((1 << 31) - 1) / 10e9, 3) + " s"
    r["envolvente_7"] = coma(128 / 127 ** 2, 5)
    # confianza
    n95 = bits_confianza(1e-12, 0.95)
    r["n95"] = sci(n95, 2)
    r["n95_coef"] = coma(-math.log(0.05), 3)
    r["t95_25"] = coma(n95 / 2.5e9 / 60, 0) + " min"
    r["t95_10"] = coma(n95 / 10e9, 0) + " s"
    r["n95_3err"] = sci(bits_confianza(1e-12, 0.95, 3), 2)
    # placa barata: 100 Mb/s por una patilla
    r["t95_100m_9"] = coma(bits_confianza(1e-9, 0.95) / 100e6, 0) + " s"
    r["t95_100m_12"] = coma(bits_confianza(1e-12, 0.95) / 100e6 / 3600, 1) + " h"
    # ejercicios
    r["ej6_pcie2x4"] = coma(4 * 5 * 0.8, 0) + " Gb/s"
    r["ej6_pcie2x4_B"] = coma(4 * 5 * 0.8 / 8, 0) + " GB/s"
    r["ej6_pcie3x4"] = coma(4 * 8 * 128 / 130, 2) + " Gb/s"
    ui = 1e12 / 6.25e9
    r["ej7_ui"] = coma(ui, 0) + " ps"
    r["ej7_tj12"] = coma(tj(1e-12, 30, 1.5), 1) + " ps"
    r["ej7_ab12"] = coma(ui - tj(1e-12, 30, 1.5), 1) + " ps"
    r["ej7_ab12_pct"] = pct((ui - tj(1e-12, 30, 1.5)) / ui, 0)
    r["ej7_tj15"] = coma(tj(1e-15, 30, 1.5), 1) + " ps"
    r["ej7_sigma_max"] = coma((ui / 2 - 30) / (2 * Qinv(1e-12)), 2) + " ps"
    r["ej8_p31"] = coma(((1 << 31) - 1) / 12.5e9, 3) + " s"
    r["ej8_raya7"] = coma(2.5e9 / 127 / 1e6, 2) + " MHz"
    r["ej8_p23"] = coma(((1 << 23) - 1) / 12.5e9 * 1e3, 3) + " ms"
    n99 = bits_confianza(1e-12, 0.99)
    r["ej5_n99"] = sci(n99, 2)
    r["ej5_t99"] = coma(n99 / 10e9, 0) + " s"
    r["ej5_coef99"] = coma(-math.log(0.01), 3)
    seq = [(0xBC, 1), (2 << 5 | 10, 0), (7 << 5 | 11, 0), (3 << 5 | 3, 0)]
    for i, (sb, rdn) in enumerate(M8.codifica_flujo(seq)):
        r[f"ej11_s{i}"] = f"{sb >> 4:06b} {sb & 15:04b}"
        r[f"ej11_rd{i}"] = "RD+" if rdn else "RD−"
    a1 = math.exp(-1)
    r["ej2_h5"] = coma(1 - 2 * a1 + 2 * (1 - a1) * a1 ** 6 / (1 - a1 ** 6), 4)
    r["ej2_h"] = coma(1 - 2 * a1, 4)
    r["ej2_cod"] = coma(ojo_medido(bits_8b10b(20_000), 1), 4)
    for d, cl in (("36-e9-alineador-confirma", "e9"), ("36-e10-prbs31", "e10")):
        try:
            sx = ev(d)["sintesis"]["ecp5"]["recursos"]
            r[f"{cl}_lut_ecp5"], r[f"{cl}_ff_ecp5"] = coma(sx["lut"]), coma(sx["ff"])
        except (FileNotFoundError, KeyError):
            pass
    # síntesis
    for d, cl in (("36a-8b10b", "a"), ("36b-alineador", "b"), ("36c-prbs", "c")):
        try:
            sx = ev(d)["sintesis"]
        except (FileNotFoundError, KeyError):
            continue
        for f in ("ice40", "ecp5", "gowin", "xilinx", "intel", "efinix", "gatemate", "nexus"):
            if f in sx and "recursos" in sx[f]:
                for c in ("lut", "ff", "bram"):
                    r[f"{c}_{cl}_{f}"] = coma(sx[f]["recursos"][c])
                if sx[f].get("fmax_mhz") and f in ("ice40", "ecp5"):
                    r[f"fmax_{cl}_{f}"] = coma(sx[f]["fmax_mhz"], 0) + " MHz"
                    r[f"gbps_{cl}_{f}"] = coma(10 * sx[f]["fmax_mhz"] / 1000, 2) + " Gb/s"
        k = sx.get("kria")
        if k and "recursos" in k:
            r[f"kria_{cl}_lut"] = coma(k["recursos"]["lut"])
            r[f"kria_{cl}_ff"] = coma(k["recursos"]["ff"])
            r[f"kria_{cl}_bram"] = coma(k["recursos"]["bram"], 1)
            r[f"kria_{cl}_obj"] = f"{k['objetivo_mhz']} MHz"
            r[f"kria_{cl}_wns"] = coma(k["wns_ns"], 2) + " ns"
            r[f"kria_{cl}_gbps"] = coma(10 * k["objetivo_mhz"] / 1000, 1) + " Gb/s"
    return r


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=0))
