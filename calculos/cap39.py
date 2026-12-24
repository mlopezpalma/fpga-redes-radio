"""Cifras del capítulo 39 (Motores: paso a paso, BLDC y FOC): {=cap39.clave}.

Todo sale de aquí: de los modelos de hdl/39a-clarke-park (que importa el CORDIC de hdl/43b-cordic) y
hdl/39b-svpwm, de la evidencia del banco, de NumPy y de una simulación del lazo FOC en la que la medida
(Clarke y Park), la Park inversa y la SVPWM son los modelos bit a bit del hardware. El motor es un ejemplo
con valores redondos, no el de una hoja de datos. figuras/39_graficas.py y 39_figuras.py importan este módulo.

Uso: python calculos/cap39.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import functools
import importlib.util
import json
import math
import random
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]


def _modelo(carpeta):
    spec = importlib.util.spec_from_file_location(f"modelo_{carpeta.replace('-', '_')}",
                                                  REPO / carpeta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


CP = _modelo("hdl/39a-clarke-park")
SV = _modelo("hdl/39b-svpwm")
TM = _modelo("soluciones/39-e9-tiempo-muerto")
CORDIC = CP.CORDIC


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


# ---------------------------------------------------------------- datos del ejemplo
F_CLK = 100e6                  # reloj del diseño
B = SV.B
M = 1 << B
F_PWM = F_CLK / (2 * M)        # portadora triangular de 2·2^B ciclos
TS = 1 / F_PWM
VDC = 24.0                     # bus de continua (V)
I_FS = 10.0                    # fondo de escala del ADC de corriente (A) ↔ 2^15
MOTOR = {"p": 4, "R": 0.4, "L": 0.6e-3, "lam": 0.01, "J": 2e-5, "Bv": 1e-5}   # ejemplo, valores redondos
FC = 1000.0                    # ancho de banda del lazo de corriente (Hz)
IQ_REF = 3.0                   # escalón de corriente de par (A)
T_ESCALON = 2e-3
T_FIN = 80e-3
N_R = 50                       # dientes del rotor del paso a paso híbrido de 1,8°


def ganancias_pi(m=MOTOR, fc=FC):
    wc = 2 * math.pi * fc
    return m["L"] * wc, m["R"] * wc, wc


@functools.lru_cache(maxsize=None)
def simula_foc(iq_ref=IQ_REF, t_fin=T_FIN, sub=8):
    """Lazo FOC: medida con 39a, PI en coma flotante, Park inversa con el CORDIC y SVPWM con 39b.

    El motor se integra en ejes dq con pasos de TS/sub. Las corrientes se muestrean en el centro de cada
    periodo (el pulso «pico» de 39b) y la tensión nueva se aplica medio periodo después, al recargar las
    comparaciones, como en el hardware.
    """
    m = MOTOR
    kp, ki, _ = ganancias_pi()
    p, R, L, lam, J, Bv = m["p"], m["R"], m["L"], m["lam"], m["J"], m["Bv"]
    vmax = VDC / math.sqrt(3)
    esc_i = (1 << 15) / I_FS
    esc_v = (1 << 15) / VDC
    idq = np.zeros(2)
    wm, th = 0.0, 0.0
    integ = np.zeros(2)
    vab_apl = np.zeros(2)          # tensión αβ media aplicada (V)
    dt = TS / sub
    reg = {k: [] for k in ("t", "id", "iq", "idm", "iqm", "ref", "rpm", "ia", "ib", "ic", "vmod", "vd", "vq",
                           "da", "db", "dc")}
    n = int(round(t_fin / TS))
    for k in range(n):
        t = k * TS
        # medida en el centro del periodo: corrientes de fase, ADC y encoder
        c, s = math.cos(th), math.sin(th)
        ial, ibe = idq[0] * c - idq[1] * s, idq[0] * s + idq[1] * c
        ia, ib = ial, -ial / 2 + math.sqrt(3) / 2 * ibe
        ia_n, ib_n = round(ia * esc_i), round(ib * esc_i)
        th_n = int(th / (2 * math.pi) * 65536) & 0xFFFF
        idm, iqm = (v / esc_i for v in CP.clarke_park(ia_n, ib_n, th_n))
        # PI con desacoplo (el PID en coma fija es el del capítulo 38)
        ref = np.array([0.0, iq_ref if t >= T_ESCALON else 0.0])
        e = ref - np.array([idm, iqm])
        we = p * wm
        v = kp * e + integ + np.array([-we * L * iqm, we * (L * idm + lam)])
        mod = math.hypot(*v)
        if mod > vmax:                                   # límite lineal y antisaturación
            v *= vmax / mod
        else:
            integ += ki * TS * e
        vd_n, vq_n = round(v[0] * esc_v), round(v[1] * esc_v)
        va_n, vb_n = CP.park_inversa(vd_n, vq_n, th_n)
        ca, cb, cc = SV.comparaciones(va_n, vb_n)
        d = np.array([ca, cb, cc]) / M
        vn = VDC * (d - d.mean())                        # tensiones de fase respecto del neutro
        vab_nueva = np.array([vn[0], (vn[0] + 2 * vn[1]) / math.sqrt(3)])
        for r in range(sub):
            if r == sub // 2:
                vab_apl = vab_nueva
            c, s = math.cos(th), math.sin(th)
            vd = vab_apl[0] * c + vab_apl[1] * s
            vq = -vab_apl[0] * s + vab_apl[1] * c
            we = p * wm
            did = (vd - R * idq[0] + we * L * idq[1]) / L
            diq = (vq - R * idq[1] - we * L * idq[0] - we * lam) / L
            par = 1.5 * p * lam * idq[1]
            idq = idq + dt * np.array([did, diq])
            wm += dt * (par - Bv * wm) / J
            th = (th + dt * p * wm) % (2 * math.pi)
        for clave, val in (("t", t), ("id", idq[0]), ("iq", idq[1]), ("idm", idm), ("iqm", iqm), ("ref", ref[1]),
                           ("rpm", wm * 60 / (2 * math.pi)), ("ia", ia), ("ib", ib), ("ic", -ia - ib),
                           ("vmod", math.hypot(*v) / vmax), ("vd", v[0]), ("vq", v[1]),
                           ("da", d[0]), ("db", d[1]), ("dc", d[2])):
            reg[clave].append(val)
    return {k: np.array(v) for k, v in reg.items()}


def error_39a(n=20000, semilla=34):
    """Error máximo de 39a frente a Clarke y Park en coma flotante, en LSB."""
    rng = random.Random(semilla)
    lim, e = 1 << 15, []
    while len(e) < n:
        ia, ib = rng.randrange(-lim, lim), rng.randrange(-lim, lim)
        if not -lim <= ia + ib < lim:
            continue
        th = rng.randrange(1 << 16)
        d, q = CP.clarke_park(ia, ib, th)
        D, Q = CP.ideal(ia, ib, th)
        e.append(max(abs(d - D), abs(q - Q)))
    return max(e), float(np.sqrt(np.mean(np.square(e))))


def error_39b(n=20000, semilla=34):
    """Diferencia máxima entre 39b y la SVPWM por sectores, en cuentas de la portadora."""
    rng = random.Random(semilla)
    e = 0.0
    for _ in range(n):
        mod, a = rng.random() / math.sqrt(3), rng.random() * 2 * math.pi
        va, vb = round(mod * 32768 * math.cos(a)), round(mod * 32768 * math.sin(a))
        c = SV.comparaciones(va, vb)
        d = SV.sectores(va, vb)[4]
        e = max(e, max(abs(ci - M * di) for ci, di in zip(c, d)))
    return e


def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def cifras():
    r = {}
    K = 1 / CORDIC.ganancia(CP.ITER)
    r["k16"] = coma(K, 6)
    r["ck"] = coma(CP.CK)
    r["cb"] = coma(CP.CB)
    r["c3"] = coma(SV.C3)
    r["lat_a"] = str(CP.latencia())
    r["lat_a_ns"] = coma(CP.latencia() / F_CLK * 1e9, 0) + " ns"
    r["lat_b"] = str(SV.LATENCIA)
    e_max, e_rms = error_39a()
    r["err_a_max"] = coma(e_max, 2) + " LSB"
    r["err_a_rms"] = coma(e_rms, 2) + " LSB"
    r["err_b_max"] = coma(error_39b(), 2)
    # SVPWM
    r["ganancia_sv"] = coma(2 / math.sqrt(3), 4)
    r["ganancia_sv_pct"] = coma(100 * (2 / math.sqrt(3) - 1), 1) + " %"
    r["vdc"] = coma(VDC, 0) + " V"
    r["v_seno"] = coma(VDC / 2, 2) + " V"
    r["v_sv"] = coma(VDC / math.sqrt(3), 2) + " V"
    r["vll_seno"] = coma(VDC / 2 * math.sqrt(3) / math.sqrt(2), 2) + " V"
    r["vll_sv"] = coma(VDC / math.sqrt(2), 2) + " V"
    r["f_pwm"] = coma(F_PWM / 1e3, 2) + " kHz"
    r["ts_us"] = coma(TS * 1e6, 2) + " µs"
    r["m_cuentas"] = coma(M)
    r["lin_cuentas"] = coma(round(32768 / math.sqrt(3)))
    # BLDC
    r["rizado_6p"] = coma(100 * (1 - math.cos(math.pi / 6)), 1) + " %"
    r["media_6p"] = coma(3 / math.pi, 4)
    r["media_6p_pct"] = coma(100 * 3 / math.pi, 1) + " %"
    # paso a paso
    r["paso_grados"] = coma(360 / (4 * N_R), 1) + "°"
    r["pasos_vuelta"] = str(4 * N_R)
    r["micro16_grados"] = coma(360 / (4 * N_R * 16), 4) + "°"
    r["micro16_vuelta"] = coma(4 * N_R * 16)
    r["retraso_mitad"] = coma(math.degrees(math.asin(0.5)) / N_R, 2) + "°"
    r["retraso_mitad_micro"] = coma(math.degrees(math.asin(0.5)) / N_R / (360 / (4 * N_R * 16)), 1)
    # motor del ejemplo y lazo
    m = MOTOR
    kp, ki, wc = ganancias_pi()
    r["kp"] = coma(kp, 2) + " V/A"
    r["ki"] = coma(ki, 0) + " V/(A·s)"
    r["tau_e"] = coma(m["L"] / m["R"] * 1e3, 1) + " ms"
    r["kt"] = coma(1.5 * m["p"] * m["lam"], 3) + " N·m/A"
    r["par_iq"] = coma(1.5 * m["p"] * m["lam"] * IQ_REF, 2) + " N·m"
    wbase = (VDC / math.sqrt(3)) / m["lam"] / m["p"]        # sin caída en R, con id = 0
    r["rpm_base"] = coma(round(wbase * 60 / (2 * math.pi) / 10) * 10)
    s = simula_foc()
    t, iq = s["t"], s["iq"]
    k0 = np.searchsorted(t, T_ESCALON)
    k63 = k0 + np.argmax(iq[k0:] >= 0.632 * IQ_REF)
    r["tau_med"] = coma((t[k63] - T_ESCALON) * 1e3, 2) + " ms"
    r["tau_teo"] = coma(1 / wc * 1e3, 2) + " ms"
    r["id_max"] = coma(float(np.max(np.abs(s["id"][k0:]))), 3) + " A"
    ks = np.argmax(s["vmod"] >= 0.999)
    r["t_sat"] = coma(t[ks] * 1e3, 1) + " ms"
    r["rpm_sat"] = coma(round(s["rpm"][ks] / 10) * 10)
    r["rpm_fin"] = coma(round(s["rpm"][-1] / 10) * 10)
    r["iq_fin"] = coma(float(s["iq"][-1]), 2) + " A"
    r["n_periodos"] = coma(len(t))
    for clave, v in (("p", m["p"]), ("R", m["R"]), ("L", m["L"] * 1e3), ("lam", m["lam"]), ("J", m["J"] * 1e5)):
        r[f"motor_{clave}"] = coma(v, 0) if clave == "p" else coma(v, 2 if clave != "lam" else 3)
    r["fc"] = coma(FC, 0) + " Hz"
    r["i_fs"] = coma(I_FS, 0) + " A"
    # tiempo muerto (ejercicio 9)
    r["tm_ns"] = coma(TM.D / F_CLK * 1e9, 0) + " ns"
    r["tm_dv"] = coma(VDC * TM.D / (2 * M), 3) + " V"
    r["tm_pct"] = coma(100 * TM.D / (2 * M), 2) + " %"
    # ejercicios
    vmx = VDC / math.sqrt(3)
    r["ej5_rpm_seno"] = coma(round((VDC / 2) / m["lam"] / m["p"] * 60 / (2 * math.pi) / 10) * 10)
    r["ej5_kp"] = coma(m["L"] * 2 * math.pi * 500, 3) + " V/A"
    r["ej5_ki"] = coma(m["R"] * 2 * math.pi * 500, 0) + " V/(A·s)"
    r["ej6_vdc_sv"] = coma(math.sqrt(3) * 12, 2) + " V"
    r["ej6_vdc_seno"] = coma(2 * 12, 0) + " V"
    r["ej6_frac"] = coma(12 / vmx, 3)
    r["ej6_cuentas"] = coma(round(12 / VDC * 32768))
    paso_um = 2000 / (4 * N_R)
    r["ej7_paso_um"] = coma(paso_um, 1) + " µm"
    r["ej7_micro_um"] = coma(paso_um / 16, 3) + " µm"
    for x, k in ((0.3, "b"), (0.9, "c")):
        r[f"ej7_{k}_grados"] = coma(math.degrees(math.asin(x)) / N_R, 3) + "°"
        r[f"ej7_{k}_um"] = coma(2000 * math.degrees(math.asin(x)) / N_R / 360, 2) + " µm"
        r[f"ej7_{k}_lin_um"] = coma(2000 * math.degrees(x) / N_R / 360, 2) + " µm"
    for b in (10, 11, 12):
        r[f"ej8_f{b}"] = coma(F_CLK / (2 * (1 << b)) / 1e3, 2) + " kHz"
    r["ej8_frac"] = coma(100 * 40 / (2 * M), 2) + " %"
    ck12, cb12 = CP.constantes(12)
    r["ej11_ck"] = coma(ck12)
    r["ej11_cb"] = coma(cb12)
    r["ej11_k"] = coma(1 / CORDIC.ganancia(12), 6)
    r["ej11_cota"] = coma(32767 * math.atan(2.0 ** -11), 1) + " LSB"
    r["ej11_cota16"] = coma(32767 * math.atan(2.0 ** -15), 2) + " LSB"
    # síntesis
    for d, nom in (("39a-clarke-park", "a"), ("39b-svpwm", "b"), ("43b-cordic", "cordic")):
        try:
            ev = evidencia(d)["sintesis"]
        except (FileNotFoundError, KeyError):
            continue
        for fam, sx in ev.items():
            if "recursos" in sx:
                for rec, v in sx["recursos"].items():
                    r[f"{rec}_{nom}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
            if fam in ("ice40", "ecp5") and sx.get("fmax_mhz"):
                r[f"fmax_{nom}_{fam}"] = coma(sx["fmax_mhz"], 0) + " MHz"
        k = ev.get("kria", {})
        if "wns_ns" in k:
            r[f"wns_{nom}_kria"] = coma(k["wns_ns"], 2) + " ns"
            r[f"objetivo_{nom}_kria"] = coma(k["objetivo_mhz"]) + " MHz"
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
