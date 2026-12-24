"""Cifras del capítulo 44 (Receptores digitales): {=cap44.clave}.

Todo sale de aquí: de los modelos de hdl/44a-ddc y hdl/44b-sd-lvds (que a su vez cargan los de 43a, 29a y 26a),
de la evidencia del banco (evidencia/39*.json) o de NumPy. Los datos del AD9226 son los de calculos/cap25.py.
Las funciones las usan también figuras/44_graficas.py y figuras/44_figuras.py.

Uso: python calculos/cap44.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))


def _modelo(ruta):
    spec = importlib.util.spec_from_file_location("modelo_" + ruta.replace("-", "_").replace("/", "_"),
                                                  REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


DDC = _modelo("hdl/44a-ddc")
SD = _modelo("hdl/44b-sd-lvds")
from calculos import cap25  # noqa: E402

AD = cap25.AD9226
FS = 65e6                       # AD9226 a su velocidad máxima (capítulo 25)
F_EMISORA = 100.0e6             # la emisora del ejemplo
B_CANAL = 200e3                 # ancho de un canal de FM comercial
FM = (88e6, 108e6)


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


def mhz(v, dec=2):
    return coma(v / 1e6, dec) + " MHz"


def khz(v, dec=0):
    return coma(v / 1e3, dec) + " kHz"


# ---------------------------------------------------------------- plan de frecuencias
def zona(f, fs=FS):
    """Zona de Nyquist (1, 2, 3…) de la frecuencia f."""
    return int(math.floor(2 * f / fs)) + 1


def f_digital(f, fs=FS):
    """Frecuencia con signo en [−fs/2, fs/2) en la que aparece f tras muestrear."""
    return f - round(f / fs) * fs


def signo_zona(f, fs=FS):
    return 1 if zona(f, fs) % 2 else -1


def plegada(f, fs=FS):
    return abs(f_digital(f, fs))


def espejo(f_d, fs=FS):
    """Donde cae, tras el mezclador, la componente −f_d de una entrada real: −2·f_d plegada."""
    return f_digital(-2 * f_d, fs)


def respuesta_cadena(f, fs=1.0):
    """|H| de CIC + compensador, con f en ciclos por muestra de la entrada (sin ↓2 final)."""
    f = np.asarray(f, dtype=float) / fs
    r = DDC.R
    hc = DDC.CIC.respuesta(f, r, DDC.NC, 1)
    c = np.array(DDC.COEF, dtype=float) / 2 ** 17
    hf = np.abs(np.exp(-2j * np.pi * np.outer(f * r, np.arange(len(c)))) @ c)
    return hc * hf


def armonicos(f, kmax=5, fs=FS):
    return {k: plegada(k * f, fs) for k in range(1, kmax + 1)}


def ruido_plegado_db(b_ruido, fs=FS):
    """Pérdida de SNR si el ruido de entrada ocupa de 0 a b_ruido sin filtro paso banda."""
    return 10 * math.log10(max(1.0, 2 * b_ruido / fs))


# ---------------------------------------------------------------- ganancia de procesado y bits
def ganancia_db(fs, b):
    return 10 * math.log10(fs / (2 * b))


def perdida_bits_db(dbits, ds=(1, 16, 32), sigma=0.0):
    """Pérdida de SNR por recuantificar a WX + dbits bits en las etapas de diezmado acumulado ds, con un ADC
    cuyo ruido es el de cuantificación más sigma LSB eficaces de ruido analógico."""
    rho = (1 / 12) / (1 / 12 + sigma ** 2)
    return 10 * math.log10(1 + rho * 2.0 ** (1 - 2 * dbits) * sum(ds))


def ganancia_cadena_db():
    """Ganancia de procesado con la respuesta real de la cadena: |H(f0)|²/(2·∫|H|²), f a la tasa de entrada."""
    f = np.linspace(-0.5, 0.5, 2 ** 16, endpoint=False)
    h2 = respuesta_cadena(f) ** 2
    return 10 * math.log10(float(respuesta_cadena([0.0])[0]) ** 2 / (2 * h2.mean()))


def hann(n):
    """Ventana de Hann periódica: con un tono coherente deja solo tres bins (la simétrica fuga a −70 dB)."""
    return 0.5 - 0.5 * np.cos(2 * np.pi * np.arange(n) / n)


def snr_complejo(z, k0, guarda=2, fuera=()):
    """SNR de un fasor en el bin k0 de la FFT de z (ventana de Hann), con el ruido de toda la banda;
    «fuera» son otros bins (con su guarda) que no cuentan como ruido, p. ej. el espejo."""
    n = len(z)
    w = hann(n)
    p = np.abs(np.fft.fft((np.asarray(z) - np.mean(z)) * w)) ** 2
    sen = p[[(k0 + j) % n for j in range(-guarda, guarda + 1)]].sum()
    quita = sum(p[[(k + j) % n for j in range(-guarda, guarda + 1)]].sum() for k in fuera)
    return 10 * math.log10(sen / (p.sum() - sen - quita))


@lru_cache(None)
def experimento_ganancia(n_sal=1024, sigma=0.0, wm=18, semilla=39, amp=1500, nk=37, f_nco=6 / 32):
    """Un tono con ruido gaussiano de sigma LSB por el DDC bit a bit; devuelve (SNR de entrada en dB sobre
    fs/2, SNR de salida en dB sobre la tasa de salida, SNR tras el mezclador, SNR tras el CIC).
    Con f_nco = 6/32 los 20 bits que trunca el NCO son cero (no hay espurios de fase, capítulo 43) y el espejo,
    en −2·f_nco = −6/16, cae en un cero del CIC."""
    d = DDC.D
    n = n_sal * d + 80 * d
    nu = f_nco + nk / (n_sal * d)                  # el fasor cae en el bin nk de la salida
    rng = np.random.default_rng(semilla)
    xr = amp * np.cos(2 * np.pi * nu * np.arange(n)) + sigma * rng.standard_normal(n)
    xs = np.clip(np.round(xr), -2048, 2047).astype(int).tolist()
    yi, yq, et = DDC.ddc(xs, DDC.fcw_de(f_nco, 1.0), wm=wm, etapas=True)
    # entrada: SNR real de toda la banda (Hann sobre los n últimos múltiplos de 2)
    m = n_sal * d
    x = np.array(xs[-m:], dtype=float)
    p = np.abs(np.fft.rfft((x - x.mean()) * hann(m))) ** 2
    k = int(round(nu * m))
    sen = p[k - 2:k + 3].sum()
    snr_in = 10 * math.log10(sen / (p.sum() - sen))
    z = np.array(yi[-n_sal:]) + 1j * np.array(yq[-n_sal:])
    snr_out = snr_complejo(z, nk)
    zm = np.array(et["mi"][-m:]) + 1j * np.array(et["mq"][-m:])
    k_esp = int(round(-2 * nu * m)) % m
    snr_m = snr_complejo(zm, nk, fuera=(k_esp,))
    nc = n_sal * 2
    zc = np.array(et["ci"][-nc:]) + 1j * np.array(et["cq"][-nc:])
    snr_c = snr_complejo(zc, nk)
    return snr_in, snr_out, snr_m, snr_c


# ---------------------------------------------------------------- sigma-delta con comparador LVDS
SIGMA_C = 0.002     # ruido eficaz supuesto del comparador, V (hipótesis: a medir en la placa)


def bucle_np(v_in, n, t_rc=SD.T_RC, vo=SD.VO, v0=0.0, sigma_c=0.0, semilla=39):
    """El bucle de modelo.modula() con v_in como array (más rápido para las figuras); sigma_c: ruido del
    comparador, que se suma a la entrada en cada decisión."""
    a = math.exp(-t_rc)
    v, bits, vs = v0, np.empty(n, dtype=np.int8), np.empty(n)
    vin = np.broadcast_to(np.asarray(v_in, dtype=float), (n,))
    if sigma_c:
        vin = vin + sigma_c * np.random.default_rng(semilla).standard_normal(n)
    for k in range(n):
        b = 1 if vin[k] > v else 0
        bits[k] = b
        v = a * v + (1 - a) * vo * b
        vs[k] = v
    return bits, vs


def ntf2(f, a):
    """|NTF|² del bucle con integrador con pérdidas, f en ciclos por muestra."""
    return (1 - a) ** 2 + 4 * a * np.sin(np.pi * np.asarray(f)) ** 2


def ruido_banda(osr, a, sigma2=1 / 3):
    """Ruido de cuantificación en la banda [0, fs/(2·OSR)] (bits leídos como ±1)."""
    return sigma2 * ((1 - a) ** 2 / osr + a * math.pi ** 2 / (3 * osr ** 3))


def snr_sd_teo(osr, a, amp=0.5):
    return 10 * math.log10(amp ** 2 / 2 / ruido_banda(osr, a))


def hinv2(f, a):
    """|H_inv|² = |1 − a·e^(−j2πf)|²/(1 − a)²: lo que el bucle hace a la señal (el inverso del RC)."""
    return ntf2(f, a) / (1 - a) ** 2


def a_max(f, a, vo=SD.VO):
    """Amplitud máxima de entrada antes de que los bits saturen: (VO/2)/|H_inv(f)|."""
    return vo / 2 / np.sqrt(hinv2(f, a))


def snr_canal_teo(f0, b, a, amp_n, sigma2=1 / 3):
    """SNR en un canal de ancho b (ciclos por muestra) en f0 para una amplitud amp_n (relativa a VO/2) que no
    satura: la señal y el ruido pasan por el mismo filtro y la frecuencia se cancela."""
    return 10 * np.log10(amp_n ** 2 / (4 * sigma2 * b * (1 - a) ** 2)) + 0 * np.asarray(f0)


def snr_canal_max(f0, b, a, sigma2=1 / 3):
    return 10 * np.log10(1 / (4 * sigma2 * b * ntf2(f0, a)))


@lru_cache(None)
def snr_sd_medida(osr, t_rc=SD.T_RC, n=1 << 17, amp_v=0.25):
    """SNR medida en el bucle con un seno lento de amp_v voltios sobre VO/2, en la banda fs/(2·OSR)."""
    k0 = max(3, int(n / osr / 2 / 4))              # el tono a un cuarto de la banda
    t = np.arange(n)
    vin = SD.VO / 2 + amp_v * np.sin(2 * np.pi * k0 * t / n)
    bits, _ = bucle_np(vin, n, t_rc, SD.VO, SD.VO / 2, SIGMA_C)
    x = 2.0 * bits - 1
    p = np.abs(np.fft.rfft((x - x.mean()) * hann(n))) ** 2
    kb = int(n / osr / 2)
    sen = p[k0 - 3:k0 + 4].sum()
    return 10 * math.log10(sen / (p[1:kb + 1].sum() - sen))


@lru_cache(None)
def snr_canal_medida(f0, b, amp_v=0.1, t_rc=SD.T_RC, n=1 << 18):
    """SNR medida en un canal de ancho b (ciclos por muestra) alrededor de un tono en f0."""
    k0 = int(round(f0 * n))
    t = np.arange(n)
    vin = SD.VO / 2 + amp_v * np.sin(2 * np.pi * k0 * t / n)
    bits, _ = bucle_np(vin, n, t_rc, SD.VO, SD.VO / 2, SIGMA_C)
    x = 2.0 * bits - 1
    p = np.abs(np.fft.rfft((x - x.mean()) * hann(n))) ** 2
    kb = int(round(b * n / 2))
    sen = p[k0 - 3:k0 + 4].sum()
    ruido = p[k0 - kb:k0 + kb + 1].sum() - sen
    return 10 * math.log10(sen / ruido)


@lru_cache(None)
def compresion_1db(f0, t_rc=SD.T_RC, n=1 << 14):
    """Amplitud de entrada (V) a la que la raya de los bits queda 1 dB por debajo de la recta A·|H_inv|."""
    a = math.exp(-t_rc)
    m = n // 2                                  # se mira la segunda mitad, con un número entero de ciclos
    k0 = max(1, int(round(f0 * m)))
    f0 = k0 / m
    t = np.arange(n)
    for amp in np.geomspace(0.5 * float(a_max(f0, a)), 1.6, 80):
        vin = SD.VO / 2 + amp * np.sin(2 * np.pi * f0 * t)
        bits, _ = bucle_np(vin, n, t_rc, SD.VO, SD.VO / 2, SIGMA_C)
        x = 2.0 * bits[n - m:] - 1
        z = np.abs(np.sum(x * np.exp(-2j * np.pi * f0 * np.arange(n - m, n)))) * 2 / m
        lineal = amp / (SD.VO / 2) * math.sqrt(hinv2(f0, a))
        if z < lineal * 10 ** (-1 / 20):
            return amp
    return float("nan")


def error_media(v_in, t_rc=SD.T_RC, n=60000):
    bits, _ = bucle_np(v_in, n, t_rc, SD.VO, v_in)
    return SD.VO * bits[2000:].mean() - v_in


@lru_cache(None)
def prueba_espectro(n_sal=1024, k_ofs=60, vecina=2.0e6, amp=900, sigma=1.0):
    """La emisora de 100 MHz (+k_ofs bins de salida) y una vecina a +vecina Hz, igual de fuertes, con ruido,
    muestreadas a 65 MS/s y pasadas por el modelo bit a bit de 44a. Devuelve (xs, yi, yq)."""
    d = DDC.D
    n = n_sal * d + 80 * d
    fd = f_digital(F_EMISORA) / FS
    nu1 = -(fd + k_ofs / (n_sal * d))
    nu2 = -(fd + vecina / FS)
    t = np.arange(n)
    rng = np.random.default_rng(39)
    xr = amp * np.cos(2 * np.pi * nu1 * t) + amp * np.cos(2 * np.pi * nu2 * t) + sigma * rng.standard_normal(n)
    xs = tuple(np.clip(np.round(xr), -2048, 2047).astype(int).tolist())
    yi, yq = DDC.ddc(list(xs), DDC.fcw_de(fd, 1.0))
    return xs, yi, yq


def peor_en_banda(n_sal=1024, k_ofs=60):
    """Mayor raya de la banda útil (±0,15·fs/16) que no es la emisora, en dB respecto de ella."""
    _, yi, yq = prueba_espectro(n_sal, k_ofs)
    z = np.array(yi[-n_sal:]) + 1j * np.array(yq[-n_sal:])
    q = np.abs(np.fft.fft(z * hann(n_sal))) ** 2
    k = np.fft.fftfreq(n_sal, 1 / n_sal).astype(int)
    util = np.abs(k) <= int(0.15 * 2 * n_sal)          # ±0,3 de la tasa de salida
    otra = util & (np.abs(k - k_ofs) > 2)
    return 10 * math.log10(q[otra].max() / q[k == k_ofs][0])


def traza(nombre):
    return json.loads((REPO / "evidencia" / "trazas" / f"{nombre}.json").read_text(encoding="utf-8"))


# ---------------------------------------------------------------- evidencia
def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def ejercicios():
    c = {}
    # 5: banda aérea
    f = 125e6
    fd = f_digital(f)
    c["ej5_zona"] = str(zona(f))
    c["ej5_fd"] = mhz(fd, 1)
    fcw = DDC.fcw_de(fd, FS)
    c["ej5_fcw"] = coma(fcw)
    c["ej5_fcw_hex"] = f"0x{fcw:08X}"
    c["ej5_esp"] = mhz(espejo(fd), 1)
    c["ej5_rech"] = db(-20 * math.log10(float(respuesta_cadena([espejo(fd) / FS])[0])), 0)
    c["ej5_a2"] = mhz(plegada(2 * f), 1)
    c["ej5_a3"] = mhz(plegada(3 * f), 1)
    # 6: espejo en un cero
    paso = FS / (2 * DDC.R)
    c["ej6_paso"] = mhz(paso, 4)
    v = [coma(k * paso / 1e6, 3) for k in range(1, 20) if 25e6 <= k * paso <= 32e6]
    c["ej6_lista"] = "; ".join(v[:-1]) + " y " + v[-1] + " MHz"
    fs2 = 100e6 / (2 - 14 / 32)
    c["ej6_fs"] = mhz(fs2, 1).replace("MHz", "MS/s")
    c["ej6_fd"] = mhz(f_digital(F_EMISORA, fs2), 1)
    c["ej6_paso2"] = mhz(fs2 / 32, 1)
    # 7: presupuesto con un ADC de 14 bits
    ds = (1, 64, 256)
    c["ej7_g"] = db(10 * math.log10(256 / 2), 2)
    lim = (10 ** 0.025 - 1) / sum(ds)
    dbits = (1 - math.log2(lim)) / 2
    c["ej7_suma"] = str(sum(ds))
    c["ej7_db_real"] = coma(dbits, 2)
    c["ej7_db"] = str(math.ceil(dbits))
    c["ej7_w"] = str(14 + math.ceil(dbits))
    c["ej7_perd"] = db(perdida_bits_db(math.ceil(dbits), ds), 2)
    # 8: onda media con LVDS a 200 MHz
    t_rc = 5e-9 / 1e-6
    a = math.exp(-t_rc)
    f0, b = 1e6 / 200e6, 10e3 / 200e6
    c["ej8_a"] = coma(a, 5)
    c["ej8_amax"] = coma(float(a_max(f0, a)) * 1000, 0) + " mV"
    c["ej8_snr"] = db(float(snr_canal_max(f0, b, a)))
    c["ej8_snr_inf"] = db(10 * math.log10(1 / (4 / 3 * b * 4 * math.sin(math.pi * f0) ** 2)))
    c["ej8_1ma"] = coma(2 * math.sin(math.pi * f0) ** 2, 6)
    c["ej8_rc_opt"] = coma(5e-9 / (2 * math.sin(math.pi * f0) ** 2) * 1e6, 1) + " µs"
    c["ej8_amax_opt"] = coma(float(a_max(f0, 1 - 2 * math.sin(math.pi * f0) ** 2)) * 1000, 0) + " mV"
    # 10: R = 64, N = 2
    c["ej10_b"] = str(2 + 2 * 6)
    c["ej10_escala"] = coma((64 ** 2) >> 2)
    c["ej10_fs"] = coma(100e6 / 64 / 1e6, 4) + " MS/s"
    # 11: productos por segundo del compensador
    f1 = FS / DDC.R
    c["ej11_f1"] = coma(f1 / 1e6, 4) + " MS/s"
    c["ej11_trans"] = coma(f1 * 11 / 1e6, 1) + " millones"
    c["ej11_poli"] = coma(f1 / 2 * 21 / 1e6, 1) + " millones"
    c["ej11_ciclos"] = str(DDC.R)
    return c


def cifras():
    c = {}
    # plan de frecuencias del ejemplo
    fd = f_digital(F_EMISORA)
    c["fs"] = mhz(FS, 0)
    c["f_emisora"] = mhz(F_EMISORA, 1)
    c["zona"] = str(zona(F_EMISORA))
    c["f_d"] = mhz(fd, 1)
    c["f_d_abs"] = mhz(abs(fd), 1)
    fcw = DDC.fcw_de(fd, FS)
    c["fcw"] = coma(fcw)
    c["fcw_hex"] = f"0x{fcw:08X}"
    c["f_nco_real"] = coma((fcw - (1 << 32)) * FS / 2 ** 32 / 1e6, 6) + " MHz"
    c["err_nco"] = coma(abs((fcw - (1 << 32)) * FS / 2 ** 32 - fd), 3) + " Hz"
    esp = espejo(fd)
    c["espejo"] = mhz(esp, 1)
    c["espejo_rechazo"] = db(-20 * math.log10(float(respuesta_cadena([esp / FS])[0])), 0)
    c["dc_rechazo"] = db(-20 * math.log10(float(respuesta_cadena([-fd / FS])[0])), 0)
    c["salida_fs"] = coma(FS / DDC.D / 1e6, 4) + " MS/s"
    c["banda_util"] = khz(0.15 * FS / DDC.R)
    c["dfase_nco"] = coma(FS / 2 ** 32 * 1000, 1) + " mHz"
    # submuestreo: otras emisoras
    for f in (88e6, 108e6):
        c[f"pleg_{int(f/1e6)}"] = mhz(plegada(f), 1)
    # armónicos del ejemplo: qué emisoras de la banda ensucian el canal con su 2.º y 3.er armónico
    for k in (2, 3):
        malas = [f / 1e6 for f in np.arange(FM[0], FM[1] + 1, 100e3)
                 if abs(plegada(k * f) - abs(fd)) < B_CANAL / 2 + 1]
        c[f"arm{k}_n"] = str(len(malas))
        c[f"arm{k}_lista"] = " y ".join(coma(v, 1) for v in malas) + " MHz" if malas else "ninguna"
    c["arm2_100"] = mhz(plegada(2 * F_EMISORA), 0)
    c["arm3_100"] = mhz(plegada(3 * F_EMISORA), 0)
    # ruido plegado
    c["bw_ad9226"] = "750 MHz"
    c["pleg_750"] = db(ruido_plegado_db(750e6), 1)
    c["zonas_750"] = coma(2 * 750e6 / FS, 1)
    c["pleg_fm"] = db(ruido_plegado_db(FS / 2 * 2), 1)
    # ganancia de procesado
    c["d"] = str(DDC.D)
    c["g_d"] = db(10 * math.log10(DDC.D / 2), 2)
    c["g_canal"] = db(ganancia_db(FS, B_CANAL), 1)
    c["snr_ad9226"] = db(AD["snr_31mhz"], 0)
    c["snr_canal_fm"] = db(AD["snr_31mhz"] + ganancia_db(FS, B_CANAL), 0)
    si, so, sm, sc = experimento_ganancia(sigma=4.0)
    c["exp_sigma"] = "4"
    c["exp_snr_in"] = db(si)
    c["exp_snr_c"] = db(sc)
    c["exp_snr_out"] = db(so)
    c["exp_snr_in_teo"] = db(10 * math.log10(1500 ** 2 / 2 / (16 + 1 / 12)))
    c["exp_ganancia"] = db(so - si)
    c["exp_ganancia_teo"] = db(10 * math.log10(DDC.D / 2), 1)
    c["g_cadena"] = db(ganancia_cadena_db(), 1)
    # presupuesto de bits, con el ruido de entrada del AD9226
    sg = AD["ruido_lsb"]
    c["ruido_ad"] = coma(sg, 2) + " LSB"
    ref = experimento_ganancia(sigma=sg)
    c["q_snr_in"] = db(ref[0])
    for wm in (13, 14, 16, 18):
        si_, so_, _, _ = experimento_ganancia(sigma=sg, wm=wm)
        c[f"q_gan_w{wm}"] = db(so_ - si_)
        c[f"q_perd_w{wm}"] = db(ganancia_cadena_db() - (so_ - si_))
        c[f"perd_w{wm}"] = db(perdida_bits_db(wm - 12, sigma=sg), 1)
        c[f"q_snr_out{wm}"] = db(so_)
    si_, so_, _, _ = experimento_ganancia(sigma=sg, f_nco=0.2)
    c["q_snr_out_nco"] = db(so_)
    c["s_mezclador"] = str(DDC.S)
    # sigma-delta LVDS
    a = math.exp(-SD.T_RC)
    c["t_rc"] = coma(SD.T_RC, 2)
    c["vo"] = coma(SD.VO, 1) + " V"
    c["a"] = coma(a, 4)
    c["sd_r"] = str(SD.R)
    c["sd_n"] = str(SD.N)
    c["sd_b"] = str(SD.B)
    c["sd_escala"] = coma(SD.ESCALA)
    c["sd_fs_sal"] = coma(100e6 / SD.R / 1e3, 1) + " kS/s"
    for v in (0.6, 2.4):
        c[f"err_{int(v*10)}"] = coma(error_media(v) * 1000, 1) + " mV"
        c[f"err_teo_{int(v*10)}"] = coma(SD.T_RC * (SD.VO / 2 - v) * 1000, 1) + " mV"
    osr_c = math.pi / math.sqrt(3) * math.sqrt(a) / (1 - a)
    c["osr_c"] = coma(osr_c, 0)
    for osr in (64, 256):
        c[f"snr_sd_teo_{osr}"] = db(snr_sd_teo(osr, a, 0.25 / (SD.VO / 2)))
        c[f"snr_sd_med_{osr}"] = db(snr_sd_medida(osr))
    c["snr_ideal_256"] = db(snr_sd_teo(256, 1 - 1e-12, 0.25 / (SD.VO / 2)))
    c["sigma_c"] = coma(SIGMA_C * 1000, 0) + " mV"
    c["fc_rc"] = khz(100e6 * SD.T_RC / (2 * math.pi))
    for f in (0.002, 0.01):
        c[f"amax_{int(f*1000)}"] = coma(float(a_max(f, a)), 2) + " V"
        c[f"comp_{int(f*1000)}"] = coma(compresion_1db(f), 2) + " V"
    c["canal_snr_teo"] = db(float(snr_canal_teo(0.01, 2e-4, a, 0.1 / (SD.VO / 2))))
    c["canal_snr_med_01"] = db(snr_canal_medida(0.001, 2e-4))
    c["canal_snr_med_10"] = db(snr_canal_medida(0.01, 2e-4))
    c["canal_max_10"] = db(float(snr_canal_max(0.01, 2e-4, a)))
    c["canal_max_1"] = db(float(snr_canal_max(0.001, 2e-4, a)))
    c.update(ejercicios())
    c["peor_banda"] = db(peor_en_banda(), 0)
    c["ofs_emisora"] = khz(60 / 1024 * FS / DDC.D)
    try:
        d = traza("44a-ddc-arranque")["datos"]
        n0 = d["rst"].index(0)
        cv = [i for i, v in enumerate(d["c_val"]) if v]
        yv = [i for i, v in enumerate(d["y_val"]) if v]
        fv = [i for i, v in enumerate(d["f_val"]) if v]
        c["tr_rst"] = str(n0)
        c["tr_cval"] = str(cv[0])
        c["tr_fval"] = str(fv[0])
        c["tr_yval"] = str(yv[0])
        c["tr_cper"] = str(cv[1] - cv[0])
        c["tr_yper"] = str(yv[1] - yv[0])
    except (FileNotFoundError, ValueError, IndexError):
        pass
    # evidencia del banco
    try:
        ev = evidencia("44a-ddc")["sintesis"]
        e5 = ev["ecp5"]["recursos"]
        c["ddc_lut_ecp5"] = coma(e5["lut"])
        c["ddc_ff_ecp5"] = coma(e5["ff"])
        c["ddc_dsp_ecp5"] = str(e5["dsp"])
        c["ddc_fmax_ecp5"] = coma(ev["ecp5"]["fmax_mhz"], 0) + " MHz"
        k = ev.get("kria", {})
        if k:
            c["ddc_kria_obj"] = coma(k["objetivo_mhz"], 0) + " MHz"
            c["ddc_kria_wns"] = coma(k["wns_ns"], 3) + " ns"
            c["ddc_kria_dsp"] = str(k["recursos"]["dsp"])
            c["ddc_kria_lut"] = coma(k["recursos"]["lut"])
        c["e9_dsp_ecp5"] = str(json.loads((REPO / "evidencia" / "44-e9-ddc-un-bit.json").read_text())
                               ["sintesis"]["ecp5"]["recursos"]["dsp"])
        ev = evidencia("44b-sd-lvds")["sintesis"]
        c["sd_lut_ice40"] = coma(ev["ice40"]["recursos"]["lut"])
        c["sd_ff_ice40"] = coma(ev["ice40"]["recursos"]["ff"])
        c["sd_fmax_ice40"] = coma(ev["ice40"]["fmax_mhz"], 0) + " MHz"
        c["sd_ff_ecp5"] = coma(ev["ecp5"]["recursos"]["ff"])
        c["sd_fmax_ecp5"] = coma(ev["ecp5"]["fmax_mhz"], 0) + " MHz"
        k = ev.get("kria", {})
        if k:
            c["sd_kria_obj"] = coma(k["objetivo_mhz"], 0) + " MHz"
            c["sd_kria_wns"] = coma(k["wns_ns"], 3) + " ns"
    except (FileNotFoundError, KeyError, TypeError):
        pass
    return c


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
