"""Cifras del capítulo 30 (Audio digital en la FPGA): {=cap30.clave}.

Todo sale de aquí: de los modelos de hdl/30a-i2s, hdl/30b-pdm (que importa el CIC de hdl/29a-cic),
hdl/30c-sonometro y hdl/27a-biquad (cuantificación de coeficientes), de la evidencia del banco y de NumPy/SciPy.
Los datos de las hojas de datos (INMP441, PCM5102A, MP34DT05-A) están en HOJAS, con su documento.
Las funciones de este módulo las usan también figuras/30_graficas.py y figuras/30_figuras.py.

Uso: python calculos/cap30.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np
from scipy import signal

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


I2S = _modelo("30a-i2s")
PDM = _modelo("30b-pdm")
SON = _modelo("30c-sonometro")
BIQ = _modelo("27a-biquad")

# hojas de datos consultadas el 2026-12-19
HOJAS = {
    "inmp441_sck": (0.5e6, 3.2e6),          # DS-INMP441-00 rev. 1.1 (2014), tabla de tiempos: fSCK
    "inmp441_ws": (7.8e3, 50e3),            # fWS
    "inmp441_sens": -26.0,                  # dBFS a 94 dB SPL, 1 kHz
    "inmp441_snr": 61.0,                    # dBA
    "mp34_clk": (1.2e6, 3.25e6),            # DS12239 rev. 5 (2021), fCLK
    "mp34_snr": 64.0,
    "pcm5102_bck_fs": (32, 64),             # SLAS859C (2015), tabla 11: BCK por LRCK con el PLL interno
}
FS = 48000.0


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def db(v, dec=1):
    return coma(v, dec) + " dB"


def hz(v, dec=2):
    if v >= 1e6:
        return coma(v / 1e6, dec) + " MHz"
    if v >= 1e3:
        return coma(v / 1e3, dec) + " kHz"
    return coma(v, dec) + " Hz"


# ---------------------------------------------------------------- reloj de I2S
def bclk(fs, ranura=32):
    return 2 * ranura * fs


def divisor_entero(fclk, fs=FS, ranura=32):
    """DIV entero más cercano (clk por medio bclk), fs que sale y error relativo."""
    d = max(1, round(fclk / (2 * bclk(fs, ranura))))
    f = fclk / (2 * d * 2 * ranura)
    return d, f, f / fs - 1


def snr_jitter(f, sigma):
    return -20 * np.log10(2 * np.pi * np.asarray(f, dtype=float) * sigma)


def snr_jitter_medida(f, fclk, fs=FS, n=1 << 15, semilla=25):
    """Muestrea un seno de frecuencia f en los flancos de un divisor fraccionario (acumulador de fase sobre
    fclk): cada instante cae en el flanco de clk siguiente al ideal. Devuelve la SNR del error (dB)."""
    t = np.arange(n) / fs + np.random.default_rng(semilla).uniform(0, 1 / fclk)
    tq = np.ceil(t * fclk) / fclk
    x, xq = np.sin(2 * np.pi * f * (t + 0.5 / fclk)), np.sin(2 * np.pi * f * tq)
    e = xq - x
    e -= e.mean()
    return 10 * np.log10(np.mean(x ** 2) / np.mean(e ** 2))


# ---------------------------------------------------------------- sigma-delta y CIC
def sqnr_teorica(L, osr, bits=1):
    return 6.02 * bits + 1.76 - 10 * math.log10(math.pi ** (2 * L) / (2 * L + 1)) + (2 * L + 1) * 10 * math.log10(osr)


def sigma_delta(u, L):
    """Modulador de orden L en cascada de integradores con realimentación (CIFB), cuantificador de 1 bit."""
    s = np.zeros(L)
    out = np.empty(len(u))
    for k, v in enumerate(u):
        y = 1.0 if s[-1] >= 0 else -1.0
        out[k] = y
        prev = v
        for j in range(L):
            s[j] += prev - y
            prev = s[j]
    return out


def snr_banda(x, f0_bin, banda_bins):
    """SNR de un tono en el bin f0_bin dentro de [1, banda_bins] (ventana de Blackman-Harris)."""
    w = signal.windows.blackmanharris(len(x))
    X = np.abs(np.fft.rfft((x - np.mean(x)) * w)) ** 2
    sen = X[f0_bin - 4:f0_bin + 5].sum()
    ruido = X[1:banda_bins + 1].sum() - sen
    return 10 * np.log10(sen / ruido)


def sqnr_medida(L, osr, n=1 << 16, a=0.5):
    f0 = 37   # bins
    u = a * np.sin(2 * np.pi * f0 * np.arange(n) / n)
    y = sigma_delta(u, L)
    return snr_banda(y, f0, n // (2 * osr))


def cic_db(f, r=PDM.R, n=PDM.N):
    """Respuesta del CIC en dB respecto de la continua; f en ciclos por muestra de la entrada."""
    return 20 * np.log10(PDM.CIC.respuesta(f, r, n, 1) + 1e-30)


def pdm_tono(n_pcm=4096, f_pcm=None, a=0.5):
    """Tono de prueba por el modulador de 2.º orden del modelo y el CIC del hardware: (bits, pcm)."""
    f_pcm = f_pcm or 85 / 4096      # 996 Hz a 48 kHz, periodo entero en la ventana
    nb = n_pcm * PDM.R + 3 * PDM.R
    u = PDM.tono(nb, f_pcm / PDM.R, a)
    bits = PDM.sigma_delta2(u)
    y = np.array(PDM.pcm(bits), dtype=float)[3:3 + n_pcm]
    return bits, y


# ---------------------------------------------------------------- sonómetro
def error_tabla(t=SON.T, f=SON.F, puntos=1 << 14):
    """Error del log2 de la tabla (en unidades de log2) para u en [0, 1): (u, error)."""
    u = (np.arange(puntos) + 0.5) / puntos
    i = np.floor(u * 2 ** t).astype(int)
    tab = np.array(SON.tabla(t, f)) / 2 ** f
    return u, tab[i] - np.log2(1 + u)


def cota_tabla(t=SON.T, f=SON.F):
    return 2 ** -(t + 1) / math.log(2) + 2 ** -(f + 1)


def sigma_nivel(n):
    return 10 / math.log(10) * math.sqrt(2 / n)


def sigma_nivel_medida(n, ventanas=400, semilla=25):
    rng = np.random.default_rng(semilla)
    x = rng.standard_normal((ventanas, n))
    lv = 10 * np.log10(np.mean(x ** 2, axis=1))
    return float(np.std(lv))


# ---------------------------------------------------------------- ponderación A y ecualizador
F_A = (20.6, 107.7, 737.9, 12194.0)        # IEC 61672-1, anexo E


def ponderacion_a(f):
    f = np.asarray(f, dtype=float)
    f1, f2, f3, f4 = F_A
    ra = f4 ** 2 * f ** 4 / ((f ** 2 + f1 ** 2) * np.sqrt((f ** 2 + f2 ** 2) * (f ** 2 + f3 ** 2)) * (f ** 2 + f4 ** 2))
    return 20 * np.log10(ra) + 2.0


def ponderacion_a_digital(fs=FS):
    """Ponderación A por la transformación bilineal: tres secciones de segundo orden (sos), 0 dB a 1 kHz."""
    w = [2 * np.pi * v for v in F_A]
    z = [0, 0, 0, 0]
    p = [-w[0], -w[0], -w[1], -w[2], -w[3], -w[3]]
    zd, pd, kd = signal.bilinear_zpk(z, p, 1.0, fs)
    sos = signal.zpk2sos(zd, pd, kd)
    _, h = signal.sosfreqz(sos, worN=[1000.0], fs=fs)
    sos[0, :3] /= abs(h[0])
    return sos


def sos_db(sos, f, fs=FS):
    _, h = signal.sosfreqz(sos, worN=np.asarray(f, dtype=float), fs=fs)
    return 20 * np.log10(np.abs(h) + 1e-30)


def cuantifica_sos(sos, C=18):
    """Coeficientes en Qx de 27a-biquad (C bits, C − 2 fraccionarios), vueltos a real."""
    q = sos.copy()
    for s in q:
        for j in (0, 1, 2, 4, 5):
            s[j] = BIQ.cuantifica(s[j], C) / 2 ** (C - 2)
    return q


BANDAS = [31.25 * 2 ** k for k in range(10)]           # 31,25 Hz … 16 kHz, una octava
GANANCIAS = [6, 4, 0, -3, -6, -3, 0, 3, 6, 9]
Q_OCTAVA = math.sqrt(2)


def pico(f0, g, q=Q_OCTAVA, fs=FS):
    """Sección de pico de Bristow-Johnson (la de 27a), normalizada a a0 = 1, como fila sos."""
    A = 10 ** (g / 40)
    w = 2 * math.pi * f0 / fs
    al = math.sin(w) / (2 * q)
    a0 = 1 + al / A
    return np.array([(1 + al * A) / a0, -2 * math.cos(w) / a0, (1 - al * A) / a0, 1.0,
                     -2 * math.cos(w) / a0, (1 - al / A) / a0])


def ecualizador(ganancias=GANANCIAS):
    return np.array([pico(f, g) for f, g in zip(BANDAS, ganancias)])


# ---------------------------------------------------------------- evidencia
def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def cifras():
    r = {}
    # reloj de I2S
    r["bclk_48"] = hz(bclk(48000), 3)
    r["bclk_441"] = hz(bclk(44100), 4)
    r["mclk_48"] = hz(256 * 48000, 3)
    r["fs_max_inmp"] = hz(HOJAS["inmp441_sck"][1] / 64, 0)
    r["fs_min_inmp"] = hz(HOJAS["inmp441_sck"][0] / 64, 2)
    r["clk_24576"] = hz(2 * 4 * bclk(48000), 3)
    for fclk, nom in ((27e6, "27"), (25e6, "25"), (100e6, "100")):
        d, f, e = divisor_entero(fclk)
        r[f"div_{nom}"] = str(d)
        r[f"fs_{nom}"] = hz(f, 2)
        r[f"err_{nom}"] = coma(100 * e, 2) + " %"
        r[f"cents_{nom}"] = coma(1200 * math.log2(1 + e), 0) + " cents"
    for fclk, nom in ((27e6, "27"), (100e6, "100")):
        s = 1 / fclk / math.sqrt(12)
        r[f"sigma_{nom}"] = coma(s * 1e9, 2) + " ns"
        r[f"snrj_{nom}_1k"] = db(snr_jitter(1e3, s))
        r[f"snrj_{nom}_20k"] = db(snr_jitter(20e3, s))
        r[f"snrj_med_{nom}_20k"] = db(snr_jitter_medida(20e3 * 1.0123, fclk))
    r["sigma_16b_20k"] = coma(1e12 / (2 * math.pi * 20e3) * 10 ** (-(6.02 * 16 + 1.76) / 20), 0) + " ps"
    # sigma-delta
    for L in (1, 2, 3, 4):
        r[f"sqnr_L{L}_64"] = db(sqnr_teorica(L, 64))
    r["sqnr_med_L2_64"] = db(sqnr_medida(2, 64))
    r["sqnr_L2_64_m6"] = db(sqnr_teorica(2, 64) - 6.02)
    r["sqnr_med_L3_64"] = db(sqnr_medida(3, 64))
    r["osr"] = str(int(3.072e6 / 48000))
    # CIC del PDM
    fin = 3.072e6
    r["cic_bits"] = str(PDM.CIC.bits(PDM.R, PDM.N, 1, PDM.WIN))
    r["cic_fondo"] = coma(PDM.fondo_escala())
    r["cic_fondo_db"] = db(20 * math.log10(PDM.fondo_escala() / 32768), 2)
    r["cic_ganancia_bits"] = str(int(math.log2(PDM.R ** PDM.N)))
    r["cic_caida_20k"] = db(float(cic_db(20e3 / fin)), 2)
    r["cic_caida_10k"] = db(float(cic_db(10e3 / fin)), 2)
    r["cic_alias_28k"] = db(float(cic_db(28e3 / fin)), 1)
    r["cic_alias_44k"] = db(float(cic_db(44e3 / fin)), 1)
    _, y = pdm_tono()
    r["snr_pdm_cic"] = db(snr_banda(y, 85, int(4096 * 20 / 48)))
    r["snr_pdm_cic_10k"] = db(snr_banda(y, 85, int(4096 * 10 / 48)))
    # sonómetro
    u, e = error_tabla()
    r["tab_err_max"] = coma(float(np.max(np.abs(e))), 4)
    r["tab_cota"] = coma(cota_tabla(), 4)
    r["tab_err_db"] = db(10 * math.log10(2) * float(np.max(np.abs(e))), 3)
    r["tab_cota_db"] = db(10 * math.log10(2) * cota_tabla(), 3)
    um = 1 / math.log(2) - 1
    r["mitchell_err"] = coma(math.log2(1 + um) - um, 3)
    r["mitchell_db"] = db(10 * math.log10(2) * (math.log2(1 + um) - um), 2)
    r["retardo_us"] = coma(2 / FS * 1e6, 1) + " µs"
    r["ciclos_muestra"] = coma(25e6 / FS, 0)
    # ejercicio 8: S = 3·2^38
    s8 = 3 << 38
    e8 = s8.bit_length() - 1
    tab = SON.tabla()
    r["ej8_e"] = str(e8)
    r["ej8_tab"] = str(tab[32])
    lr8 = (e8 << SON.F) + tab[32] - ((SON.K + 2 * SON.W - 3) << SON.F)
    r["ej8_lr"] = coma(lr8)
    r["ej8_nivel16"] = coma(SON.nivel_ventana(s8))
    r["ej8_nivel"] = db(SON.nivel_ventana(s8) / 16, 4)
    r["ej8_exacto"] = db(10 * math.log10(s8 / 2 ** (SON.K + 2 * SON.W - 3)), 4)
    r["ej8_prod"] = coma(lr8 * SON.C + (1 << 15))
    # ejercicio 5: 44,1 kHz con 25 MHz
    d5, f5, e5 = divisor_entero(25e6, 44100)
    r["ej5_div"], r["ej5_fs"] = str(d5), hz(f5, 2)
    r["ej5_err"], r["ej5_cents"] = coma(100 * e5, 2) + " %", coma(1200 * math.log2(1 + e5), 0) + " cents"
    r["ej5_cociente"] = coma(25e6 / (2 * bclk(44100)), 3)
    # ejercicio 7
    r["ej7_spl"] = coma(-38 + 94 + 26, 0) + " dB SPL"
    r["snr16"] = db(6.02 * 16 + 1.76)
    r["son_C"] = coma(SON.C)
    r["son_ofs"] = str(SON.K + 2 * SON.W - 3)
    r["son_suma_bits"] = str(2 * SON.W + SON.K)
    r["son_suelo"] = db(SON.nivel_ventana(0) / 16, 2)
    r["son_ventana_ms"] = coma(1000 * 2 ** SON.K / FS, 1) + " ms"
    r["son_ventana_13_ms"] = coma(1000 * 2 ** 13 / FS, 1) + " ms"
    n = 1 << SON.K
    xs = [round(32767 * math.sin(2 * math.pi * k / 64)) for k in range(n)]
    r["son_fs_seno"] = db(SON.niveles(xs)[0] / 16, 4)
    r["son_fs_exacto"] = db(SON.dbfs(xs), 4)
    xs = [round(3277 * math.sin(2 * math.pi * k / 64)) for k in range(n)]
    r["son_m20"] = db(SON.niveles(xs)[0] / 16, 4)
    r["son_m20_exacto"] = db(SON.dbfs(xs), 4)
    r["sigma_L_4096"] = db(sigma_nivel(4096), 3)
    r["sigma_L_4096_med"] = db(sigma_nivel_medida(4096), 3)
    r["sigma_L_256"] = db(sigma_nivel(256), 2)
    r["spl_fondo"] = coma(94 - HOJAS["inmp441_sens"], 0) + " dB SPL"
    r["spl_ruido"] = coma(94 - HOJAS["inmp441_snr"], 0) + " dB SPL"
    # ponderación A
    for f in (31.5, 100, 1000, 10000):
        r[f"a_{int(f)}"] = db(float(ponderacion_a(f)), 1)
    sos = ponderacion_a_digital()
    for f in (10000, 16000):
        r[f"a_dig_err_{f // 1000}k"] = db(float(sos_db(sos, [f])[0] - ponderacion_a(f)), 2)
    sq = cuantifica_sos(sos)
    fr = np.array([20.0, 31.5, 50.0])
    d = sos_db(sq, fr) - sos_db(sos, fr)
    r["a_q_err_20"] = db(float(d[0]), 2)
    r["a_q_err_31"] = db(float(d[1]), 2)
    r["a_polo_r"] = coma(float(math.exp(-2 * math.pi * F_A[0] / FS)), 5)
    # ecualizador
    eq = ecualizador()
    eqq = cuantifica_sos(eq)
    f = np.geomspace(20, 20000, 2000)
    dif = sos_db(eqq, f) - sos_db(eq, f)
    r["eq_err_max"] = db(float(np.max(np.abs(dif))), 3)
    gb = sos_db(eq, BANDAS)
    r["eq_16k_pedido"] = db(GANANCIAS[-1], 0)
    r["eq_16k_sale"] = db(float(gb[-1]), 1)
    r["eq_8k_pedido"] = db(GANANCIAS[-2], 0)
    r["eq_8k_sale"] = db(float(gb[-2]), 1)
    r["eq_max"] = db(float(np.max(sos_db(eq, f))), 1)
    # síntesis
    for d_, nom in (("30a-i2s", "a"), ("30b-pdm", "b"), ("30c-sonometro", "c")):
        try:
            ev = evidencia(d_).get("sintesis", {})
        except FileNotFoundError:
            continue
        for fam in ("ice40", "ecp5", "kria"):
            if ev.get(fam, {}).get("fmax_mhz"):
                r[f"fmax_{nom}_{fam}"] = coma(ev[fam]["fmax_mhz"], 0) + " MHz"
        for fam, s in ev.items():
            if "recursos" in s:
                for rec, v in s["recursos"].items():
                    r[f"{rec}_{nom}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
        k26 = ev.get("kria", {})
        if "wns_ns" in k26:
            r[f"wns_{nom}_kria"] = coma(k26["wns_ns"], 2) + " ns"
            r[f"objetivo_{nom}_kria"] = coma(k26["objetivo_mhz"]) + " MHz"
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
