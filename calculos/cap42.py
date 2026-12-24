"""Cifras del capítulo 42 (Fundamentos de radio digital): {=cap42.clave}.

Todo sale de aquí: de las constantes del SI, de los datos verificados (hoja del AD9363, rev. D; Orden
TDF/732/2026 del CNAF; Orden IET/1311/2013 de radioaficionados), del modelo de hdl/42a-mezclador-iq
y de la evidencia del banco. Las funciones las usan también figuras/42_graficas.py y 42_figuras.py.

Uso: python calculos/cap42.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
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

# ---------------------------------------------------------------- constantes (SI 2019, exactas) y convenios
K_B = 1.380649e-23        # J/K
H = 6.62607015e-34        # J·s
C0 = 299_792_458.0        # m/s
T0 = 290.0                # K, temperatura de referencia de la figura de ruido
DIPOLO_DBI = 2.15         # ganancia de un dipolo de media onda: p.r.a. = p.i.r.e. − 2,15 dB

# ---------------------------------------------------------------- datos verificados
# AD9363, hoja de datos rev. D (Analog Devices), valores típicos, tono de 1 MHz en 50 Ω
AD9363 = {"nf_800": 2.5, "nf_2400": 3.0, "pmax_800": 8.0, "pmax_2400": 7.5}
# CNAF, Orden TDF/732/2026 (BOE 17-7-2026): notas UN-30, UN-39 y UN-85
CNAF = {"433_mw_pra": 10.0, "433_ciclo": 10.0, "868_mw_pra": 25.0, "868_ciclo": 1.0,
        "2400_mw_pire": 100.0, "2400_mw_pire_srd": 10.0, "869_mw_pra": 500.0}
# Orden IET/1311/2013, anexo I: 144-146 MHz y 430-440 MHz, 300 W de p.c.e.
AFICIONADOS_W = 300

# ---------------------------------------------------------------- supuestos del ejemplo (el texto los dice)
B_EJ = 200e3              # ancho de banda del canal, Hz
SNR_EJ = 10.0             # SNR mínima del demodulador, dB
MARGEN_EJ = 10.0          # margen de desvanecimiento, dB
PERDIDAS_EJ = 2.0         # cables y conectores de los dos lados, dB
F_EJ = 868.3e6            # Hz
CABLE_DB, LNA_NF, LNA_G = 1.0, 1.0, 15.0   # cadena de Friis del ejemplo (un LNA genérico)


def _modelo(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MEZ = _modelo("hdl/42a-mezclador-iq/modelo.py", "modelo_42a")


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def db(v, dec=1, u="dB"):
    return coma(v, dec) + " " + u


# ---------------------------------------------------------------- física
def dbm(p_w):
    return 10 * math.log10(p_w / 1e-3)


def ruido_dbm(b, t=T0):
    """Potencia de ruido disponible kTB en dBm."""
    return dbm(K_B * t * b)


def v_ruido(r, b, t=T0):
    """Tensión eficaz de Johnson-Nyquist en circuito abierto: √(4kTRB)."""
    return math.sqrt(4 * K_B * t * r * b)


def planck(f, t=T0):
    """Potencia por hercio de Planck relativa a kT: x/(e^x − 1), x = hf/kT."""
    x = H * f / (K_B * t)
    return 0.0 if x > 700 else x / math.expm1(x)


def nf_a_te(nf_db):
    return T0 * (10 ** (nf_db / 10) - 1)


def friis_ruido(etapas):
    """etapas: [(NF dB, G dB)] → NF total en dB (Friis 1944)."""
    f, g = 1.0, 1.0
    for k, (nf, gdb) in enumerate(etapas):
        fk = 10 ** (nf / 10)
        f = fk if k == 0 else f + (fk - 1) / g
        g *= 10 ** (gdb / 10)
    return 10 * math.log10(f)


def sensibilidad(b, nf, snr):
    return ruido_dbm(b) + nf + snr


def fspl(d, f):
    """Pérdida de espacio libre entre isotrópicas: 20·log10(4πd/λ)."""
    return 20 * math.log10(4 * math.pi * d * f / C0)


def d_max(perdida_db, f):
    return C0 / (4 * math.pi * f) * 10 ** (perdida_db / 20)


def irr(eps, fi_grados):
    """Rechazo de imagen de un mezclador IQ con error de ganancia eps y de fase fi."""
    g, fi = 1 + eps, math.radians(fi_grados)
    return 10 * math.log10((1 + 2 * g * math.cos(fi) + g * g) / (1 - 2 * g * math.cos(fi) + g * g))


# ---------------------------------------------------------------- el modelo de 42a
def dos_tonos(n=2048):
    """La prueba dos_tonos del banco: tonos en f0 ± 1/64 con f0 = 1/16, amplitudes 1200 y 600."""
    f0 = 0x1000_0000 / 2 ** 32
    x = MEZ.tonos(n, [f0 + 1 / 64, f0 - 1 / 64], [1200, 600])
    i, q = MEZ.mezcla(x, 0x1000_0000)
    return np.array(x, float), np.array(i, float), np.array(q, float)


def espectros_dos_tonos(n=2048):
    _, i, q = dos_tonos(n)
    w = np.hanning(n)
    yi = np.abs(np.fft.fft(i * w)) / w.sum()
    yc = np.abs(np.fft.fft((i + 1j * q) * w)) / w.sum()
    return yi, yc


def rechazo_digital(n=2048):
    """Un solo tono en f0 + 1/64: altura de su imagen en −1/64 a la salida IQ del modelo (dBc)."""
    f0 = 0x1000_0000 / 2 ** 32
    x = MEZ.tonos(n, [f0 + 1 / 64], [2000])
    i, q = MEZ.mezcla(x, 0x1000_0000)
    y = np.abs(np.fft.fft(np.array(i) + 1j * np.array(q)))
    return 20 * math.log10(y[n // 64] / max(y[-n // 64], 1e-12))


def evidencia(nombre):
    p = REPO / "evidencia" / f"{nombre}.json"
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}


def cifras():
    r = {}
    r["k"] = "1,380649·10⁻²³ J/K"
    r["t0"] = "290 K"
    r["kt0"] = db(ruido_dbm(1), 2, "dBm/Hz")
    r["kt0_w"] = coma(K_B * T0 * 1e21, 2) + "·10⁻²¹ W/Hz"
    r["n_200k"] = db(ruido_dbm(B_EJ), 1, "dBm")
    r["n_20m"] = db(ruido_dbm(20e6), 1, "dBm")
    r["vn_50_1m"] = coma(v_ruido(50, 1e6) * 1e6, 2) + " µV"
    r["vn_1k_20k"] = coma(v_ruido(1e3, 20e3) * 1e6, 2) + " µV"
    r["planck_24"] = coma(H * 2.4e9 / (K_B * T0) * 1e4, 1) + "·10⁻⁴"
    x1 = next(x for x in np.linspace(1e-4, 1, 200001) if x / math.expm1(x) <= 0.99)
    r["planck_f1"] = coma(x1 * K_B * T0 / H / 1e9, 0) + " GHz"
    r["te_nf3"] = coma(nf_a_te(3.0), 0) + " K"
    r["te_nf25"] = coma(nf_a_te(AD9363["nf_800"]), 0) + " K"
    r["te_nf1"] = coma(nf_a_te(1.0), 0) + " K"
    # Friis del ruido: cable de 1 dB, LNA de 1 dB y 15 dB, Pluto de 2,5 dB
    pl = (AD9363["nf_800"], 0.0)
    sin_lna = friis_ruido([(CABLE_DB, -CABLE_DB), pl])
    lna_despues = friis_ruido([(CABLE_DB, -CABLE_DB), (LNA_NF, LNA_G), pl])
    lna_antes = friis_ruido([(LNA_NF, LNA_G), (CABLE_DB, -CABLE_DB), pl])
    r["nf_sin_lna"] = db(sin_lna, 2)
    r["nf_lna_despues"] = db(lna_despues, 2)
    r["nf_lna_antes"] = db(lna_antes, 2)
    r["nf_ganancia"] = db(sin_lna - lna_antes, 2)
    # sensibilidad y enlace a 868,3 MHz
    s = sensibilidad(B_EJ, AD9363["nf_800"], SNR_EJ)
    r["sens"] = db(s, 1, "dBm")
    r["sens_lna"] = db(sensibilidad(B_EJ, lna_antes, SNR_EJ), 1, "dBm")
    pire = AD9363["pmax_800"] + DIPOLO_DBI
    r["pire_868"] = db(pire, 2, "dBm")
    r["pra_868"] = db(pire - DIPOLO_DBI, 1, "dBm")
    r["pra_868_mw"] = coma(10 ** ((pire - DIPOLO_DBI) / 10), 1) + " mW"
    r["lim_868_dbm"] = db(dbm(CNAF["868_mw_pra"] * 1e-3), 1, "dBm")
    perd = pire + DIPOLO_DBI - PERDIDAS_EJ - s - MARGEN_EJ
    r["perdida_max"] = db(perd, 1)
    r["dmax_868"] = coma(d_max(perd, F_EJ) / 1e3, 1) + " km"
    r["lambda_868"] = coma(C0 / F_EJ * 100, 1) + " cm"
    for f, k in ((433.92e6, "433"), (868.3e6, "868"), (2.44e9, "2440")):
        r[f"fspl1km_{k}"] = db(fspl(1e3, f), 1)
    r["fspl_dif"] = db(fspl(1e3, 2.44e9) - fspl(1e3, 433.92e6), 1)
    r["dmax_2440"] = coma(d_max(perd - (AD9363["nf_2400"] - AD9363["nf_800"])
                                - (AD9363["pmax_800"] - AD9363["pmax_2400"]), 2.44e9) / 1e3, 1) + " km"
    pr1 = pire + DIPOLO_DBI - PERDIDAS_EJ - fspl(1e3, F_EJ)
    r["pr_1km"] = db(pr1, 1, "dBm")
    r["margen_1km"] = db(pr1 - s, 1)
    # normativa
    r["lim_433_dbm"] = db(dbm(CNAF["433_mw_pra"] * 1e-3), 1, "dBm")
    r["pra_433_5dbi"] = db(AD9363["pmax_800"] + 5 - DIPOLO_DBI, 2, "dBm")
    r["lim_2400_dbm"] = db(dbm(CNAF["2400_mw_pire"] * 1e-3), 1, "dBm")
    r["pire_2400"] = db(AD9363["pmax_2400"] + DIPOLO_DBI, 2, "dBm")
    r["pire_2400_mw"] = coma(10 ** ((AD9363["pmax_2400"] + DIPOLO_DBI) / 10), 1) + " mW"
    r["ciclo_868_s"] = coma(3600 * CNAF["868_ciclo"] / 100, 0) + " s"
    r["ciclo_433_s"] = coma(3600 * CNAF["433_ciclo"] / 100, 0) + " s"
    r["afic_dbm"] = db(dbm(AFICIONADOS_W), 1, "dBm")
    # prueba por cable
    rx = AD9363["pmax_800"] - 60
    r["cable_rx"] = db(rx, 0, "dBm")
    r["cable_snr"] = db(rx - ruido_dbm(B_EJ) - AD9363["nf_800"], 1)
    # imagen
    r["irr_1_1"] = db(irr(0.01, 1.0), 1)
    r["irr_0_1"] = db(irr(0.0, 1.0), 1)
    r["irr_10_0"] = db(irr(0.10, 0.0), 1)
    r["irr_5_3"] = db(irr(0.05, 3.0), 1)
    yi, yc = espectros_dos_tonos()
    n = len(yi)
    r["img_iq"] = db(20 * math.log10(yc[n // 64] / yc[-n // 64]), 2)
    r["img_i"] = db(abs(20 * math.log10(yi[n // 64] / yi[-n // 64])), 2)
    r["img_teo"] = db(20 * math.log10(1200 / 600), 2)
    r["irr_modelo"] = db(rechazo_digital(), 0)
    r["fm_lo"] = coma(100.0 + 10.7, 1) + " MHz"
    r["fm_imagen"] = coma(100.0 + 2 * 10.7, 1) + " MHz"
    # el diseño
    r["latencia"] = str(MEZ.LATENCIA)
    r["w"] = str(MEZ.W)
    r["w_sal"] = str(MEZ.W + 1)
    r["bits_prod"] = str(MEZ.W + MEZ.A)
    ev = evidencia("42a-mezclador-iq").get("sintesis", {})
    for fam, s_ in ev.items():
        for rec, v in s_.get("recursos", {}).items():
            r[f"{rec}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
        if s_.get("fmax_mhz") and fam in ("ice40", "ecp5", "kria"):
            r[f"fmax_{fam}"] = coma(s_["fmax_mhz"], 0) + " MHz"
        if "wns_ns" in s_:
            r["wns_kria"] = coma(s_["wns_ns"], 2) + " ns"
            r["objetivo_kria"] = coma(s_["objetivo_mhz"]) + " MHz"
    ea = evidencia("43a-nco").get("sintesis", {})
    if "ecp5" in ea and "ecp5" in ev:
        r["lut_extra_ecp5"] = coma(ev["ecp5"]["recursos"]["lut"] - ea["ecp5"]["recursos"]["lut"])
        r["ff_extra_ecp5"] = coma(ev["ecp5"]["recursos"]["ff"] - ea["ecp5"]["recursos"]["ff"])
    # ejercicios
    r["ej5_n"] = db(ruido_dbm(1e6, 77), 1, "dBm")
    r["ej5_n290"] = db(ruido_dbm(1e6), 1, "dBm")
    r["ej6_nf"] = db(friis_ruido([(2.0, 20.0), (8.0, 10.0), (15.0, 0.0)]), 2)
    r["ej6_nf_sin"] = db(friis_ruido([(8.0, 10.0), (15.0, 0.0)]), 2)
    p433 = (dbm(CNAF["433_mw_pra"] * 1e-3) + 2 * DIPOLO_DBI - PERDIDAS_EJ
            - sensibilidad(25e3, AD9363["nf_800"], SNR_EJ) - MARGEN_EJ)
    r["ej7_perd"] = db(p433, 1)
    r["ej7_d433"] = coma(d_max(p433, 433.92e6) / 1e3, 1) + " km"
    r["ej7_sens"] = db(sensibilidad(25e3, AD9363["nf_800"], SNR_EJ), 1, "dBm")
    r["ej8_irr"] = db(irr(0.02, 2.0), 1)
    r["ej6_gana"] = db(friis_ruido([(8.0, 10.0), (15.0, 0.0)]) - friis_ruido([(2.0, 20.0), (8.0, 10.0), (15.0, 0.0)]), 2)
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
