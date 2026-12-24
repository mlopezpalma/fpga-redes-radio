"""Cifras del capítulo 25 (Señales muestreadas en hardware): {=cap25.clave}.

Todo sale de aquí: de los modelos de hdl/25a-sigma-delta y hdl/25b-adc-paralelo, de la evidencia del banco
(evidencia/20*.json) o de NumPy. Las funciones las usan también figuras/25_graficas.py y figuras/25_figuras.py.
Datos de la hoja del AD9226 (rev. B, 2001): 12 bits, 65 MSPS, ENOB 11,1 con 10 MHz, SNR 69 dB con 31 MHz,
retardo de salida de 3,5 a 7 ns, latencia de 7 ciclos y ruido de entrada de 0,25 LSB eficaces (VREF = 2 V).

Uso: python calculos/cap25.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]


def _modelo(ruta):
    spec = importlib.util.spec_from_file_location("modelo_" + ruta.replace("-", "_").replace("/", "_"),
                                                  REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


SD = _modelo("hdl/25a-sigma-delta")
ADC = _modelo("hdl/25b-adc-paralelo")
PWM = _modelo("soluciones/25-e9-pwm")
DIT = _modelo("soluciones/25-e10-sd-dither")

# hoja de datos del AD9226, rev. B (Analog Devices, 2001)
AD9226 = {"bits": 12, "msps": 65, "enob_10mhz": 11.1, "snr_31mhz": 69.0, "tod_min": 3.5, "tod_max": 7.0,
          "latencia": 7, "ruido_lsb": 0.25}
F_TANG = 27e6        # reloj de la Tang Nano 20K (capítulo 43)
R_RC, C_RC = 1e3, 4.7e-9


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 and round(abs(v), dec) != 0 else "") + s


def db(v, dec=1):
    return coma(v, dec) + " dB"


def mhz(v, dec=1):
    return coma(v, dec) + " MHz"


# ---------------------------------------------------------------- muestreo
def alias(f, fs):
    """Frecuencia aparente en [0, fs/2] de un tono de frecuencia f muestreado a fs."""
    return abs(f - fs * round(f / fs))


def zonas_pasobanda(fl, fh):
    """Intervalos de fs válidos para la banda [fl, fh]: 2fh/k ≤ fs ≤ 2fl/(k−1), k = 1 … ⌊fh/(fh−fl)⌋."""
    z = []
    for k in range(1, int(fh // (fh - fl)) + 1):
        lo = 2 * fh / k
        hi = 2 * fl / (k - 1) if k > 1 else math.inf
        if lo <= hi:
            z.append((k, lo, hi))
    return z


def zoh_db(f_rel):
    """Respuesta del retenedor de orden cero, |sinc(f/fs)|, en dB."""
    return 20 * math.log10(abs(np.sinc(f_rel)))


def snr_jitter(f, sigma):
    return -20 * math.log10(2 * math.pi * f * sigma)


def sigma_para(snr_db, f):
    """Jitter máximo para que el ruido de apertura no baje de snr_db a la frecuencia f."""
    return 10 ** (-snr_db / 20) / (2 * math.pi * f)


def snr_ideal(n):
    return 6.0206 * n + 1.7609


def suma_db(*snrs):
    return -10 * math.log10(sum(10 ** (-s / 10) for s in snrs))


# ---------------------------------------------------------------- cuantificación medida con el modelo de 25b
def snr_cuantificador(n_bits, amp=1.0, n=1 << 16, ciclos=4093):
    """SNR del ADC ideal de modelo.cuantifica() con un seno de amplitud amp (fracción del fondo de escala)."""
    k = np.arange(n)
    v = amp * np.sin(2 * np.pi * ciclos * k / n) * (1 - 2.0 ** (-n_bits))
    c, _ = ADC.cuantifica(v, n_bits)
    rec = (c + 0.5) / (1 << (n_bits - 1)) - 1      # centro del escalón
    e = rec - v
    return 10 * math.log10(np.mean(v ** 2) / np.mean(e ** 2))


def ganancia_promedio(K, ruido_lsb, W=12, n=1 << 18, semilla=20):
    """SNR tras sumar bloques de 2^K muestras (modelo.adc de 25b) frente a K = 0, con un seno lento y ruido
    gaussiano de ruido_lsb LSB eficaces delante del ADC. Error = salida − seno ideal promediado."""
    rng = np.random.default_rng(semilla)
    k = np.arange(n)
    v = 0.9 * np.sin(2 * np.pi * 3 * k / n)
    ruido = rng.normal(0, ruido_lsb / (1 << (W - 1)), n) if ruido_lsb else 0
    c, otr = ADC.cuantifica(v + ruido, W)
    res = []
    for kk in (0, K):
        b = 1 << kk
        m, s, _ = ADC.adc(c[: n - n % b], otr, W, kk) if kk else (None, None, None)
        y = (np.array(s) if kk else ADC.a_c2(c, W) * 1.0) / b
        y = (y + 0.5) / (1 << (W - 1))
        ideal = v[: len(y) * b].reshape(-1, b).mean(axis=1)
        res.append(10 * math.log10(np.mean(ideal ** 2) / np.mean((y - ideal) ** 2)))
    return res[1] - res[0], res[0]


# ---------------------------------------------------------------- sigma-delta (modelo de 25a)
N_SD, K_SD = 1 << 16, 13       # muestras y bin del tono (FFT coherente, sin ventana)


def salida_sd(orden, amp=0.5):
    x = SD.seno(N_SD, amp, K_SD)
    return np.array(SD.sigma_delta(x, ORDEN=orden)) * 2 - 1.0, np.array(x) / (1 << 15)


def snr_sd_medida(orden, osr, amp=0.5):
    y, _ = salida_sd(orden, amp)
    Y = np.abs(np.fft.rfft(y)) ** 2
    nb = N_SD // (2 * osr)
    return 10 * math.log10(Y[K_SD] / (Y[1:nb + 1].sum() - Y[K_SD]))


def snr_sd_teoria(orden, osr, amp=0.5, sigma2=1 / 3):
    """Modelo lineal: σ_e² = Δ²/12 con Δ = 2 (salida ±1), NTF = (1 − z⁻¹)^L, aproximación sen x ≈ x."""
    ruido = sigma2 * math.pi ** (2 * orden) / ((2 * orden + 1) * osr ** (2 * orden + 1)) if orden else sigma2 / osr
    return 10 * math.log10(amp ** 2 / 2 / ruido)


def ruido_banda_exacto(orden, osr, sigma2=1 / 3, puntos=4001):
    """(2σ²/fs)∫₀^B |2 sen(πf/fs)|^(2L) df, con B = fs/(2·OSR), por integración numérica (fs = 1)."""
    f = np.linspace(0, 0.5 / osr, puntos)
    return 2 * sigma2 * np.trapezoid((2 * np.sin(np.pi * f)) ** (2 * orden), f)


def estados_continua(x_rel, orden=2):
    """Máximo de |w1| y |w2| (en fondos de escala) con una entrada continua x_rel·FS, con integradores anchos."""
    x = [int(round(x_rel * 32767))] * 30000
    _, e1, e2 = SD.sigma_delta(x, ORDEN=orden, G=14, estados=True)
    return max(map(abs, e1)) / 32768, max(map(abs, e2)) / 32768


def x_max(G=5, paso=0.005):
    """Mayor entrada continua (fracción de FS) cuyo segundo integrador cabe en W + G bits."""
    lim = (1 << (G - 1))      # ±2^(G−1) fondos de escala
    x = 0.0
    while estados_continua(x + paso)[1] < lim and x < 0.999:
        x += paso
    return x


def espectro_tonos(x_rel=0.25, n=8192, orden=1, dither=False):
    xin = [int(round(x_rel * 32768))] * n
    y = np.array(DIT.sd_dither(xin) if dither else SD.sigma_delta(xin, ORDEN=orden)) * 2 - 1.0
    s = np.abs(np.fft.rfft(y)) / n
    s[1:] *= 2                                   # amplitud de cada raya (una cara)
    return y, 20 * np.log10(s + 1e-12)


def rc_ruido(orden, fs=F_TANG, secciones=1, sigma2=1 / 3, B=20e3):
    """Potencia del ruido del sigma-delta tras secciones RC iguales (fc = 1/2πRC): toda la banda y solo B."""
    fc = 1 / (2 * math.pi * R_RC * C_RC)
    f = np.linspace(1, fs / 2, 400001)
    ntf = (2 * np.sin(np.pi * f / fs)) ** (2 * orden)
    h = (1 / (1 + (f / fc) ** 2)) ** secciones
    dens = 2 * sigma2 / fs * ntf * h
    total = np.trapezoid(dens, f)
    banda = np.trapezoid(dens[f <= B], f[f <= B])
    return total, banda


# ---------------------------------------------------------------- evidencia
def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def recursos(nombre, fam):
    s = evidencia(nombre)["sintesis"][fam]
    return s["recursos"], s.get("fmax_mhz")


def cifras():
    c = {}
    # aliasing con el AD9226 a 65 MS/s
    for f in (10, 40, 70, 120):
        c[f"alias_{f}"] = mhz(alias(f, 65), 0)
    c["alias_7_10"] = mhz(alias(7, 10), 0)
    # paso banda: FM comercial 88–108 MHz
    zonas = zonas_pasobanda(88, 108)
    c["fm_kmax"] = str(zonas[-1][0])
    for k, lo, hi in zonas:
        c[f"fm_k{k}"] = f"de {coma(lo, 1)} a {coma(hi, 1) if hi != math.inf else '∞'} MHz"
    utiles = [(k, lo, hi) for k, lo, hi in zonas if lo <= AD9226["msps"]]
    k, lo, hi = max(utiles, key=lambda z: z[2] if z[2] <= AD9226["msps"] else 0)
    c["fm_util"] = f"de {coma(lo, 1)} a {coma(min(hi, AD9226['msps']), 1)} MHz"
    c["fm_util_k"] = str(k)
    c["fm_centro"] = mhz((lo + min(hi, AD9226["msps"])) / 2, 1)
    fs_c = (lo + min(hi, AD9226["msps"])) / 2
    c["fm_88_en"] = mhz(alias(88, fs_c), 1)
    c["fm_108_en"] = mhz(alias(108, fs_c), 1)
    # retenedor de orden cero
    c["zoh_nyq"] = db(zoh_db(0.5), 2)
    c["zoh_04"] = db(zoh_db(0.4), 2)
    c["zoh_01"] = db(zoh_db(0.1), 2)
    c["zoh_img_09"] = db(zoh_db(0.9) - zoh_db(0.1), 1)
    # jitter
    c["snr12"] = db(snr_ideal(12), 2)
    c["snr8"] = db(snr_ideal(8), 2)
    c["snr16"] = db(snr_ideal(16), 2)
    c["snr24"] = db(snr_ideal(24), 2)
    c["sigma_12b_31"] = coma(sigma_para(snr_ideal(12), 31e6) * 1e12, 2) + " ps"
    c["sigma_12b_10"] = coma(sigma_para(snr_ideal(12), 10e6) * 1e12, 2) + " ps"
    c["snrj_50ps_10"] = db(snr_jitter(10e6, 50e-12))
    c["snrj_50ps_1"] = db(snr_jitter(1e6, 50e-12))
    c["enob_50ps_10"] = coma((suma_db(snr_ideal(12), snr_jitter(10e6, 50e-12)) - 1.7609) / 6.0206, 1)
    # AD9226
    c["ad_enob"] = coma(AD9226["enob_10mhz"], 1)
    c["ad_sinad"] = db(6.0206 * AD9226["enob_10mhz"] + 1.7609, 1)
    c["ad_snr31"] = db(AD9226["snr_31mhz"], 0)
    c["ad_perdida"] = db(snr_ideal(12) - (6.0206 * AD9226["enob_10mhz"] + 1.7609), 1)
    otros = -10 * math.log10(10 ** (-AD9226["snr_31mhz"] / 10) - 10 ** (-snr_ideal(12) / 10))
    c["ad_otros31"] = db(otros, 1)
    c["ad_sigma_max31"] = coma(sigma_para(otros, 31e6) * 1e12, 2) + " ps"
    c["ad_ruido_snr"] = db(20 * math.log10((1 << 11) / math.sqrt(2) / AD9226["ruido_lsb"]), 1)
    # SNR del cuantificador medida
    for nb in (4, 8, 12, 16):
        c[f"snr_med_{nb}"] = db(snr_cuantificador(nb), 2)
    c["snr_med_1"] = db(snr_cuantificador(1), 2)
    c["snr_med_12_m20"] = db(snr_cuantificador(12, amp=0.1), 2)
    c["snr_teo_12_m20"] = db(snr_ideal(12) - 20, 2)
    # sobremuestreo y promedio (modelo de 25b)
    g4_0, base0 = ganancia_promedio(4, 0.0)
    g4_1, base1 = ganancia_promedio(4, 1.0)
    g4_q, _ = ganancia_promedio(4, AD9226["ruido_lsb"])
    c["prom_k4_sin"] = db(g4_0, 1)
    c["prom_k4_1lsb"] = db(g4_1, 1)
    c["prom_k4_ad"] = db(g4_q, 1)
    c["prom_teo_k4"] = db(10 * math.log10(16), 2)
    c["prom_bits_k4"] = coma(10 * math.log10(16) / 6.0206, 1)
    c["osr_audio"] = coma(F_TANG / (2 * 20e3), 0)
    # sigma-delta
    for L in (1, 2):
        for osr in (16, 64, 256):
            c[f"sd{L}_osr{osr}"] = db(snr_sd_medida(L, osr), 1)
            c[f"sd{L}_osr{osr}_teo"] = db(snr_sd_teoria(L, osr), 1)
        c[f"sd{L}_dif"] = db(snr_sd_teoria(L, 256) - snr_sd_medida(L, 256), 1)
        c[f"sd{L}_pend"] = db(snr_sd_medida(L, 256) - snr_sd_medida(L, 64), 1)
        c[f"sd{L}_pend_teo"] = db((20 * L + 10) * math.log10(4), 1)
        c[f"sd{L}_audio_teo"] = db(snr_sd_teoria(L, F_TANG / 40e3, amp=0.5), 0)
    c["sd2_osr1024"] = db(snr_sd_medida(2, 1024), 1)
    c["suelo16_1024"] = db(snr_ideal(16) - 6.0206 + 10 * math.log10(1024), 0)
    c["sd_c1"] = db(-10 * math.log10(math.pi ** 2 / 3), 2)
    c["sd_c2"] = db(-10 * math.log10(math.pi ** 4 / 5), 2)
    y2, e1, e2 = SD.sigma_delta(SD.seno(N_SD, 0.5, K_SD), ORDEN=2, estados=True)
    q2 = np.mean((np.array(y2) * 2 - 1.0 - np.array(e2) / 32768) ** 2)
    c["sd2_sigma2"] = coma(float(q2), 2)
    c["exacta_aprox_osr4"] = db(10 * math.log10(ruido_banda_exacto(2, 4) / (1 / 3 * math.pi ** 4 / (5 * 4 ** 5))), 1)
    # estabilidad del segundo orden
    for xr in (0.5, 0.8, 0.9):
        c[f"w2_{int(xr * 100)}"] = coma(estados_continua(xr)[1], 1)
    c["w1_max_o1"] = coma(max(estados_continua(xr, 1)[0] for xr in (0.5, 0.9, 0.99)), 2)
    c["x_max_g5"] = coma(x_max(5), 2)
    # tonos de la entrada continua
    y, d = espectro_tonos(0.25)
    c["tono_patron"] = "".join(str(int(b > 0)) for b in y[16:24])
    c["tono_pico"] = db(float(np.max(d[1:])), 1)
    _, dd = espectro_tonos(0.25, dither=True)
    c["tono_pico_dither"] = db(float(np.max(dd[1:])), 1)
    # filtro RC
    fc = 1 / (2 * math.pi * R_RC * C_RC)
    c["rc_fc"] = coma(fc / 1e3, 1) + " kHz"
    c["rc_20k"] = db(-10 * math.log10(1 + (20e3 / fc) ** 2), 2)
    c["rc_1m"] = db(-10 * math.log10(1 + (1e6 / fc) ** 2), 1)
    for L in (1, 2):
        for sec in (1, 2):
            tot, ban = rc_ruido(L, secciones=sec)
            c[f"rc_snr_o{L}_s{sec}"] = db(10 * math.log10(0.125 / tot), 0)
            c[f"rc_fuera_o{L}_s{sec}"] = db(10 * math.log10(tot / ban), 0)
    # PWM frente a sigma-delta (ejercicio 9): periodo y primera raya con 27 MHz y 8 bits
    c["pwm_periodo"] = coma(F_TANG / 256 / 1e3, 1) + " kHz"
    # evidencia del banco
    try:
        for nombre, clave in (("25a-sigma-delta", "a"), ("25b-adc-paralelo", "b"), ("25-e9-pwm", "e9"),
                              ("25-e10-sd-dither", "e10")):
            ev = evidencia(nombre)
            for fam in ("ice40", "ecp5", "gowin", "xilinx", "kria"):
                if fam not in ev.get("sintesis", {}):
                    continue
                r, fmax = recursos(nombre, fam)
                c[f"{clave}_lut_{fam}"] = coma(int(r["lut"]))
                c[f"{clave}_ff_{fam}"] = coma(int(r["ff"]))
                if fmax:
                    c[f"{clave}_fmax_{fam}"] = mhz(fmax, 0)
            k = ev.get("sintesis", {}).get("kria", {})
            if k:
                c[f"{clave}_kria_obj"] = f"{k['objetivo_mhz']} MHz"
                c[f"{clave}_kria_wns"] = coma(k["wns_ns"], 3) + " ns"
            sims = ev["simulacion"]
            c[f"{clave}_pruebas"] = str(sum(v["pasan"] for v in sims.values()))
    except FileNotFoundError:
        pass
    # soluciones
    c["sol2_f"] = mhz(10 ** (-snr_ideal(12) / 20) / (2 * math.pi * 1e-12) / 1e6, 1)
    raices = np.roots([1, 1, -1])
    c["sol3_polo"] = coma(float(max(abs(raices))), 3)
    c["sol3_polo_int"] = coma(float(min(abs(raices))), 3)
    c["sd_c3"] = db(-10 * math.log10(math.pi ** 6 / 7), 2)
    c["sol5_rechazo"] = mhz(65 - 25, 0)
    c["sol11_bits"] = str(12 + 10)
    c["latencia_ad"] = str(AD9226["latencia"])
    c["margen_div2_100"] = coma(1e3 / 100 - AD9226["tod_max"], 1) + " ns"
    return c


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
