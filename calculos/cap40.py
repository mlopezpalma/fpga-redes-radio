"""Cifras del capítulo 40 (Sensores para robots): {=cap40.clave}.

Datos de las hojas de datos (consultadas el 2026-12-19):
  MPU-6050: PS-MPU-6000A-00 rev. 3.4 (2013), § 6.1 y 6.2: 131 LSB/(°/s) a ±250 °/s, ruido del giróscopo
            0,005 °/s/√Hz, ZRO inicial ±20 °/s, acelerómetro 16 384 LSB/g y 400 µg/√Hz.
  ICM-42688-P: DS-000347 rev. 1.6 (2021), tablas 1 y 2: 0,0028 °/s/√Hz, ZRO ±0,5 °/s, 70 µg/√Hz (eje Z).
  HC-SR04 (ElecFreaks): 40 kHz, 2–400 cm, disparo de 10 µs, «µs/58 = cm», 15°.
  Sonido: c = 331·√(1 + T/273) m/s (OpenStax, University Physics I, ec. 17.7).
  RPLIDAR A1M8 (Slamtec, rev. 2.1, 2018): triangulación, 0,15–12 m, 8000 muestras/s, <1 % de la distancia.
Supuesto (no viene en las hojas de datos, se mide en la placa): paseo aleatorio del sesgo K_RRW.

El resto sale de los modelos de hdl/40a-complementario y hdl/40b-kalman, de la evidencia del banco o de NumPy.
Uso: python calculos/cap40.py  → imprime un JSON {clave: "texto con coma decimal"}.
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
    spec = importlib.util.spec_from_file_location("m_" + ruta.replace("-", "_").replace("/", "_"),
                                                  REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


COMP = _modelo("hdl/40a-complementario")
KAL = _modelo("hdl/40b-kalman")
ULTRA = _modelo("soluciones/40-e10-ultrasonidos")

# ---------------------------------------------------------------- datos de los sensores
FS_HZ, T = 100, 0.01                 # muestras por segundo del robot de equilibrio
SENS = 131                           # LSB por °/s (±250 °/s)
PASOS_GRADO = SENS / T               # 1 paso = 1 LSB durante una muestra = 1/13 100 °
IMU = {"mpu": {"nombre": "MPU-6050", "N": 0.005, "Na": 400e-6, "zro": 20.0},
       "icm": {"nombre": "ICM-42688-P", "N": 0.0028, "Na": 70e-6, "zro": 0.5}}
K_RRW = math.sqrt(KAL.Q11 / 2 ** KAL.FP) / SENS / math.sqrt(T)   # °/s/√s, el supuesto de Q11


def sigma_g(N):
    """Desviación del giróscopo por muestra (°/s): con el filtro interno a ≈ fs, cada muestra lleva el ruido de
    una banda de fs hercios, N·√fs (con el MPU-6050 a 100 Hz, los 0,05 °/s rms de la hoja de datos)."""
    return N * math.sqrt(FS_HZ)


def sigma_ta(Na):
    """Desviación del ángulo del acelerómetro por muestra (°), con ángulo pequeño: σ_a/g."""
    return math.degrees(Na * math.sqrt(FS_HZ))


def c_sonido(t):
    return 331 * math.sqrt(1 + t / 273)


# ---------------------------------------------------------------- IMU simulada y varianza de Allan
def giroscopo(n, N, K=K_RRW, semilla=35, fs=FS_HZ):
    """Lectura en reposo (°/s): ruido blanco de densidad N y sesgo con paseo aleatorio K."""
    rng = np.random.default_rng(semilla)
    blanco = rng.normal(0, N * math.sqrt(fs), n)
    sesgo = np.cumsum(rng.normal(0, K / math.sqrt(fs), n))
    return blanco + sesgo


def allan(y, fs, taus):
    """Desviación de Allan con solape: σ²(τ) = ½⟨(ȳ_{k+m} − ȳ_k)²⟩, con ȳ medias de m muestras."""
    c = np.concatenate(([0.0], np.cumsum(y)))
    out = []
    for tau in taus:
        m = int(round(tau * fs))
        if m < 1 or 2 * m >= len(y):
            out.append(np.nan)
            continue
        medias = (c[m:] - c[:-m]) / m
        d = medias[m:] - medias[:-m]
        out.append(math.sqrt(0.5 * np.mean(d * d)))
    return np.array(out)


def allan_teo(taus, N, K=K_RRW):
    taus = np.asarray(taus, float)
    return np.sqrt(N ** 2 / taus + K ** 2 * taus / 3)


# ---------------------------------------------------------------- filtro complementario
def var_comp(alfa, sa, sg):
    """Varianza exacta del error del complementario discreto (°²): acelerómetro filtrado + giróscopo integrado."""
    return sa ** 2 * (1 - alfa) / (1 + alfa) + alfa ** 2 * (sg * T) ** 2 / (1 - alfa ** 2)


def var_comp_aprox(tau, sa, sg):
    return sa ** 2 * T / (2 * tau) + sg ** 2 * T * tau / 2


def tau_optimo(sa, sg):
    return sa / sg


def datos_balanceo(n, imu="mpu", semilla=35, sesgo=300.0, escalon_sesgo=None, golpes=()):
    """(w, z, verdad) en pasos, como el estímulo de 40b pero con cualquier IMU y un escalón de sesgo opcional
    (n0, nuevo sesgo en LSB), el efecto de un cambio de temperatura."""
    p = IMU[imu]
    rng = np.random.default_rng(semilla)
    k = np.arange(n)
    vel = 20 * 2 * math.pi * 0.5 * np.cos(2 * math.pi * 0.5 * k / FS_HZ) + 5.0
    ang = np.cumsum(vel) / FS_HZ
    b = np.full(n, sesgo)
    if escalon_sesgo:
        b[escalon_sesgo[0]:] = escalon_sesgo[1]
    w = np.clip(np.round(vel * SENS + b + rng.normal(0, sigma_g(p["N"]) * SENS, n)), -32768, 32767)
    z = np.round(ang * PASOS_GRADO + rng.normal(0, sigma_ta(p["Na"]) * PASOS_GRADO, n))
    for g in golpes:
        z[g] += 30 * PASOS_GRADO
    return w.astype(np.int64), z.astype(np.int64), ang * PASOS_GRADO


def corre_comp(w, z, k=COMP.K, b0=0, redondear=True, fs=COMP.FS):
    m = COMP.Complementario(k=k, fs=fs, redondear=redondear)
    return np.array([m.paso(int(a), int(b), b0) for a, b in zip(w, z)])


def corre_kalman(w, z, **kw):
    m = KAL.Kalman(**kw)
    th, b, an, k0, k1, p = [], [], [], [], [], []
    for a, c in zip(w, z):
        t_, b_, an_, k0_ = m.paso(int(a), int(c))
        th.append(t_); b.append(b_ / 2 ** 16); an.append(an_); k0.append(k0_ / 2 ** KAL.KB)
        k1.append(m.k1 / 2 ** (KAL.KB + KAL.SK)); p.append((m.p00, m.p01, m.p11))
    return {"th": np.array(th), "b": np.array(b), "anom": np.array(an), "k0": np.array(k0),
            "k1": np.array(k1), "p": np.array(p, dtype=float) / 2 ** m.fp}


FPS = (0, 4, 8, 16)


def t_asentado(b, valor, tol=5):
    """Segundos hasta que la estimación del sesgo entra para siempre en ±tol LSB de su valor."""
    fuera = np.where(np.abs(np.asarray(b) - valor) > tol)[0]
    return (fuera[-1] + 1) * T if len(fuera) else 0.0


def kalman_fp(fp, n=12000, semilla=3):
    """Kalman de 40b con FP bits fraccionarios en P y un escalón de sesgo de 300 a 400 LSB a los 60 s."""
    w, z, v = datos_balanceo(n, semilla=semilla, escalon_sesgo=(6000, 400.0))
    q11 = round(KAL.Q11 / 2 ** KAL.FP * 2 ** fp)
    r = corre_kalman(w, z, q11=q11, fp=fp)
    r["verdad"] = v
    return r


# ---------------------------------------------------------------- Kalman de un estado (paseo aleatorio)
def kalman1d(q, r, p0, n):
    p, ks, ps = p0, [], []
    for _ in range(n):
        pm = p + q
        k = pm / (pm + r)
        p = (1 - k) * pm
        ks.append(k); ps.append(pm)
    return np.array(ks), np.array(ps)


def p_estacionaria(q, r):
    return q / 2 + math.sqrt(q * q / 4 + q * r)


# ---------------------------------------------------------------- anomalías
def prob_falsa(gamma):
    return math.erfc(math.sqrt(gamma / 2))


# ---------------------------------------------------------------- formato y evidencia
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def cien(v, dec=1):
    """Notación científica corta: 3,1·10⁻⁴."""
    e = int(math.floor(math.log10(abs(v))))
    sup = str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹")
    return f"{coma(v / 10 ** e, dec)}·10{str(e).translate(sup)}"


def evidencia(nombre):
    p = REPO / "evidencia" / f"{nombre}.json"
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}


def latencia_traza():
    t = json.loads((REPO / "evidencia" / "trazas" / "40b-kalman-muestra.json").read_text(encoding="utf-8"))
    ve, vs = t["datos"]["val_ent"], t["datos"]["val_sal"]
    i0 = ve.index(1)
    return vs.index(1, i0) - i0


def cifras():
    r = {}
    mpu, icm = IMU["mpu"], IMU["icm"]
    # ultrasonidos
    for t in (0, 20, 35):
        r[f"c_{t}"] = coma(c_sonido(t), 1) + " m/s"
    r["c_hoja"] = coma(2 / 58 * 1e4, 1) + " m/s"           # «µs/58 = cm» ⇒ c = 2 cm / 58 µs
    r["err_temp"] = coma(100 * (c_sonido(35) / c_sonido(0) - 1), 1) + " %"
    r["err_temp_mm"] = coma(1000 * (c_sonido(35) / c_sonido(0) - 1), 0) + " mm"
    r["res_27"] = coma(c_sonido(20) / (2 * 27e6) * 1e6, 2) + " µm"
    r["lambda_40k"] = coma(c_sonido(20) / 40e3 * 1000, 1) + " mm"
    r["t_4m"] = coma(2 * 4 / c_sonido(20) * 1000, 1) + " ms"
    r["eco_1m"] = coma(2 * 1 / c_sonido(20) * 1e6, 0) + " µs"
    r["ultra_m"] = coma(ULTRA.M)
    t_eco = 5832e-6                                       # el eco del ejercicio 5
    r["ej5_d20"] = coma(c_sonido(20) * t_eco / 2 * 1000, 0) + " mm"
    r["ej5_d0"] = coma(c_sonido(0) * t_eco / 2 * 1000, 0) + " mm"
    r["ej5_dif"] = coma((c_sonido(20) - c_sonido(0)) * t_eco / 2 * 1000, 0) + " mm"
    r["ej5_n"] = coma(int(round(t_eco * 27e6)))
    r["ej5_mm"] = coma(ULTRA.distancia(int(round(t_eco * 27e6)))) + " mm"
    # LIDAR
    r["tof_1ns"] = coma(3e8 * 1e-9 / 2 * 100, 0) + " cm"
    r["tof_1mm"] = coma(2 * 1e-3 / 3e8 * 1e12, 2) + " ps"
    f, b, px = 3e-3, 25e-3, 5e-6                            # el ejemplo de triangulación del texto
    for d in (0.5, 2, 6):
        r[f"tri_{str(d).replace('.', '_')}"] = coma(d * d / (f * b) * px * 1000, 1) + " mm"
    r["tri_x_2"] = coma(f * b / 2 * 1e6, 1) + " µm"
    # IMU
    for k, p in IMU.items():
        r[f"sg_{k}"] = coma(sigma_g(p["N"]), 3) + " °/s"
        r[f"sta_{k}"] = coma(sigma_ta(p["Na"]), 3) + "°"
        r[f"arw60_{k}"] = coma(p["N"] * math.sqrt(60), 3) + "°"
        r[f"arwh_{k}"] = coma(p["N"] * 60, 2) + " °/√h"
        r[f"deriva60_{k}"] = coma(p["zro"] * 60, 0) + "°"
        ta = tau_optimo(sigma_ta(p["Na"]), sigma_g(p["N"]))
        r[f"tau_{k}"] = coma(ta, 2) + " s"
        r[f"smin_{k}"] = coma(math.sqrt(var_comp_aprox(ta, sigma_ta(p["Na"]), sigma_g(p["N"]))), 3) + "°"
        r[f"kopt_{k}"] = coma(math.log2(ta / T + 1), 1)
        r[f"btau_{k}"] = coma(p["zro"] * ta, 1) + "°"
    r["pasos_grado"] = coma(int(PASOS_GRADO))
    r["krrw"] = cien(K_RRW, 1) + " °/s/√s"
    r["sg_mpu_lsb"] = coma(sigma_g(mpu["N"]) * SENS, 2) + " LSB"
    r["q00_calc"] = coma((sigma_g(mpu["N"]) * SENS) ** 2, 1)
    r["r_calc"] = coma(int(round((sigma_ta(mpu["Na"]) * PASOS_GRADO) ** 2)))
    r["sta_mpu_pasos"] = coma(int(round(sigma_ta(mpu["Na"]) * PASOS_GRADO)))
    r["q00"], r["r"], r["q11"] = coma(KAL.Q00), coma(KAL.R), coma(KAL.Q11)
    r["q11_real"] = cien(KAL.Q11 / 2 ** KAL.FP, 2) + " pasos²"
    r["incl_01g"] = coma(math.degrees(math.atan(0.1)), 1) + "°"
    # complementario de 40a
    r["k_40a"] = coma(COMP.K)
    r["tau_40a"] = coma((2 ** COMP.K - 1) * T, 2) + " s"
    r["alfa_40a"] = coma(1 - 2 ** -COMP.K, 5)
    w, z, v = datos_balanceo(6000)
    th = corre_comp(w, z, b0=300)
    r["comp_err"] = coma(np.std(th[1500:] - v[1500:]) / PASOS_GRADO, 3) + "°"
    r["comp_teo"] = coma(math.sqrt(var_comp(1 - 2 ** -COMP.K, sigma_ta(mpu["Na"]), sigma_g(mpu["N"]))), 3) + "°"
    th0 = corre_comp(w, z, b0=0)
    r["comp_sesgo"] = coma(np.mean(th0[1500:] - v[1500:]) / PASOS_GRADO, 2) + "°"
    r["comp_sesgo_teo"] = coma(300 / SENS * (2 ** COMP.K - 1) * T, 2) + "°"
    # Kalman de un estado
    q1, r1 = (sigma_g(mpu["N"]) * T) ** 2, sigma_ta(mpu["Na"]) ** 2
    pinf = p_estacionaria(q1, r1)
    r["k1d_inf"] = cien(pinf / (pinf + r1), 2)
    r["k1d_aprox"] = cien(math.sqrt(q1 / r1), 2)
    r["k1d_tau"] = coma(T / math.sqrt(q1 / r1), 2) + " s"
    # Kalman de 40b con el estímulo del banco
    est, verdad = KAL.estimulo(2000, verdad=True)
    k = corre_kalman([a for a, _ in est], [b for _, b in est])
    r["kal_err"] = coma(np.std(k["th"][1000:] - np.array(verdad)[1000:]) / PASOS_GRADO, 4) + "°"
    r["kal_sesgo"] = coma(k["b"][-1], 2) + " LSB"
    r["kal_k0"] = cien(k["k0"][-1], 2)
    r["kal_k1"] = cien(abs(k["k1"][-1]), 2)
    r["kal_p00_bits"] = coma(math.log2(KAL.P0 * 2 ** KAL.FP), 1)
    w, z, v = datos_balanceo(6000)
    kk = corre_kalman(w, z)
    r["kal_err_6000"] = coma(np.std(kk["th"][1500:] - v[1500:]) / PASOS_GRADO, 4) + "°"
    r["kal_falsas"] = coma(int(kk["anom"].sum()))
    r["kal_tsesgo"] = coma(t_asentado(kk["b"], 300), 1) + " s"
    # cuantificación de la covarianza
    for fp in FPS:
        rr = kalman_fp(fp)
        r[f"fp{fp}_q11"] = coma(round(KAL.Q11 / 2 ** KAL.FP * 2 ** fp))
        r[f"fp{fp}_ruido"] = coma(float(np.std(rr["b"][-3000:] - 400)), 2) + " LSB"
        r[f"fp{fp}_anom"] = coma(int(rr["anom"][6000:].sum()))
        r[f"fp{fp}_p11"] = coma(float(np.median(rr["p"][-3000:, 2])), 2) + " LSB²"
        r[f"fp{fp}_err"] = coma(np.std(rr["th"][-3000:] - rr["verdad"][-3000:]) / PASOS_GRADO, 3) + "°"
    r0, r16 = kalman_fp(0), kalman_fp(16)
    r["kal_t_salto"] = coma(t_asentado(r16["b"][6000:], 400), 0) + " s"
    r["fp0_ratio_p11"] = coma(float(np.median(r0["p"][-3000:, 2]) / np.median(r16["p"][-3000:, 2])), 1)
    r["fp0_ratio_ruido"] = coma(float(np.std(r0["b"][-3000:] - 400) / np.std(r16["b"][-3000:] - 400)), 1)
    for k in (2, 8):
        r[f"ej9_k{k}"] = coma(math.log(100) / -math.log(1 - 2 ** -k), 0)
    r["bits_q11"] = coma(math.log2(KAL.Q11 / 2 ** KAL.FP), 0)
    r["nrej"] = coma(KAL.NREJ)
    r["rango_p"] = coma(math.log2(KAL.P0 * 2 ** KAL.FP / KAL.Q11), 1)
    # truncamiento en 40a sin bits fraccionarios
    rng = np.random.default_rng(8)                       # robot quieto, como la gráfica
    w = np.round(rng.normal(0, 6.55, 6000)).astype(int)
    z = np.round(5000 + rng.normal(0, 3000, 6000)).astype(int)
    for red, nom in ((False, "trunc"), (True, "red")):
        th = corre_comp(w, z, redondear=red, fs=0)
        r[f"sesgo_{nom}"] = coma(np.mean(th[3000:] - z[3000:]), 1) + " pasos"
    r["sesgo_trunc_teo"] = coma(-2 ** (COMP.K - 1)) + " pasos"
    # anomalías
    r["gamma"] = coma(KAL.GAMMA)
    r["pfa_9"] = cien(prob_falsa(9), 1)
    r["pfa_16"] = cien(prob_falsa(16), 1)
    r["pfa_16_n"] = coma(prob_falsa(16) * 3600 * FS_HZ, 0)
    # hardware: latencia y síntesis
    try:
        r["lat_kalman"] = coma(latencia_traza())
    except FileNotFoundError:
        r["lat_kalman"] = "?"
    for d, nom in (("40a-complementario", "a"), ("40b-kalman", "b")):
        s = evidencia(d).get("sintesis", {})
        for fam in ("ice40", "ecp5", "gowin", "xilinx", "intel", "efinix", "gatemate", "nexus"):
            if fam in s and "recursos" in s[fam]:
                for rec in ("lut", "ff", "dsp", "acarreo"):
                    r[f"{rec}_{nom}_{fam}"] = coma(int(s[fam]["recursos"][rec]))
                if s[fam].get("fmax_mhz"):
                    r[f"fmax_{nom}_{fam}"] = coma(s[fam]["fmax_mhz"], 1) + " MHz"
        k26 = s.get("kria", {})
        if "recursos" in k26:
            r[f"lut_{nom}_kria"] = coma(k26["recursos"]["lut"])
            r[f"dsp_{nom}_kria"] = coma(k26["recursos"]["dsp"])
            r[f"wns_{nom}_kria"] = coma(k26["wns_ns"], 2) + " ns"
            r[f"objetivo_{nom}_kria"] = coma(k26["objetivo_mhz"]) + " MHz"
    if "fmax_b_ecp5" in r:
        f_ecp5 = evidencia("40b-kalman")["sintesis"]["ecp5"]["fmax_mhz"]
        r["kal_muestras_ecp5"] = coma(f_ecp5 * 1e6 / max(1, latencia_traza()) / 1000, 0) + " kmuestras/s"
    return r


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
