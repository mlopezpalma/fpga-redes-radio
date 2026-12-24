"""Cifras del capítulo 46 (Modulaciones digitales): {=cap46.clave}.

Salen de los modelos de hdl/46a-mod-qpsk y hdl/46b-demod-qpsk (y de las soluciones 46-e9 y 46-e10), de la
simulación de BER de calculos/cap46_ber.py (evidencia/46-ber.json), de la evidencia del banco o de NumPy y SciPy.
Las funciones de este módulo las usan también figuras/46_graficas.py y figuras/46_figuras.py.

Uso: python calculos/cap46.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np
from scipy.optimize import brentq
from scipy.special import erfc

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))


def _modelo(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MOD = _modelo("hdl/46a-mod-qpsk", "modelo_46a")
DEM = _modelo("hdl/46b-demod-qpsk", "modelo_46b")
QAM = _modelo("soluciones/46-e9-mod-qam16", "modelo_41e9")
DEC = _modelo("soluciones/46-e10-decisor-qam16", "modelo_41e10")


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def db(v, dec=2):
    return coma(v, dec) + " dB"


def cientifico(v, dec=1):
    """2,3·10⁻⁵ con superíndices Unicode."""
    if v == 0:
        return "0"
    e = math.floor(math.log10(abs(v)))
    m = v / 10 ** e
    if round(m, dec) >= 10:
        m, e = m / 10, e + 1
    sup = str(e).translate(str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹"))
    return f"{coma(m, dec)}·10{sup}"


# ---------------------------------------------------------------- teoría
def qfun(x):
    return 0.5 * erfc(np.asarray(x, dtype=float) / math.sqrt(2))


def lin(db_):
    return 10 ** (np.asarray(db_, dtype=float) / 10)


def ber_bpsk(eb):
    return qfun(np.sqrt(2 * lin(eb)))


def ser_qpsk(eb):
    x = qfun(np.sqrt(2 * lin(eb)))
    return 2 * x - x * x


def ber_qam(eb, m):
    """Aproximación con Gray: (4/log2 M)(1 − 1/√M)·Q(√(3·log2M·Eb/((M−1)N0)))."""
    k = math.log2(m)
    return 4 / k * (1 - 1 / math.sqrt(m)) * qfun(np.sqrt(3 * k * lin(eb) / (m - 1)))


def ber_fsk(eb, rho=0.0):
    return qfun(np.sqrt((1 - rho) * lin(eb)))


def ebn0_para(f, objetivo=1e-5):
    return brentq(lambda x: math.log10(float(f(x))) - math.log10(objetivo), -5, 25)


def rho_fsk(dft):
    """Correlación de dos tonos separados Δf durante T (ΔfT = dft), con fc·T entero grande."""
    x = 2 * np.pi * np.asarray(dft, dtype=float)
    return np.where(np.abs(x) < 1e-12, 1.0, np.sin(x) / np.where(x == 0, 1, x))


def rc_frec(f, beta, T=1.0):
    """Espectro del coseno alzado, P(f) con P(0) = T."""
    f = np.abs(np.asarray(f, dtype=float))
    f1, f2 = (1 - beta) / (2 * T), (1 + beta) / (2 * T)
    p = np.where(f <= f1, T, 0.0)
    if beta > 0:
        m = (f > f1) & (f <= f2)
        p = np.where(m, T / 2 * (1 + np.cos(np.pi * T / beta * (f - f1))), p)
    return p


def rc_tiempo(t, beta, T=1.0):
    t = np.asarray(t, dtype=float) / T
    s = np.sinc(t)
    if beta == 0:
        return s
    den = 1 - (2 * beta * t) ** 2
    lim = np.pi / 4 * np.sinc(1 / (2 * beta))
    with np.errstate(divide="ignore", invalid="ignore"):
        return np.where(np.abs(den) < 1e-10, lim, s * np.cos(np.pi * beta * t) / den)


def isi_truncado(n, l=MOD.L, beta=MOD.BETA):
    """Potencia de la ISI de la cascada RRC·RRC truncada a n tomas, relativa al pico (dB)."""
    h = MOD.rrc_tomas(n, l, beta)
    g = np.convolve(h, h)
    c = len(g) // 2
    s = g[c % l::l]
    pico = g[c]
    return 10 * math.log10((np.sum(s ** 2) - pico ** 2) / pico ** 2)


def evm_modelo(n_sim=20000, semilla=41):
    """EVM (dB y %) a la salida del filtro adaptado de 46b sin ruido, con los modelos bit a bit."""
    s = np.random.default_rng(semilla).integers(0, 4, n_sim)
    i, q = MOD.modula(s)
    zi, zq, _ = DEM.demod(i, q)
    r = DEM.RETARDO
    ai, aq = MOD.mapea(s[:-r])
    z = zi[r:] + 1j * zq[r:]
    a = (ai + 1j * aq) * DEM.Z1
    e = np.mean(np.abs(z - a) ** 2) / np.mean(np.abs(a) ** 2)
    return 10 * math.log10(e), 100 * math.sqrt(e)


def snr_adaptado(ebn0=6.0, n_sim=60000, semilla=7):
    """SNR de la muestra de decisión (por eje) medida en el modelo, frente a 2Eb/N0."""
    rng = np.random.default_rng(semilla)
    s = rng.integers(0, 4, n_sim)
    i, q = MOD.modula(s)
    ri, rq = DEM.canal(i, q, ebn0, rng)
    zi, _, _ = DEM.demod(ri, rq)
    zi0, _, _ = DEM.demod(i, q)
    r = DEM.RETARDO
    ruido = (zi - zi0)[r:]
    return 10 * math.log10(DEM.Z1 ** 2 / np.var(ruido))


def espectro_tx(n_sim=1 << 16, semilla=41, nfft=512):
    """Densidad espectral de i + jq del modelo de 46a (Welch, ventana de Hann), normalizada a 0 dB en f = 0.
    Devuelve (f en múltiplos de 1/T, dB)."""
    from scipy.signal import welch
    s = np.random.default_rng(semilla).integers(0, 4, n_sim)
    i, q = MOD.modula(s)
    f, p = welch(i + 1j * q, fs=MOD.L, nperseg=nfft, return_onesided=False, detrend=False)
    o = np.argsort(f)
    f, p = f[o], p[o]
    return f, 10 * np.log10(p / p[np.argmin(np.abs(f))])


def ber_sim():
    return json.loads((REPO / "evidencia" / "46-ber.json").read_text(encoding="utf-8"))


def evidencia(nombre):
    ruta = REPO / "evidencia" / f"{nombre}.json"
    return json.loads(ruta.read_text(encoding="utf-8")) if ruta.exists() else {}


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    # BER teórica: Eb/N0 para 10⁻⁵
    e_bpsk = ebn0_para(ber_bpsk)
    e_16 = ebn0_para(lambda x: ber_qam(x, 16))
    e_64 = ebn0_para(lambda x: ber_qam(x, 64))
    e_fsk = ebn0_para(ber_fsk)
    r["eb_bpsk_1e5"] = db(e_bpsk)
    r["eb_16_1e5"] = db(e_16)
    r["eb_64_1e5"] = db(e_64)
    r["eb_fsk_1e5"] = db(e_fsk)
    r["dif_16_qpsk"] = db(e_16 - e_bpsk, 1)
    r["dif_64_16"] = db(e_64 - e_16, 1)
    r["dif_fsk"] = db(e_fsk - e_bpsk, 2)
    for eb in (4, 6, 8, 10):
        r[f"ber_teo_{eb}"] = cientifico(float(ber_bpsk(eb)))
        r[f"ser_qpsk_{eb}"] = cientifico(float(ser_qpsk(eb)))
    r["ber16_teo_10"] = cientifico(float(ber_qam(10, 16)))
    r["ber16_teo_14"] = cientifico(float(ber_qam(14, 16)))
    # BER simulada en los modelos
    sim = ber_sim()
    for mod in ("qpsk", "qam16", "bpsk", "fsk"):
        for p in sim[mod]:
            r[f"sim_{mod}_{p['ebn0']}"] = cientifico(p["ber"])
            r[f"err_{mod}_{p['ebn0']}"] = coma(p["errores"])
            r[f"bits_{mod}_{p['ebn0']}"] = cientifico(p["bits"], 1)
    tot = sum(p["bits"] for p in sim["qpsk"])
    r["bits_qpsk_total"] = cientifico(tot, 1)
    peor = max(abs(math.log10(p["ber"] / float(ber_bpsk(p["ebn0"])))) for p in sim["qpsk"])
    r["qpsk_desvio_max"] = coma(100 * (10 ** peor - 1), 0) + " %"
    # energía media de la QAM y distancias
    for m in (4, 16, 64, 256):
        ma = int(math.isqrt(m))
        niv = np.arange(-(ma - 1), ma, 2)
        r[f"es_{m}"] = coma(float(2 * np.mean(niv ** 2)), 0)
        r[f"es_{m}_teo"] = coma((m - 1) * 4 / 6, 0)
        r[f"dmin_{m}"] = coma(math.sqrt(6 * math.log2(m) / (m - 1)), 3)
    # FSK
    r["rho_min"] = coma(float(np.min(rho_fsk(np.linspace(0.5, 1, 20001)))), 3)
    dft_min = 0.5 + np.linspace(0, 0.5, 20001)[np.argmin(rho_fsk(0.5 + np.linspace(0, 0.5, 20001)))]
    r["dft_min"] = coma(float(dft_min), 3)
    r["fsk_ganancia_rho"] = db(10 * math.log10(1 - float(np.min(rho_fsk(np.linspace(0.5, 1, 20001))))))
    r["umbral_16"] = coma(2 * DEM.Z1)
    # Nyquist y coseno alzado
    b = MOD.BETA
    r["beta"] = coma(b, 2)
    r["exceso"] = coma(100 * b, 0) + " %"
    r["rc_cola_10"] = cientifico(float(abs(rc_tiempo(10.5, b))))
    r["sinc_cola_10"] = cientifico(float(abs(rc_tiempo(10.5, 0))))
    h0 = 1 - b + 4 * b / math.pi
    r["rrc_h0"] = coma(h0, 4)
    hT = float(MOD.rrc(1.0)[0])
    r["rrc_h1"] = coma(hT, 4)
    r["rrc_h1_rel"] = coma(100 * abs(hT) / h0, 1) + " %"
    # el diseño: coeficientes y truncamiento
    r["L"] = str(MOD.L)
    r["N"] = str(MOD.N)
    r["span"] = str((MOD.N - 1) // MOD.L)
    r["c_tx_max"] = coma(max(MOD.COEF))
    r["c_rx_max"] = coma(max(DEM.COEF))
    r["wa_tx"] = str(MOD.wa_minimo(MOD.COEF))
    r["wa_rx"] = str(MOD.wa_minimo(DEM.COEF, DEM.WX))
    r["z1"] = coma(DEM.Z1)
    r["pico_tx"] = coma(MOD.PICO)
    r["snr_muestra_0"] = db(10 * math.log10(2 / MOD.L))
    for n in (17, 25, 33, 41, 65):
        r[f"isi_n{n}"] = db(isi_truncado(n), 1)
    evm_db, evm_pct = evm_modelo()
    r["evm_db"] = db(evm_db, 1)
    r["evm_pct"] = coma(evm_pct, 2) + " %"
    snr = snr_adaptado(6.0)
    r["snr_z_6"] = db(snr)
    r["snr_z_6_teo"] = db(10 * math.log10(2 * lin(6.0)))
    f, p = espectro_tx()
    fuera = np.abs(f) > (1 + b) / 2 + 0.1
    r["fuera_banda"] = db(float(np.max(p[fuera])), 1)
    medio = np.abs(np.abs(f) - 0.5)
    r["psd_nyq"] = db(float(p[np.argmin(medio)]), 1)
    # caudal y eficiencia espectral
    r["eta_qpsk"] = coma(2 / (1 + b), 2) + " bit/s/Hz"
    r["eta_16"] = coma(4 / (1 + b), 2) + " bit/s/Hz"
    r["eta_64"] = coma(6 / (1 + b), 2) + " bit/s/Hz"
    r["shannon_eta_qpsk"] = db(10 * math.log10((2 ** (2 / (1 + b)) - 1) / (2 / (1 + b))))
    r["shannon_eta_16"] = db(10 * math.log10((2 ** (4 / (1 + b)) - 1) / (4 / (1 + b))))
    r["snr_qpsk_1e5"] = db(e_bpsk + 10 * math.log10(2 / (1 + b)))
    fs = 100e6
    rs = fs / MOD.L
    r["rs_100"] = coma(rs / 1e6, 0) + " MBd"
    r["rb_100"] = coma(2 * rs / 1e6, 0) + " Mbit/s"
    r["b_100"] = coma((1 + b) * rs / 1e6, 2) + " MHz"
    # ejercicios
    r["pot_16_qpsk"] = coma(10 ** ((e_16 - e_bpsk) / 10), 2)
    r["fsk_msk_1200"] = coma(1200 // 2) + " Hz"
    r["fsk_dfmin_1200"] = coma(float(dft_min) * 1200, 0) + " Hz"
    r["wa_e9"] = str(MOD.wa_minimo(MOD.COEF, 3))
    r["pico_e9"] = coma(3 * MOD.PICO)
    for n in (17, 25, 33):
        r[f"prod_n{n}"] = str((n + 1) // 2)
    r["rs_bw_16"] = coma((1 + b) * rs / 2 / 1e6, 2) + " MHz"
    # productos de los FIR
    m_fir = (MOD.N + 1) // 2
    r["prod_por_fir"] = str(m_fir)
    r["prod_utiles"] = str(math.ceil(MOD.N / MOD.L))
    # síntesis
    for d, nom in (("46a-mod-qpsk", "a"), ("46b-demod-qpsk", "b"), ("46-e9-mod-qam16", "e9"),
                   ("46-e10-decisor-qam16", "e10")):
        ev = evidencia(d).get("sintesis", {})
        for fam, s in ev.items():
            if s.get("fmax_mhz"):
                r[f"fmax_{nom}_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
            for rec, v in s.get("recursos", {}).items():
                r[f"{rec}_{nom}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
            if fam == "kria" and s.get("wns_ns") is not None:
                r[f"wns_{nom}_kria"] = coma(s["wns_ns"], 2) + " ns"
                r[f"objetivo_{nom}_kria"] = coma(s["objetivo_mhz"]) + " MHz"
                r[f"msim_{nom}_kria"] = coma(s["objetivo_mhz"] / MOD.L, 0) + " MBd"
        if "ecp5" in ev and ev["ecp5"].get("fmax_mhz"):
            r[f"msim_{nom}_ecp5"] = coma(ev["ecp5"]["fmax_mhz"] / MOD.L, 1) + " MBd"
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
