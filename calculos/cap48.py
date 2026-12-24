"""Cifras del capítulo 48 (OFDM y espectro ensanchado): {=cap48.clave}.

Salen de los modelos de hdl/48a-ofdm y hdl/48b-lora, de las simulaciones de calculos/cap48_sim.py
(evidencia/48-sim.json), de la evidencia del banco (evidencia/43*.json y sus trazas) o de NumPy y SciPy.
Los datos de LoRa vienen de la hoja de datos de Semtech SX1276/77/78/79, rev. 7 (mayo de 2020): tabla 10
(sensibilidad, p. 20), tabla 13 (SNR del demodulador, p. 27), § 4.1.1.5 (Rs = BW/2^SF, p. 28) y tabla 38
(NF de la banda 1 con la ganancia máxima, p. 86). Las funciones de este módulo las usan también las figuras.

Uso: python calculos/cap48.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np
from scipy import integrate, special

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]


def _modelo(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


OFDM = _modelo("hdl/48a-ofdm", "modelo_48a")
LORA = _modelo("hdl/48b-lora", "modelo_48b")

# Semtech SX1276/77/78/79, rev. 7 (2020): SNR del demodulador (tabla 13) y sensibilidad con BW = 125 kHz,
# banda 1 (tabla 10, RFS_L125_HF); NF de la banda 1 con la ganancia G1 (tabla 38)
SEMTECH_SNR = {6: -5.0, 7: -7.5, 8: -10.0, 9: -12.5, 10: -15.0, 11: -17.5, 12: -20.0}
SEMTECH_S125 = {6: -118, 7: -123, 8: -126, 9: -129, 10: -132, 11: -133, 12: -136}
SEMTECH_NF = 7.0
BARKER = np.array([1, -1, 1, 1, -1, 1, 1, 1, -1, -1, -1])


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


def sim():
    return json.loads((REPO / "evidencia" / "48-sim.json").read_text(encoding="utf-8"))


def evidencia(nombre):
    ruta = REPO / "evidencia" / f"{nombre}.json"
    return json.loads(ruta.read_text(encoding="utf-8")) if ruta.exists() else {}


def traza(nombre):
    return json.loads((REPO / "evidencia" / "trazas" / f"{nombre}.json").read_text(encoding="utf-8"))


# ---------------------------------------------------------------- teoría
def ccdf_papr(g_db, n):
    """P(PAPR > γ) con n muestras gaussianas independientes: 1 − (1 − e^−γ)^n."""
    g = 10 ** (np.asarray(g_db) / 10)
    return 1 - (1 - np.exp(-g)) ** n


def ser_lora(snr_db, sf):
    """SER de la detección no coherente de M = 2^SF tonos ortogonales, con Es/N0 = M·SNR (integral)."""
    M = 1 << sf
    g = M * 10 ** (snr_db / 10)
    a = math.sqrt(2 * g)

    def f(r):
        # r·exp(−(r² + a²)/2)·I0(a r) con i0e para no desbordar
        return r * np.exp(-(r - a) ** 2 / 2) * special.i0e(a * r) * (1 - np.exp(-r * r / 2)) ** (M - 1)
    acierto, _ = integrate.quad(f, max(0.0, a - 12), a + 12, limit=200)
    return max(0.0, 1 - acierto)


def snr_para_ser(sf, objetivo=1e-2):
    lo, hi = -40.0, 0.0
    for _ in range(50):
        m = (lo + hi) / 2
        lo, hi = (m, hi) if ser_lora(m, sf) > objetivo else (lo, m)
    return (lo + hi) / 2


def sensibilidad(sf, bw=125e3, nf=SEMTECH_NF):
    return -174 + 10 * math.log10(bw) + nf + SEMTECH_SNR[sf]


def canal_banco():
    """El canal de 3 trayectos del banco de 48a (tb/test_ofdm_tx.py)."""
    return np.array([1.0, 0, 0, -0.55 + 0.3j, 0, 0, 0, 0, 0, 0.25j])


def autocorr_barker():
    return np.correlate(BARKER, BARKER, mode="full")


def latencia_ofdm():
    """Ciclos desde que se suelta el reset hasta la primera muestra válida, y desde el primer pide."""
    t = traza("48a-ofdm-arranque")["datos"]
    rst, val, pide = t["rst"], t["sal_val"], t["pide"]
    ini = next(i for i, v in enumerate(rst) if v == 0)
    v0 = next(i for i, v in enumerate(val) if v == 1)
    p0 = next(i for i, v in enumerate(pide) if v == 1)
    return v0 - ini, v0 - p0


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    N, CP = OFDM.N, OFDM.CP
    # 802.11a como ejemplo: 20 MHz de muestreo
    fs = 20e6
    r["df_80211"] = coma(fs / N / 1e3, 1) + " kHz"
    r["t_80211"] = coma(N / fs * 1e6, 1) + " µs"
    r["tcp_80211"] = coma(CP / fs * 1e6, 1) + " µs"
    r["dist_cp"] = coma(int(round(CP / fs * 3e8))) + " m"
    r["eficiencia"] = coma(100 * N / (N + CP), 0) + " %"
    r["perdida_cp"] = db(10 * math.log10((N + CP) / N), 2)
    r["n_datos"] = str(len(OFDM.DATOS))
    r["n_activas"] = str(len(OFDM.DATOS) + len(OFDM.PILOTOS))
    r["bits_simbolo"] = str(2 * len(OFDM.DATOS))
    r["tasa_20"] = coma(2 * len(OFDM.DATOS) / ((N + CP) / fs) / 1e6, 0) + " Mb/s"
    # canal del banco
    H = np.fft.fft(canal_banco(), N)
    act = OFDM.DATOS
    r["h_min"] = db(20 * math.log10(np.min(np.abs(H[act]))))
    r["h_max"] = db(20 * math.log10(np.max(np.abs(H[act]))))
    r["h_largo"] = str(len(canal_banco()))
    # nivel de salida de 48a
    s = sim()
    p = s["papr"]
    r["rms_48a"] = coma(p["rms"], 0)
    r["rms_teo"] = coma(math.sqrt(48 * 2 * OFDM.A ** 2 + 4 * OFDM.AP ** 2) / N, 0)
    r["dbfs_rms"] = db(20 * math.log10(p["rms"] / 32768))
    r["pico_48a"] = coma(p["pico_abs"])
    r["papr_med"] = db(p["mediana"])
    r["papr_max"] = db(p["max"])
    r["n_papr"] = coma(p["n"])
    g8 = p["rejilla"].index(8.0)
    r["ccdf8_sim"] = coma(100 * p["ccdf"][g8], 1) + " %"
    r["ccdf8_teo"] = coma(100 * float(ccdf_papr(8.0, 52)), 1) + " %"
    r["papr_lim_64"] = db(10 * math.log10(64))
    r["papr_lim_52"] = db(10 * math.log10(52))
    # DSSS
    r["gp_barker"] = db(10 * math.log10(11))
    r["gp_31"] = db(10 * math.log10(31))
    r["gp_127"] = db(10 * math.log10(127))
    r["gp_1023"] = db(10 * math.log10(1023))
    ac = autocorr_barker()
    r["barker_lado"] = str(int(np.max(np.abs(ac[:10]))))
    r["barker_pslr"] = db(20 * math.log10(11))
    # LoRa
    for sf in (7, 12):
        M = 1 << sf
        r[f"ts_sf{sf}"] = coma(M / 125e3 * 1e3, 3) + " ms"
        r[f"rb_sf{sf}"] = coma(sf * 125e3 / M * 4 / 5, 0) + " b/s"
        r[f"gp_sf{sf}"] = db(10 * math.log10(M))
        r[f"s_teo_sf{sf}"] = coma(sensibilidad(sf), 1) + " dBm"
        r[f"s_hoja_sf{sf}"] = coma(SEMTECH_S125[sf]) + " dBm"
        r[f"snr_hoja_sf{sf}"] = db(SEMTECH_SNR[sf])
        r[f"snr_ser_sf{sf}"] = db(snr_para_ser(sf))
    r["ruido_125"] = coma(-174 + 10 * math.log10(125e3), 1) + " dBm"
    dif = [sensibilidad(sf) - SEMTECH_S125[sf] for sf in range(7, 13)]
    r["s_dif_max"] = db(max(abs(d) for d in dif))
    r["m_sf7"] = "128"
    hw = s["lora"]["hw7"]
    r["ser_hw_10"] = coma(100 * hw["ser"][hw["snr"].index(-10.0)], 1) + " %"
    rc = s["lora"]["hw7_recorte"]
    r["ser_rec_10"] = coma(100 * rc["ser"][rc["snr"].index(-10.0)], 1) + " %"
    r["amp_hw"] = coma(hw["amplitud"])
    r["amp_rec"] = coma(rc["amplitud"])
    fl = s["lora"]["7"]
    r["ser_fl_10"] = coma(100 * fl["ser"][fl["snr"].index(-10.0)], 1) + " %"
    r["ser_teo_10"] = coma(100 * ser_lora(-10.0, 7), 1) + " %"
    # red
    red = s["red"]
    r["red_rasgos"] = str(red["rasgos"])
    r["red_param"] = coma(red["parametros"])
    r["red_capas"] = " → ".join(str(c) for c in red["capas"])
    r["red_entrena"] = coma(red["n_entrena"])
    r["red_prueba"] = coma(red["n_prueba_por_snr"])
    r["red_seg"] = coma(red["segundos"], 0) + " s"
    for snr in ("-10", "-5", "0", "5", "10", "20"):
        r[f"red_acierto_{snr.replace('-', 'm')}"] = coma(100 * red["por_snr"][snr]["acierto"], 1) + " %"
    cm0 = np.array(red["por_snr"]["0"]["confusion"])
    r["red_bpsk_dsss_0"] = coma(100 * cm0[0, 5] / cm0[0].sum(), 0) + " %"
    r["red_qpsk_qam_0"] = coma(100 * cm0[1, 2] / cm0[1].sum(), 0) + " %"
    cmm = np.array(red["por_snr"]["-10"]["confusion"])
    r["red_ofdm_lora_m10"] = coma(100 * cmm[4, 6] / cmm[4].sum(), 0) + " %"
    # hardware: latencias y recursos
    try:
        lat, lat_p = latencia_ofdm()
        r["lat_ofdm"] = str(lat)
        r["lat_ofdm_pide"] = str(lat_p)
    except (FileNotFoundError, StopIteration):
        pass
    for d, nom in (("48a-ofdm", "a"), ("48b-lora", "b")):
        ev = evidencia(d).get("sintesis", {})
        for fam in ("ecp5", "gowin", "xilinx", "intel", "efinix", "gatemate", "nexus", "kria"):
            if fam in ev and "recursos" in ev[fam]:
                for rec in ("lut", "ff", "bram", "dsp"):
                    v = ev[fam]["recursos"][rec]
                    r[f"{rec}_{nom}_{fam}"] = coma(int(v)) if float(v).is_integer() else coma(float(v), 1)
                if ev[fam].get("fmax_mhz"):
                    r[f"fmax_{nom}_{fam}"] = coma(ev[fam]["fmax_mhz"], 1) + " MHz"
        k = ev.get("kria", {})
        if "wns_ns" in k:
            r[f"wns_{nom}_kria"] = coma(k["wns_ns"], 3) + " ns"
            r[f"objetivo_{nom}_kria"] = coma(int(k["objetivo_mhz"])) + " MHz"
    fft = evidencia("28a-fft").get("sintesis", {})
    if "ecp5" in fft:
        r["fmax_fft_ecp5"] = coma(fft["ecp5"]["fmax_mhz"], 1) + " MHz"
    r["veces_lora"] = coma(int(round(evidencia("48b-lora")["sintesis"]["kria"]["objetivo_mhz"] * 1e6 / 125e3)))
    # ejercicios
    N64, eps = 64, 0.1
    propia = abs(math.sin(math.pi * eps) / (N64 * math.sin(math.pi * eps / N64)))
    vecina = abs(math.sin(math.pi * eps) / (N64 * math.sin(math.pi * (1 + eps) / N64)))
    r["ej1_propia"] = coma(propia, 4)
    r["ej1_vecina"] = coma(vecina, 4)
    r["ej1_db"] = db(20 * math.log10(vecina / propia))
    r["t_sim_80211"] = coma((N + CP) / fs * 1e6, 1) + " µs"
    r["ej6_sir"] = db(-20 + 10 * math.log10(127))
    for sf in (7, 12):
        r[f"ej7_perdida_sf{sf}"] = db(14 - sensibilidad(sf))
    rms = math.sqrt(48 * 2 * OFDM.A ** 2 + 4 * OFDM.AP ** 2) / N
    g = 20 * math.log10(16384 / rms)
    r["ej8_rms2"] = coma(48 * 2 * OFDM.A ** 2 + 4 * OFDM.AP ** 2)
    r["ej8_db"] = db(g)
    pr = 52 * math.exp(-10 ** (g / 10))          # 1 − (1 − u)^N ≈ N·u cuando u es diminuto
    e = math.floor(math.log10(pr))
    sup = str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹")
    r["ej8_p"] = coma(pr / 10 ** e, 1) + " · 10" + str(e).translate(sup)
    r["ej8_gamma"] = coma(10 ** (g / 10), 1)
    for d, nom in (("soluciones/48-e10-lora-sf8", "e10"), ("soluciones/48-e9-quita-cp", "e9")):
        ev = evidencia(Path(d).name).get("sintesis", {})
        for fam in ("gowin", "ecp5"):
            if fam in ev and "recursos" in ev[fam]:
                for rec in ("lut", "ff", "bram", "dsp"):
                    r[f"{rec}_{nom}_{fam}"] = coma(int(ev[fam]["recursos"][rec]))
    ev_b = evidencia("48b-lora").get("sintesis", {})
    if "ecp5" in ev_b:
        r["ej12_dsp_fft"] = coma(int(ev_b["ecp5"]["recursos"]["dsp"]) - 6)
    r["ej12_kbit"] = coma(3 * 4096 * 32 / 1000, 0) + " kbit"
    # ejemplo numérico del ejercicio de PAPR
    r["ej_papr_9"] = coma(100 * float(ccdf_papr(9.0, 52)), 2) + " %"
    r["ej_papr_9_sim"] = coma(100 * p["ccdf"][p["rejilla"].index(9.0)], 2) + " %"
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False, indent=0)
