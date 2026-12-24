"""Cifras del capítulo 38 (PWM, encoders y PID en coma fija): {=cap38.clave}.

Todo sale de aquí: de los modelos de hdl/38a-cuadratura, hdl/38b-pid (con la planta del motor, planta.py)
y hdl/38c-pwm, de las trazas y la evidencia del banco (evidencia/) o de NumPy y SciPy.
Las funciones las usan también figuras/38_graficas.py y figuras/38_figuras.py.

Uso: python calculos/cap38.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))


def _carga(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


ENC = _carga("hdl/38a-cuadratura/modelo.py", "modelo_38a")
PID = _carga("hdl/38b-pid/modelo.py", "modelo_38b")
PLANTA = _carga("hdl/38b-pid/planta.py", "planta_38b")
PWM = _carga("hdl/38c-pwm/modelo.py", "modelo_38c")
TUSTIN = _carga("soluciones/38-e10-pid-tustin/modelo.py", "modelo_33e10")

M = PLANTA.MOTOR
VBUS, NL, UMAX = PLANTA.VBUS, PLANTA.N_LINEAS, PLANTA.UMAX
T = 1e-3              # periodo de muestreo del lazo
FCLK = 27e6           # reloj de la Tang Nano 20K
TDEAD = 220e-9        # DRV8871, tiempo muerto típico (hoja SLVSCY9B)
TMIN_ENC = 421e-9     # IE3-1024, separación mínima entre flancos
FMAX_ENC = 430e3      # IE3-1024, frecuencia máxima de salida
N0_HOJA = 7870        # 2342S024CR, velocidad en vacío (min⁻¹)


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def traza(nombre):
    return json.loads((REPO / "evidencia" / "trazas" / f"{nombre}.json").read_text(encoding="utf-8"))


# ---------------------------------------------------------------- PWM
def ck_pwm(k, D):
    """Coeficiente de Fourier del PWM centrado de amplitud 1 y ciclo D (real)."""
    k = np.asarray(k, dtype=float)
    return np.where(k == 0, D, np.sin(np.pi * k * D) / (np.pi * np.where(k == 0, 1, k)))


def espectro_modelo(per, c, tm=0, periodos=64):
    """|c_k| medidos en la FFT de la salida `alto` del modelo de 38c (entradas fijas, régimen)."""
    alto, _, _ = PWM.onda(per, c, tm, 2 * per * (periodos + 2))
    x = np.array(alto[4 * per:], dtype=float)[: 2 * per * periodos]
    X = np.abs(np.fft.rfft(x)) / len(x)
    k = np.arange(0, 25)
    return k, np.r_[X[0], 2 * X[periodos * k[1:]] / 2]   # |c_k| de un lado (k ≥ 1: mitad del pico de dos lados)


def rizado(D, f, V=VBUS, R=M["R"], L=M["L"]):
    """Rizado pico a pico exacto de la corriente en un RL con PWM 0/V de frecuencia f y ciclo D."""
    tau, Tp = L / R, 1.0 / f
    D = np.asarray(D, dtype=float)
    return V / R * (1 - np.exp(-D * Tp / tau)) * (1 - np.exp(-(1 - D) * Tp / tau)) / (1 - np.exp(-Tp / tau))


def rizado_lineal(D, f, V=VBUS, L=M["L"]):
    return V * np.asarray(D) * (1 - np.asarray(D)) / (L * f)


# ---------------------------------------------------------------- velocidad
def err_m(rpm, N=NL, T=T):
    r = 4 * N * np.asarray(rpm) / 60.0           # flancos por segundo
    return 1.0 / (r * T)


def err_t(rpm, N=NL, fc=FCLK):
    fl = N * np.asarray(rpm) / 60.0              # líneas por segundo
    return fl / fc


def rpm_cruce(N=NL, T=T, fc=FCLK):
    """Velocidad a la que los dos métodos tienen el mismo error relativo."""
    return 60.0 * math.sqrt(fc / (4 * T)) / N


def medida_modelo(rpm, N=64, fc=2e6, Tm=2e-3, muestras=4, semilla=33):
    """Error relativo máximo de vel y per del modelo de 38a a una velocidad (encoder ideal)."""
    rng = np.random.default_rng(semilla)
    m = ENC.Cuadratura()
    w = 2 * math.pi * rpm / 60.0 / fc             # rad por ciclo
    th = rng.uniform(0, 2 * math.pi)
    cada = int(round(Tm * fc))
    vels, pers, cambios, ultimo = [], [], 0, None
    for k in range((muestras + 1) * cada):
        th += w
        a, b = ENC.encoder(th, N)
        s = m.paso(a, b, int(k % cada == cada - 1), int(k < 2))
        if s["per"] != ultimo:
            cambios, ultimo = cambios + 1, s["per"]
        if s["val"] and k > cada:
            vels.append(s["vel"])
        if s["val"] and cambios >= 3:            # per ya mide entre dos subidas de A
            pers.append(s["per"])
    ideal_v = 4 * N * rpm / 60.0 * Tm
    ideal_p = fc / (N * rpm / 60.0)
    ev = max(abs(v - ideal_v) for v in vels) / ideal_v
    ep = max(abs(p - ideal_p) for p in pers) / ideal_p
    return ev, ep


# ---------------------------------------------------------------- motor
def tiempos():
    tau_e = M["L"] / M["R"]
    tau_m = M["R"] * M["J"] / M["k"] ** 2
    return tau_e, tau_m


def escalon_motor(t, V=VBUS, carga=1.0):
    """ω(t) e i(t) del modelo de segundo orden (sin rozamiento) ante un escalón V; y ω del de primer orden."""
    Ad, Bd = PLANTA.matrices(M["R"], M["L"], M["k"], M["J"] * carga, t[1] - t[0])
    x, w, i = np.zeros(3), [], []
    for _ in t:
        w.append(x[1])
        i.append(x[0])
        x = Ad @ x + Bd @ np.array([V, 0.0])
    tau_m = M["R"] * M["J"] * carga / M["k"] ** 2
    w1 = V / M["k"] * (1 - np.exp(-t / tau_m))
    return np.array(w), np.array(i), w1


def polos_s(carga=1.0):
    R, L, k, J = M["R"], M["L"], M["k"], M["J"] * carga
    return np.roots([L * J, R * J, k * k])


# ---------------------------------------------------------------- lazo discreto
def plano_z(T=T, carga=1.0):
    a, b, K, tau = PLANTA.lineal(T, carga)
    return a, b, K, tau


def polos_pi(Kp, KiT, T=T, medida="ideal", carga=1.0):
    """Polos del lazo con PI. medida 'ideal': velocidad muestreada (b/(z−a));
    'M': cuenta de flancos en el intervalo (media de ω), que añade un retardo."""
    a, b, K, tau = plano_z(T, carga)
    if medida == "ideal":
        if KiT == 0:                             # P solo: un polo en a − b·Kp
            return np.array([a - b * Kp])
        # z² + (b(Kp+KiT) − 1 − a) z + (a − b Kp)
        return np.roots([1.0, b * (Kp + KiT) - 1 - a, a - b * Kp])
    # estado (ω, med, I): ω y med en flancos/muestra
    g = tau / T * (1 - a)                        # med[k+1] = g·ω[k] + K(1−g)·u[k]
    if KiT == 0:                                 # P solo: sin el estado del integrador
        return np.linalg.eigvals(np.array([[a, -(1 - a) * K * Kp], [g, -K * (1 - g) * Kp]]))
    # u[k] = Kp e + I[k], I[k] = I[k−1] + KiT e,  e = −med[k]  (consigna nula)
    # I[k] = I[k-1] − KiT med[k];  u[k] = −(Kp+KiT) med[k] + I[k−1]
    A = np.array([[a, -(1 - a) * K * (Kp + KiT), (1 - a) * K],
                  [g, -K * (1 - g) * (Kp + KiT), K * (1 - g)],
                  [0.0, -KiT, 1.0]])
    return np.linalg.eigvals(A)


def estable(Kp, KiT, **kw):
    return np.max(np.abs(polos_pi(Kp, KiT, **kw))) < 1


def kp_max(T=T, medida="ideal"):
    if medida == "ideal":
        a, b, _, _ = plano_z(T)
        return (1 + a) / b
    lo, hi = 0.0, 200.0
    for _ in range(60):
        mid = (lo + hi) / 2
        lo, hi = (mid, hi) if estable(mid, 0.0, T=T, medida="M") else (lo, mid)
    return lo


def region(T=T, medida="ideal", n=161):
    """Malla de estabilidad en (Kp, KiT)."""
    km = kp_max(T, "ideal")
    kps = np.linspace(-0.3 * km, 1.1 * km, n)
    kis = np.linspace(0.0, 2.2 * km, n)
    Z = np.array([[estable(kp, ki, T=T, medida=medida) for kp in kps] for ki in kis])
    return kps, kis, Z


def lazo_modelo(Kp, KiT, Kd=0.0, ref=200, n=60, aw=1, carga=1.0, clase=None, **kw):
    """Lazo cerrado con el modelo entero del PID (igual que el HDL) y la planta; devuelve med, u, acc."""
    motor = PLANTA.Motor(carga=carga)
    p = (clase or PID.PID)(**kw)
    g = PID.ganancia
    med, r = 0, {"med": [], "u": [], "acc": []}
    for _ in range(n):
        u, _ = p.paso(ref, med, g(Kp), g(KiT), g(Kd), aw)
        r["med"].append(med)
        r["u"].append(u)
        r["acc"].append(p.acc / (1 << p.F))
        med = motor.paso(u)
    return r


class PIDDesplazado(PID.PID):
    """El error típico: se desplaza ki·e a la escala de u antes de integrar (se pierden los bits bajos)."""

    def paso(self, ref, med, kp, ki, kd, aw=1):
        e = ref - med
        inc = (ki * e) >> self.F << self.F
        self.acc += inc
        v = kp * e + self.acc
        vr = (v + (1 << (self.F - 1))) >> self.F
        return max(-self.UMAX, min(self.UMAX, vr)), 0


def error_final_desplazado(KiT, Kp=0.5, n=400, ref=200):
    motor = PLANTA.Motor()
    p = PIDDesplazado()
    g = PID.ganancia
    med, meds = 0, []
    for _ in range(n):
        u, _ = p.paso(ref, med, g(Kp), g(KiT), 0)
        med = motor.paso(u)
        meds.append(med)
    return ref - float(np.mean(meds[-60:]))


def ruido_derivada(alfa):
    """Factor σ_u / (Kd/T · q/√12) del derivador filtrado: sqrt(2α²/(2−α))."""
    alfa = np.asarray(alfa, dtype=float)
    return np.sqrt(2 * alfa ** 2 / (2 - alfa))


def ruido_derivada_modelo(FD, kd=2.0, sigma=2.0, n=20000, semilla=33):
    """(σ de u, σ de la medida) del modelo entero de 38b con solo la derivada (kd) y una medida
    200 + ruido blanco entero (normal de σ redondeada). El redondeo de la salida añade 1/12 LSB²."""
    rng = np.random.default_rng(semilla)
    p = PID.PID(FD=FD, UMAX=30000)
    g = PID.ganancia
    ruido = np.round(rng.normal(0, sigma, n)).astype(int)
    us = [p.paso(0, 200 + int(r), 0, 0, g(kd))[0] for r in ruido]
    return float(np.std(us[100:])), float(np.std(ruido))


# ---------------------------------------------------------------- integración
def integrales(Tp):
    """Error de la integral de e(t) = sen(t) en [0, π/2] con rectángulos (Euler atrás) y trapecios."""
    n = max(1, int(round((math.pi / 2) / Tp)))
    t = np.linspace(0, math.pi / 2, n + 1)
    h = t[1] - t[0]
    e = np.sin(t)
    euler = h * np.sum(e[1:])
    tustin = h * np.sum((e[1:] + e[:-1]) / 2)
    return abs(euler - 1.0), abs(tustin - 1.0), h


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    # datos del motor y del encoder (hojas de Faulhaber)
    r["R"] = coma(M["R"], 2) + " Ω"
    r["L"] = coma(M["L"] * 1e6, 0) + " µH"
    r["k"] = coma(M["k"] * 1e3, 1) + " mNm/A"
    r["J"] = coma(M["J"] * 1e7, 2) + " g·cm²"
    r["tf"] = coma(M["tf"] * 1e3, 2) + " mNm"
    tau_e, tau_m = tiempos()
    r["tau_e"] = coma(tau_e * 1e6, 0) + " µs"
    r["tau_m"] = coma(tau_m * 1e3, 2) + " ms"
    r["ratio_tau"] = coma(tau_m / tau_e, 0)
    r["w0_rpm"] = coma(VBUS / M["k"] * 60 / (2 * math.pi), 0) + " min⁻¹"
    r["n0_hoja"] = coma(N0_HOJA) + " min⁻¹"
    ps = polos_s()
    r["polo_s1"] = coma(float(np.max(ps.real)), 0) + " s⁻¹"
    r["polo_s2"] = coma(float(np.min(ps.real)), 0) + " s⁻¹"
    r["inv_tau_m"] = coma(1 / tau_m, 0) + " s⁻¹"
    r["inv_tau_e"] = coma(1 / tau_e, 0) + " s⁻¹"
    # PWM
    for f, nom in ((20e3, "20k"), (50e3, "50k"), (100e3, "100k")):
        r[f"per_{nom}"] = coma(int(round(FCLK / (2 * f))))
        r[f"rizado_{nom}"] = coma(float(rizado(0.5, f)), 2) + " A"
        r[f"rizado_lin_{nom}"] = coma(float(rizado_lineal(0.5, f)), 2) + " A"
        r[f"muerto_{nom}"] = coma(2 * TDEAD * f * 100, 1) + " %"
    r["bits_20k"] = coma(math.log2(FCLK / (2 * 20e3)), 1)
    r["bits_100k"] = coma(math.log2(FCLK / (2 * 100e3)), 1)
    r["c1_025"] = coma(float(ck_pwm(1, 0.25)), 3)
    r["c1_05"] = coma(float(ck_pwm(1, 0.5)), 3)
    k, med = espectro_modelo(200, 50, periodos=16)
    teo = np.abs(ck_pwm(k, (2 * 50 - 1) / 400))
    r["pwm_err_max"] = coma(float(np.max(np.abs(med[:12] - teo[:12]))), 4)
    r["i_nominal"] = "0,846 A"
    # encoder y velocidad
    r["flancos_vuelta"] = coma(4 * NL)
    r["dtheta"] = coma(360 / (4 * NL), 3) + "°"
    r["f_lineas_n0"] = coma(NL * N0_HOJA / 60 / 1e3, 0) + " kHz"
    r["ciclos_tmin"] = coma(TMIN_ENC * FCLK, 1)
    r["fclk_min"] = coma(1 / TMIN_ENC / 1e6, 1) + " MHz"
    for rpm in (100, 1000, 5000):
        r[f"em_{rpm}"] = coma(float(err_m(rpm)) * 100, 2) + " %"
        r[f"et_{rpm}"] = coma(float(err_t(rpm)) * 100, 3) + " %"
        r[f"flancos_{rpm}"] = coma(4 * NL * rpm / 60 * T, 1)
        r[f"ciclos_t_{rpm}"] = coma(FCLK / (NL * rpm / 60), 0)
    r["rpm_cruce"] = coma(rpm_cruce(), 0) + " min⁻¹"
    r["err_cruce"] = coma(float(err_m(rpm_cruce())) * 100, 2) + " %"
    r["rpm_cruce_100m"] = coma(rpm_cruce(fc=100e6), 0) + " min⁻¹"
    ev, ep = medida_modelo(610)
    r["mod_ev_610"] = coma(ev * 100, 2) + " %"
    r["mod_ep_610"] = coma(ep * 100, 2) + " %"
    r["teo_ev_610"] = coma(float(err_m(610, N=64, T=2e-3)) * 100, 2) + " %"
    r["teo_ep_610"] = coma(float(err_t(610, N=64, fc=2e6)) * 100, 2) + " %"
    # planta discreta
    a, b, K, tau = plano_z()
    r["a"] = coma(a, 4)
    r["b"] = coma(b, 4)
    r["K"] = coma(K, 4)
    r["kp_max"] = coma(kp_max(), 1)
    r["kp_max_m"] = coma(kp_max(medida="M"), 1)
    r["kit_max0"] = coma(2 * (1 + a) / b, 1)
    r["ref_rpm"] = coma(200 / (4 * NL) / T * 60, 0) + " min⁻¹"
    for T2, nom in ((0.5e-3, "05"), (2e-3, "2")):
        r[f"kp_max_{nom}"] = coma(kp_max(T=T2), 1)
    for Kp, KiT, nom in ((1.0, 0.3, "lento"), (2.0, 0.5, "medio"), (8.0, 3.0, "rapido")):
        p = polos_pi(Kp, KiT, medida="M")
        r[f"rho_{nom}"] = coma(float(np.max(np.abs(p))), 3)
        r[f"kp_{nom}"] = coma(Kp, 1)
        r[f"kit_{nom}"] = coma(KiT, 1)
        r[f"kp_q_{nom}"] = coma(PID.ganancia(Kp))
        r[f"ki_q_{nom}"] = coma(PID.ganancia(KiT))
    r["e_p_solo"] = coma(200 / (1 + K * 2.0), 1)
    # trazas del banco (HDL en lazo cerrado)
    try:
        lz = traza("38b-pid-lazo")
        for clave, nom in (("1-0.3", "lento"), ("2-0.5", "medio"), ("8-3", "rapido")):
            med = lz[clave]["med"]
            r[f"pico_{nom}"] = coma(max(med))
            r[f"sobre_{nom}"] = coma(max(0.0, (max(med) - 200) / 200 * 100), 0) + " %"
            r[f"llega_{nom}"] = coma(next(i for i, v in enumerate(med) if v >= 190))
        aw = traza("38b-pid-antiwindup")
        for k in ("aw0", "aw1"):
            med = aw[k]["med"]
            r[f"pico_{k}"] = coma(max(med))
            r[f"sat_{k}"] = coma(sum(aw[k]["sat"]))
        r["vmax_cuentas"] = coma(max(aw["aw1"]["med"]))
    except FileNotFoundError:
        pass
    # cuantificación
    r["ki_q_pequeno"] = coma(PID.ganancia(3e-4))
    r["ki_err_pequeno"] = coma(abs(PID.ganancia(3e-4) / 4096 - 3e-4) / 3e-4 * 100, 0) + " %"
    r["kit_min"] = coma(2.0 ** -13, 6)
    for KiT, nom in ((0.05, "005"), (0.2, "02")):
        r[f"zona_{nom}"] = coma(1 / KiT, 0)
        r[f"efin_{nom}"] = coma(error_final_desplazado(KiT), 1)
    r["ruido_a1"] = coma(float(ruido_derivada(1.0)), 3)
    r["ruido_a025"] = coma(float(ruido_derivada(0.25)), 3)
    for FD, alfa in ((0, 1.0), (2, 0.25)):
        su, sm = ruido_derivada_modelo(FD)
        r[f"ruido_mod_fd{FD}"] = coma(su, 2)
        r[f"ruido_teo_fd{FD}"] = coma(math.sqrt((2.0 * sm * float(ruido_derivada(alfa))) ** 2 + 1 / 12), 2)
        r["ruido_sigma_m"] = coma(sm, 2)
    eu, tu, h = integrales(0.1)
    r["int_euler"] = coma(eu, 4)
    r["int_tustin"] = coma(tu, 5)
    # cifras sueltas del texto
    r["i_arranque"] = coma(VBUS / M["R"], 2) + " A"
    r["div_t"] = coma(int(round(FCLK * T)))
    r["f_osc_p"] = coma(1 / (2 * T), 0) + " Hz"
    r["lsb_f"] = coma(2.0 ** -12, 6)
    r["ruido_reduccion"] = coma(float(ruido_derivada(1.0) / ruido_derivada(0.25)), 1)
    # ejercicios
    f = 30e3
    r["ej6_tau"] = coma(M["L"] / M["R"] * 1e6, 1) + " µs"
    r["ej6_rizado"] = coma(float(rizado(0.3, f)), 3) + " A"
    r["ej6_rizado_lin"] = coma(float(rizado_lineal(0.3, f)), 3) + " A"
    fmin = VBUS * 0.25 / (M["L"] * 0.2)
    r["ej6_fmin"] = coma(fmin / 1e3, 1) + " kHz"
    per = int(FCLK // (2 * fmin))
    r["ej6_per"] = coma(per)
    r["ej6_fper"] = coma(FCLK / (2 * per) / 1e3, 1) + " kHz"
    r["ej6_bits"] = coma(math.log2(per), 1)
    for rpm in (300, 6000):
        r[f"ej7_em_{rpm}"] = coma(float(err_m(rpm, N=512, T=2e-3)) * 100, 3) + " %"
        r[f"ej7_et_{rpm}"] = coma(float(err_t(rpm, N=512, fc=50e6)) * 100, 4) + " %"
    r["ej7_cruce"] = coma(rpm_cruce(N=512, T=2e-3, fc=50e6), 0) + " min⁻¹"
    r["ej7_ecruce"] = coma(0.5 / math.sqrt(50e6 * 2e-3) * 100, 3) + " %"
    r["ej7_fclk"] = coma(1 / 0.9e-6 / 1e6, 2) + " MHz"
    a5, b5, K5, _ = plano_z(T=0.5e-3)
    r["ej8_tau"] = coma(tiempos()[1] * 1e3, 3) + " ms"
    r["ej8_a"] = coma(a5, 4)
    r["ej8_K"] = coma(K5, 4)
    r["ej8_b"] = coma(b5, 4)
    r["ej8_kpmax"] = coma((1 + a5) / b5, 1)
    r["ej8_v1"] = coma(-(1 - a5) / b5, 2)
    r["ej8_v3"] = coma(4 / b5, 1)
    x = 3e-4
    r["ej11_q"] = coma(PID.ganancia(x))
    r["ej11_err"] = coma(abs(PID.ganancia(x) / 4096 - x) / x * 100, 1) + " %"
    Fb = next(F for F in range(8, 40) if abs(round(x * 2 ** F) / 2 ** F - x) / x < 0.01)
    r["ej11_F"] = coma(Fb)
    r["ej11_qF"] = coma(round(x * 2 ** Fb))
    r["ej11_errF"] = coma(abs(round(x * 2 ** Fb) / 2 ** Fb - x) / x * 100, 2) + " %"
    fd = next(fd for fd in range(0, 12) if ruido_derivada(2.0 ** -fd) <= 0.1 * ruido_derivada(1.0))
    r["ej5_fd"] = coma(fd)
    r["ej5_factor"] = coma(float(ruido_derivada(2.0 ** -fd) / ruido_derivada(1.0)), 3)
    r["ej3_cruce4"] = coma(rpm_cruce(N=4 * NL), 0) + " min⁻¹"
    fl = FCLK / (8 * (4 + 1))
    r["ej9_fl"] = coma(fl / 1e3, 0) + " kHz"
    r["ej9_rpm"] = coma(fl * 60 / NL, 0) + " min⁻¹"
    r["ej9_fmax_enc_rpm"] = coma(FMAX_ENC * 60 / NL, 0) + " min⁻¹"
    # síntesis
    for d, nom in (("38a-cuadratura", "a"), ("38b-pid", "b"), ("38c-pwm", "c"),
                   ("38-e9-filtro-cuadratura", "e9"), ("38-e10-pid-tustin", "e10")):
        try:
            ev = evidencia(d).get("sintesis", {})
        except FileNotFoundError:
            continue
        for fam, s in ev.items():  # noqa: B007
            if s.get("fmax_mhz") and fam in ("ice40", "ecp5", "kria"):
                r[f"fmax_{nom}_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
            if "recursos" in s:
                for rec, v in s["recursos"].items():
                    r[f"{rec}_{nom}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
            if fam == "kria" and "wns_ns" in s:
                r[f"wns_{nom}_kria"] = coma(s["wns_ns"], 2) + " ns"
                r[f"objetivo_{nom}_kria"] = coma(s["objetivo_mhz"]) + " MHz"
    try:
        ea, eb = evidencia("38a-cuadratura")["sintesis"], evidencia("38b-pid")["sintesis"]
        r["ratio_a_ice40"] = coma(ea["ice40"]["recursos"]["lut"] / ea["ecp5"]["recursos"]["lut"], 1)
        e10 = evidencia("38-e10-pid-tustin")["sintesis"]
        r["ej10_dlut"] = coma(e10["ecp5"]["recursos"]["lut"] - eb["ecp5"]["recursos"]["lut"])
        r["ej10_dff"] = coma(e10["ecp5"]["recursos"]["ff"] - eb["ecp5"]["recursos"]["ff"])
    except (FileNotFoundError, KeyError):
        pass
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
