"""Cifras del capítulo 45 (Demodulación analógica): {=cap45.clave}.

Todo sale de aquí: de los modelos de hdl/45a-am y hdl/45b-fm (que importa el CORDIC de
soluciones/43-e10-cordic-vector), de las soluciones 45-e9 y 45-e10, de la evidencia del banco o de NumPy y SciPy.
Las simulaciones de Monte Carlo (ruido, umbral y clics) se guardan en evidencia/45-montecarlo.json con semilla fija
y solo se rehacen si falta el archivo. El receptor de FM comercial completo (señal múltiplex sintética de 2,4 MS/s,
DDC, discriminador bit a bit de 45b y audio) está en receptor(); deja evidencia/45-fm-audio.wav.
figuras/45_graficas.py y 45_figuras.py usan estas funciones.

Uso: python calculos/cap45.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import functools
import importlib.util
import json
import math
import sys
import wave
from pathlib import Path

import numpy as np
from scipy import signal, special

sys.dont_write_bytecode = True   # importar los modelos no debe dejar __pycache__ en hdl/

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))
EVID = REPO / "evidencia"


def _modelo(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


AM = _modelo("hdl/45a-am", "modelo_45a")
FM = _modelo("hdl/45b-fm", "modelo_45b")
CV = FM.CV
E9 = _modelo("soluciones/45-e9-am-tres-octavos", "modelo_40e9")
E10 = _modelo("soluciones/45-e10-fm-producto", "modelo_40e10")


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
    return coma(float(v), dec) + " dB"


def pc(v, dec=1):
    return coma(100 * float(v), dec) + " %"


def khz(v, dec=0):
    return coma(v / 1e3, dec) + " kHz"


# ---------------------------------------------------------------- AM y envolvente
APROX = {"|I| + |Q|": (1.0, 1.0), "max + min/2": (1.0, 0.5), "max + 3·min/8": (1.0, 0.375)}


def razon(theta, a, b):
    """(α·max + β·min)/|z| para el ángulo θ de la muestra IQ."""
    c, s = np.abs(np.cos(theta)), np.abs(np.sin(theta))
    return a * np.maximum(c, s) + b * np.minimum(c, s)


def error_aprox(a, b):
    th = np.linspace(0, np.pi / 4, 20001)
    r = razon(th, a, b)
    return float(r.min() - 1), float(r.max() - 1)


def rizado_db(a, b, n=4096):
    """Con la portadora girando, la razón es periódica: primer armónico (4 por vuelta) frente a la media."""
    r = razon(2 * np.pi * np.arange(n) / n, a, b)
    R = np.abs(np.fft.rfft(r)) / n
    k = 1 + int(np.argmax(R[1:]))
    return 20 * math.log10(2 * R[k] / R[0]), k


@functools.lru_cache(maxsize=None)
def error_cordic(radio=20000, n=4096):
    """Razón módulo/|z| del CORDIC de 43-e10 en toda la vuelta, ya dividida por su ganancia."""
    g = CV.ganancia()
    th = 2 * np.pi * (np.arange(n) + 0.5) / n
    r = []
    for t in th:
        x, y = round(radio * math.cos(t)), round(radio * math.sin(t))
        r.append(CV.vector(x, y)[0] / (g * math.hypot(x, y)))
    return th, np.array(r)


def eta(m, px=0.5):
    """Eficiencia del detector de envolvente: potencia útil / potencia total."""
    return m * m * px / (1 + m * m * px)


# ---------------------------------------------------------------- FM
def fraccion_carson(beta):
    """Potencia dentro de la banda de Carson, ±(β+1)·fm: rayas n = 0 … ⌊β + 1⌋."""
    n = np.arange(-int(math.floor(beta + 1)), int(math.floor(beta + 1)) + 1)
    return float(np.sum(special.jv(n, beta) ** 2))


def ganancia_fm(beta, px=0.5):
    """SNR de salida frente a γ = P/(N0·W), por encima del umbral: 3β²·Px."""
    return 3 * beta * beta * px


def ganancia_cnr(beta, px=0.5):
    """SNR de salida frente a la CNR en la banda de Carson: 6β²(β+1)·Px."""
    return 6 * beta * beta * (beta + 1) * px


TAU = 50e-6
F1 = 1 / (2 * math.pi * TAU)


def mejora_deenfasis(w=15e3, f1=F1):
    """Reducción del ruido de salida con el deénfasis (ruido de FM ∝ f²)."""
    u = w / f1
    return u ** 3 / (3 * (u - math.atan(u)))


def h_deenfasis_digital(f, fs=FM.FS, alfa=FM.ALFA):
    p = 1 - alfa / 65536
    z = np.exp(-2j * np.pi * np.asarray(f) / fs)
    return (1 - p) / (1 - p * z)


def h_deenfasis(f, tau=TAU):
    return 1 / (1 + 2j * np.pi * np.asarray(f) * tau)


def tau_digital(fs=FM.FS, alfa=FM.ALFA):
    return -1 / (fs * math.log(1 - alfa / 65536))


def irr_db(g, fase_grados):
    """Rechazo de la banda imagen con un error de ganancia g y de fase entre las dos ramas."""
    c = math.cos(math.radians(fase_grados))
    return 10 * math.log10((1 + 2 * g * c + g * g) / (1 - 2 * g * c + g * g))


# ---------------------------------------------------------------- discriminadores
def error_discriminadores(fs=FM.FS, a=20000, n=48):
    """Frecuencia medida frente a la verdadera: arcotangente (CORDIC de 45b) y producto cruzado (45-e10)."""
    fr = np.linspace(-115e3, 115e3, n)
    atan, prod = [], []
    for f in fr:
        ph = 2 * np.pi * f / fs * np.arange(8) + 0.4
        m = [(round(a * math.cos(p)), round(a * math.sin(p))) for p in ph]
        d = [x[0] for x in FM.fm(m)][2:]
        atan.append(np.mean(d) * fs / 65536)
        c = E10.producto(m)[2:]
        # c = A²·sen Δφ / 2^15: se pasa a frecuencia como si sen Δφ fuera Δφ
        prod.append(np.mean(c) * (1 << 15) / (a * a) * fs / (2 * np.pi))
    return fr, np.array(atan), np.array(prod)


# ---------------------------------------------------------------- Monte Carlo (se guarda)
MC = EVID / "45-montecarlo.json"
FS_MC, W_MC = 480e3, 15e3


def _ruido(n, banda, n0, fs, rng):
    """Ruido complejo de densidad n0 (W/Hz) limitado a |f| < banda/2."""
    w = (rng.standard_normal(n) + 1j * rng.standard_normal(n)) * math.sqrt(n0 * fs / 2)
    X = np.fft.fft(w)
    X[np.abs(np.fft.fftfreq(n, 1 / fs)) > banda / 2] = 0
    return np.fft.ifft(X)


def _snr_tono(y, fs, fm, w):
    """SNR de un tono fm en y, contando solo el ruido de |f| < w."""
    Y = np.fft.rfft(y - y.mean())
    f = np.fft.rfftfreq(len(y), 1 / fs)
    tono = np.abs(f - fm) < 1.5 * fs / len(y)
    banda = (f > 50) & (f < w) & ~tono
    return 10 * math.log10(np.sum(np.abs(Y[tono]) ** 2) / np.sum(np.abs(Y[banda]) ** 2))


def _sim_fm(beta, gamma_db, rng, n=1 << 16):
    fs, w = FS_MC, W_MC
    fm = fs * round(w / fs * n) / n                     # tono en un bin exacto
    t = np.arange(n) / fs
    z = np.exp(1j * beta * np.sin(2 * np.pi * fm * t))
    n0 = 1 / (10 ** (gamma_db / 10) * w)                 # γ = P/(N0·W), P = 1
    z = z + _ruido(n, 2 * (beta + 1) * w, n0, fs, rng)
    d = np.angle(z * np.conj(np.roll(z, 1)))           # periódica: sin fugas en la FFT
    return _snr_tono(d, fs, fm, w)


def _sim_am(m, gamma_db, rng, n=1 << 16):
    fs, w = FS_MC, W_MC
    fm = fs * round(w / fs * n) / n
    t = np.arange(n) / fs
    a = 1 / math.sqrt(1 + m * m / 2)                     # potencia total 1
    z = a * (1 + m * np.cos(2 * np.pi * fm * t)) * np.exp(0.7j)
    n0 = 1 / (10 ** (gamma_db / 10) * w)
    z = z + _ruido(n, 2 * w, n0, fs, rng)
    return _snr_tono(np.abs(z), fs, fm, w)


def _clics(beta_b, cnr_db, rng, n=1 << 21, reps=1):
    """Clics por segundo con portadora sin modular y ruido en una banda rectangular B."""
    tot = 0
    for _ in range(reps):
        z = 1 + _ruido(n, beta_b, 1 / (10 ** (cnr_db / 10) * beta_b), FS_MC, rng)
        lv = np.unwrap(np.angle(z)) / (2 * np.pi)
        cerca = np.flatnonzero(np.abs(lv - np.round(lv)) < 0.25)   # sin contar las idas y vueltas
        tot += np.count_nonzero(np.diff(np.round(lv[cerca])))
    return tot / (reps * n / FS_MC)


def montecarlo():
    if MC.is_file():
        return json.loads(MC.read_text(encoding="utf-8"))
    rng = np.random.default_rng(40)
    gam = list(range(4, 46, 2))
    r = {"gamma_db": gam,
         "fm2": [_sim_fm(2, g, rng) for g in gam],
         "fm5": [_sim_fm(5, g, rng) for g in gam],
         "am1": [_sim_am(1.0, g, rng) for g in gam]}
    b = 180e3
    cnr = [0, 2, 4, 6, 7, 8, 9]
    r["clics_cnr_db"] = cnr
    r["clics_b_hz"] = b
    r["clics"] = [_clics(b, c, rng, reps=1 if c < 7 else 3) for c in cnr]
    MC.write_text(json.dumps(r, indent=0) + "\n", encoding="utf-8")
    return r


def constante_clics(mc=None):
    """c en N = c·B·erfc(√ρ), ajustada a los clics simulados entre 6 y 9 dB."""
    mc = mc or montecarlo()
    cs = [n / (mc["clics_b_hz"] * special.erfc(math.sqrt(10 ** (c / 10))))
          for c, n in zip(mc["clics_cnr_db"], mc["clics"]) if c >= 6]
    return float(np.mean(cs))


def umbral(mc, curva, beta):
    """Primer γ en que la simulación queda a menos de 1 dB de la recta 3β²·Px·γ."""
    for g, s in zip(mc["gamma_db"], mc[curva]):
        if abs(s - (g + 10 * math.log10(ganancia_fm(beta)))) < 1:
            return g
    return None


# ---------------------------------------------------------------- receptor de FM comercial completo
FS_RF, DEC1, DEC2 = 2_400_000, 10, 5                 # 2,4 MS/s → 240 kS/s → 48 kS/s
F_EMISORA, F_VECINA = 400e3, -600e3                  # desplazamientos en la banda IQ capturada
DESV = 75e3


def _preenfasis(x, fs=FM.FS, alfa=FM.ALFA):
    """Inversa exacta del deénfasis de 45b: x[n] = (y[n] - p·y[n-1])/(1 - p)."""
    p = 1 - alfa / 65536
    return signal.lfilter([1 / (1 - p), -p / (1 - p)], [1], x)


def programa(fs, dur):
    """Canal izquierdo (L): un acorde La-Do#-Mi con envolvente; derecho (R): un tono de 1,5 kHz a ráfagas."""
    t = np.arange(int(fs * dur)) / fs
    env = 0.5 * (1 - np.cos(2 * np.pi * 4 * t))
    izq = env * sum(np.sin(2 * np.pi * f * t) for f in (440.0, 554.37, 659.26)) / 3
    der = (np.sin(2 * np.pi * 1500 * t) * (np.sin(2 * np.pi * 6 * t) > 0)) * 0.8
    return t, izq, der


def multiplex(izq, der, fs, enfasis=True):
    """Señal múltiplex estéreo de la Rec. UIT-R BS.450: M, S en 38 kHz y piloto de 19 kHz."""
    t = np.arange(len(izq)) / fs
    pre = _preenfasis if enfasis else (lambda x, fs: x)
    m = pre((izq + der) / 2, fs)
    s = pre((izq - der) / 2, fs)
    return 0.45 * m + 0.45 * s * np.sin(2 * np.pi * 38e3 * t) + 0.09 * np.sin(2 * np.pi * 19e3 * t)


@functools.lru_cache(maxsize=None)
def receptor(dur=0.25, cnr_db=20.0, enfasis=True):
    rng = np.random.default_rng(40)
    fsb = FM.FS
    t, izq, der = programa(fsb, dur)
    mpx = multiplex(izq, der, fsb, enfasis)
    pico = float(np.max(np.abs(mpx)))
    mpx_rf = signal.resample_poly(mpx / pico, DEC1, 1)                # a 2,4 MS/s
    n = len(mpx_rf)
    tr = np.arange(n) / FS_RF
    fase = 2 * np.pi * np.cumsum(DESV * mpx_rf) / FS_RF
    iq = np.exp(1j * (2 * np.pi * F_EMISORA * tr + fase))
    # otra emisora 1 MHz más abajo, 6 dB más fuerte: tono de 2 kHz con 50 kHz de desviación
    iq += 2 * np.exp(1j * (2 * np.pi * F_VECINA * tr + 50e3 / 2e3 * np.sin(2 * np.pi * 2e3 * tr)))
    ruido = _ruido(n, 200e3, 1 / (10 ** (cnr_db / 10) * 200e3), FS_RF, rng)   # CNR en 200 kHz
    iq += ruido * np.exp(2j * np.pi * F_EMISORA * tr)                    # alrededor de la emisora
    # DDC (capítulo 44): mezcla con el NCO, filtro y diezmado por 10
    base = iq * np.exp(-2j * np.pi * F_EMISORA * tr)
    h = signal.firwin(161, 110e3, fs=FS_RF)
    bb = signal.lfilter(h, 1, base)[::DEC1]
    esc = 0.6 * (1 << 15) / np.sqrt(np.mean(np.abs(bb) ** 2))
    muestras = [(int(round(v.real * esc)), int(round(v.imag * esc))) for v in bb]
    sal = FM.fm(muestras, alfa=FM.ALFA if enfasis else 1 << 16)       # 45b, bit a bit
    frec = np.array([s[0] for s in sal], float) * fsb / 65536          # Hz
    aud = np.array([s[1] for s in sal], float) * fsb / 65536
    # audio monofónico: filtro de 15 kHz; el retardo (entero, a 240 kS/s) se busca por correlación
    h2 = signal.firwin(255, 15e3, fs=fsb)
    af = signal.lfilter(h2, 1, aud)
    rf = signal.lfilter(h2, 1, (izq + der) / 2)
    ini, fin = 4000, len(af) - 4000
    RF = np.fft.rfft(rf)
    w = 2 * np.pi * np.fft.rfftfreq(len(rf))

    def retrasa(k):                                   # retardo fraccionario, por la FFT
        return np.fft.irfft(RF * np.exp(-1j * w * k), len(rf))

    def error(k):
        y, x = af[ini:fin], retrasa(k)[ini:fin]
        g = np.dot(y, x) / np.dot(x, x)
        return np.sum((y - g * x) ** 2) / np.sum((g * x) ** 2), g
    ret = min(np.arange(0, 30, 0.5), key=lambda k: error(k)[0])
    e, g = error(ret)
    snr = -10 * math.log10(e)
    mono = af[::DEC2]
    ref = g * retrasa(ret)[::DEC2]
    ini //= DEC2
    if cnr_db == 20.0 and enfasis:
        _wav(EVID / "45-fm-audio.wav", mono[ini:] / (1.1 * np.max(np.abs(mono[ini:]))), fsb // DEC2)
    return {"t": t, "izq": izq, "der": der, "mpx": mpx / pico, "iq": iq, "frec": frec, "audio": aud,
            "mono": mono, "ref": ref, "retardo": ret, "ganancia": float(g), "snr": snr, "fs_audio": fsb // DEC2,
            "muestras": len(muestras), "dur": dur}


def _wav(ruta, x, fs):
    v = np.clip(np.round(x * 32767), -32768, 32767).astype("<i2")
    with wave.open(str(ruta), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(fs)
        f.writeframes(v.tobytes())


# ---------------------------------------------------------------- evidencia del banco
def evidencia(nombre):
    return json.loads((EVID / f"{nombre}.json").read_text(encoding="utf-8"))


def cifras():
    r = {}
    # envolvente
    for clave, (a, b) in zip(("qq", "m2", "m38"), APROX.values()):
        lo, hi = error_aprox(a, b)
        r[f"env_{clave}_max"] = "+" + pc(hi)
        r[f"env_{clave}_min"] = pc(lo)
        rz, k = rizado_db(a, b)
        r[f"rizado_{clave}"] = db(rz)
        r[f"rizado_k_{clave}"] = str(k)
    _, rc = error_cordic()
    r["env_cordic_max"] = coma(100 * float(np.max(np.abs(rc - 1))), 3) + " %"
    r["ganancia_cordic"] = coma(CV.ganancia(), 4)
    r["dc_corte"] = coma(-math.log(1 - 2.0 ** -AM.K) * 48000 / (2 * math.pi), 2) + " Hz"
    r["eta_m1"] = coma(eta(1.0), 3)
    r["eta_m1_db"] = db(10 * math.log10(eta(1.0)))
    r["eta_m05"] = coma(eta(0.5), 3)
    r["eta_m05_db"] = db(10 * math.log10(eta(0.5)))
    # FM y Carson
    r["beta_radio"] = coma(DESV / 15e3, 0)
    r["carson_mono"] = khz(2 * (DESV + 15e3))
    r["carson_estereo"] = khz(2 * (DESV + 53e3))
    for b in (1, 2, 5):
        r[f"carson_frac_{b}"] = pc(fraccion_carson(b), 1)
    r["j0_2405"] = coma(float(special.jn_zeros(0, 1)[0]), 3)
    for b in (2, 5):
        r[f"gan_fm_{b}"] = db(10 * math.log10(ganancia_fm(b)))
        r[f"gan_cnr_{b}"] = db(10 * math.log10(ganancia_cnr(b)))
    r["ventaja_fm5_am"] = db(10 * math.log10(ganancia_fm(5) / eta(1.0)))
    # discriminador
    r["lsb_hz"] = coma(FM.FS / 65536, 2) + " Hz"
    r["desv_lsb"] = coma(round(DESV / FM.FS * 65536))
    r["fs_medio"] = khz(FM.FS / 2)
    r["margen_khz"] = khz(FM.FS / 2 - DESV)
    r["caida_50k"] = db(20 * math.log10(DESV / 50e3))
    dphi = 2 * math.pi * DESV / FM.FS
    r["dphi_75"] = coma(dphi, 2) + " rad"
    r["prod_err_75"] = pc(1 - math.sin(dphi) / dphi)
    for f in (5e3, 20e3):
        dp = 2 * math.pi * f / FM.FS
        r[f"prod_err_{int(f / 1e3)}"] = pc(1 - math.sin(dp) / dp, 2)
    fr, at, pr = error_discriminadores()
    ok = np.abs(fr) <= 110e3
    r["atan_err_hz"] = coma(float(np.max(np.abs(at - fr)[ok])), 1) + " Hz"
    r["atan_err_lsb"] = coma(float(np.max(np.abs(at - fr)[ok])) / (FM.FS / 65536), 2)
    # deénfasis
    r["f1"] = coma(F1 / 1e3, 2) + " kHz"
    r["alfa"] = coma(FM.ALFA)
    r["alfa_real"] = coma(FM.ALFA / 65536, 5)
    r["tau_digital"] = coma(tau_digital() * 1e6, 3) + " µs"
    r["deenf_15k"] = db(20 * math.log10(abs(h_deenfasis(15e3))))
    r["deenf_err_15k"] = db(20 * math.log10(abs(h_deenfasis_digital(15e3)) / abs(h_deenfasis(15e3))), 2)
    r["mejora_deenf"] = db(10 * math.log10(mejora_deenfasis()))
    r["mejora_deenf_75"] = db(10 * math.log10(mejora_deenfasis(f1=1 / (2 * math.pi * 75e-6))))
    # SSB
    r["irr_1_1"] = db(irr_db(1.01, 1.0))
    r["irr_01_01"] = db(irr_db(1.001, 0.1))
    r["irr_5_3"] = db(irr_db(1.05, 3.0))
    # Monte Carlo
    mc = montecarlo()
    r["umbral_fm5"] = coma(umbral(mc, "fm5", 5)) + " dB"
    r["umbral_fm2"] = coma(umbral(mc, "fm2", 2)) + " dB"
    r["umbral_cnr5"] = db(umbral(mc, "fm5", 5) - 10 * math.log10(2 * 6))
    r["umbral_cnr2"] = db(umbral(mc, "fm2", 2) - 10 * math.log10(2 * 3))
    i30 = mc["gamma_db"].index(30)
    r["sim_fm5_30"] = db(mc["fm5"][i30])
    r["teo_fm5_30"] = db(30 + 10 * math.log10(ganancia_fm(5)))
    r["sim_am_30"] = db(mc["am1"][i30])
    r["teo_am_30"] = db(30 + 10 * math.log10(eta(1.0)))
    c = constante_clics(mc)
    r["c_clics"] = coma(c, 3)
    r["c_rice"] = coma(1 / (2 * math.sqrt(3)), 3)
    k8 = mc["clics_cnr_db"].index(8)
    r["clics_8"] = coma(mc["clics"][k8], 1)
    k6 = mc["clics_cnr_db"].index(6)
    r["clics_6"] = coma(mc["clics"][k6], 0)
    r["p_rayleigh_10"] = coma(math.exp(-10), 6)
    r["p_rayleigh_10_e"] = coma(math.exp(-10) * 1e5, 1) + "·10⁻⁵"
    # ejercicios
    th = np.linspace(0, np.pi / 4, 20001)
    bet = np.linspace(0.2, 0.6, 4001)
    peor = [max(math.sqrt(1 + b * b) - 1, 1 - min(1, (1 + b) / math.sqrt(2))) for b in bet]
    k = int(np.argmin(peor))
    r["ej1_beta"] = coma(float(bet[k]), 3)
    r["ej1_err"] = pc(peor[k], 2)
    lo, hi = error_aprox(15 / 16, 15 / 32)
    r["ej1_1516_lo"], r["ej1_1516_hi"] = pc(lo, 2), pc(hi, 2)
    r["ej5_fase"] = coma(math.degrees(2 / math.sqrt(1e4)), 2) + "°"
    e6 = eta(0.8)
    r["ej6_eta"] = coma(e6, 3)
    r["ej6_eta_db"] = db(10 * math.log10(e6))
    r["ej6_snr"] = db(40 + 10 * math.log10(e6))
    r["ej6_rizado"] = coma(8 * 50) + " Hz"
    r["ej7_beta"] = coma(2.5 / 3, 2)
    r["ej7_b"] = khz(2 * (2.5e3 + 3e3), 0)
    for f in (5e3, 20e3):
        r[f"dphi_{int(f / 1e3)}"] = coma(2 * math.pi * f / FM.FS, 3) + " rad"
    from scipy.optimize import brentq
    x = brentq(lambda u: 1 - math.sin(u) / u - 0.01, 0.01, 1)
    r["ej8_dphi"] = coma(x, 3) + " rad"
    r["ej8_fs"] = coma(2 * math.pi * DESV / x / 1e6, 2) + " MS/s"
    r["ej8_factor"] = coma(2 * math.pi * DESV / x / FM.FS, 1)
    for c in (6.0, 10.0, 14.0):
        r[f"ej11_snr_{int(c)}"] = db(receptor(cnr_db=c)["snr"])
    r["ej11_sin"] = db(receptor(enfasis=False)["snr"])
    r["ej11_dif"] = db(receptor()["snr"] - receptor(enfasis=False)["snr"])
    for d, nom in (("45-e10-fm-producto", "e10"), ("45-e9-am-tres-octavos", "e9")):
        f = EVID / f"{d}.json"
        if f.is_file():
            ev = json.loads(f.read_text(encoding="utf-8")).get("sintesis", {}).get("ecp5", {})
            if ev:
                r[f"lut_{nom}_ecp5"] = coma(ev["recursos"]["lut"])
                r[f"dsp_{nom}_ecp5"] = coma(ev["recursos"]["dsp"])
                r[f"fmax_{nom}_ecp5"] = coma(ev["fmax_mhz"], 1) + " MHz"
    # receptor completo
    rx = receptor()
    r["rx_snr"] = db(rx["snr"])
    r["rx_cnr"] = "20 dB"
    r["rx_snr_60"] = db(receptor(cnr_db=60.0)["snr"])
    r["rx_snr_8"] = db(receptor(cnr_db=8.0)["snr"])
    r["rx_muestras"] = coma(rx["muestras"])
    r["rx_retardo"] = coma(float(rx["retardo"]), 1)
    r["rx_dur"] = coma(rx["dur"], 2) + " s"
    r["fs_rf"] = coma(FS_RF / 1e6, 1) + " MS/s"
    r["fs_iq"] = coma(FM.FS / 1e3, 0) + " kS/s"
    r["fs_audio"] = coma(rx["fs_audio"] / 1e3, 0) + " kS/s"
    # banco
    lat = {"45a-am": AM.latencia(), "45b-fm": FM.latencia()}
    r["lat_am"], r["lat_fm"] = str(lat["45a-am"]), str(lat["45b-fm"])
    for d, nom in (("45a-am", "a"), ("45b-fm", "b")):
        ev = evidencia(d)["sintesis"]
        for fam in ("ice40", "ecp5"):
            if fam in ev:
                for rec in ("lut", "ff", "dsp", "acarreo"):
                    r[f"{rec}_{nom}_{fam}"] = coma(ev[fam]["recursos"][rec])
                if ev[fam].get("fmax_mhz"):
                    r[f"fmax_{nom}_{fam}"] = coma(ev[fam]["fmax_mhz"], 1) + " MHz"
        for fam in ("xilinx", "intel", "gowin", "gatemate", "efinix", "nexus"):
            if fam in ev:
                for rec in ("lut", "dsp"):
                    r[f"{rec}_{nom}_{fam}"] = coma(ev[fam]["recursos"][rec])
        k = ev.get("kria", {})
        if k:
            r[f"lut_{nom}_kria"] = coma(k["recursos"]["lut"])
            r[f"dsp_{nom}_kria"] = coma(k["recursos"]["dsp"])
            r[f"wns_{nom}_kria"] = coma(k["wns_ns"], 2) + " ns"
            r[f"objetivo_{nom}_kria"] = coma(k["objetivo_mhz"]) + " MHz"
    cv = evidencia("43-e10-cordic-vector")["sintesis"]["ecp5"]["recursos"]
    r["lut_cordic_ecp5"] = coma(cv["lut"])
    r["ff_cordic_ecp5"] = coma(cv["ff"])
    r["ciclos_por_muestra"] = coma(int(100e6 // FM.FS))
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False, indent=0)
