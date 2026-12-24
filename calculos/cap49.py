"""Cifras del capítulo 49 (SDR con Pluto, Kria y GNU Radio): {=cap49.clave}.

Datos de fuentes (consultadas el 2026-12-19):
  - AD9363, hoja de datos rev. D, y AD9361, rev. G: DATA_CLK máximo 245,76 MHz en LVDS (tCP = 4,069 ns) y
    61,44 MHz en CMOS (tCP = 16,276 ns); ancho de pulso de DATA_CLK de 45 % a 55 % de tCP; retardo de
    DATA_CLK al bus de datos tDDRX de 0 a 1,5 ns.
  - AD9361 Reference Manual UG-570, rev. A, tabla 50: 61,44 MSPS como máximo en 1R1T y 2R2T.
  - ADI, projects/pluto/system_bd.tcl (hdl, rama main): rx_fir_decimator y tx_fir_interpolator de factor 8.
  - Wiki de ADI, especificaciones de la ADALM-PLUTO: USB 2.0, «hasta 4 MSPS sin perder muestras».
  - AMD DS190 v1.11.1 (2018): XC7Z010 con 17 600 LUT, 35 200 biestables, 80 DSP y 60 BRAM de 36 kbit.
  - J. Sun, The 1090 Megahertz Riddle, 2.ª ed. (2021): preámbulo de 8 µs, 1 bit por µs en PPM, 112 bits,
    CRC-24 de generador 0x1FFF409; el mensaje de ejemplo 8D4840D6202CC371C32CE0576098 es de ese libro.
El resto sale de los modelos de hdl/49a-lvds-iq y hdl/49b-rx-axis, de la evidencia del banco o de NumPy.
Uso: python calculos/cap49.py → JSON {clave: texto con coma decimal}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np
from scipy.integrate import quad

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]

DCLK_LVDS, DCLK_CMOS = 245.76e6, 61.44e6
PULSO_MIN = 0.45                    # ancho mínimo de cada semiperiodo, fracción de tCP
TDDRX = (0.0, 1.5e-9)               # retardo de DATA_CLK al dato, mínimo y máximo
FS_MAX = 61.44e6
USB = 480e6                         # USB 2.0 de alta velocidad, bit/s nominales
FS_USB_ADI = 4e6                    # lo que ADI da como sostenido sin pérdidas
DECIM = 8
Z7010 = {"lut": 17600, "ff": 35200, "dsp": 80, "bram": 60}
ADSB = "8D4840D6202CC371C32CE0576098"
T_PULSO = 0.5e-6


def _modelo(diseno, carpeta="hdl"):
    spec = importlib.util.spec_from_file_location(f"m_{diseno.replace('-', '_')}",
                                                  REPO / carpeta / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


LVDS = _modelo("49a-lvds-iq")


def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


# ---------------------------------------------------------------- interfaz
def f_dclk(fs, nc):
    """DATA_CLK en LVDS: 24 bits por muestra compleja y canal, 12 bits por ciclo (6 por flanco)."""
    return 2 * nc * fs


def ventana(f, tddrx=TDDRX, pulso=PULSO_MIN):
    """Ventana de datos válidos en DDR: el semiperiodo más corto menos la incertidumbre de tDDRX."""
    return pulso / f - (tddrx[1] - tddrx[0])


# ---------------------------------------------------------------- errores de alineamiento
def tono(n, k, a=1800):
    t = np.arange(n)
    return np.round(a * np.cos(2 * np.pi * k * t / n)).astype(int), \
        np.round(a * np.sin(2 * np.pi * k * t / n)).astype(int)


def desentrama_ciego(i, q, desplaza):
    """Lo que haría un desentramado que no mira RX_FRAME y empieza `desplaza` palabras tarde (1R1T)."""
    ms = [(int(a), int(b), 0, 0) for a, b in zip(i, q)]
    w, _ = LVDS.palabras(ms, 0)
    w = w[desplaza:] + [0] * desplaza
    oi, oq = [], []
    for k in range(0, len(w) - 3, 4):
        oi.append(LVDS.s12(w[k] << 6 | w[k + 2]))
        oq.append(LVDS.s12(w[k + 1] << 6 | w[k + 3]))
    return np.array(oi), np.array(oq)


def espectro_db(i, q):
    x = i + 1j * q
    X = np.abs(np.fft.fft(x)) / len(x)
    return 20 * np.log10(X / X.max() + 1e-12)


def peor_raya(d, k0):
    e = d.copy()
    e[k0] = -300
    return float(e.max()), int(np.argmax(e))


def rechazo_teo(f_rel, d=1):
    """Imagen relativa al tono si Q llega d muestras tarde: |tan(π f d / fs)|, en dB (positivo)."""
    return -20 * np.log10(np.abs(np.tan(np.pi * f_rel * d)))


def rechazo_medido(k, n=4096, d=1):
    i, q = tono(n + d, k * (n + d) / n)
    i, q = tono(n, k)
    qr = np.roll(q, d)                       # Q[n-d] (circular: el periodo cabe entero)
    X = np.abs(np.fft.fft(i + 1j * qr))
    return 20 * np.log10(X[k] / X[-k])


# ---------------------------------------------------------------- ADS-B
def energia_pulso(fs, t=T_PULSO):
    """Fracción de la energía de un pulso rectangular de anchura t dentro de |f| < fs/2."""
    return quad(lambda u: np.sinc(u) ** 2, -fs * t / 2, fs * t / 2)[0]


def crc24(hexa):
    v, n = int(hexa, 16), len(hexa) * 4
    for i in range(n - 1, 23, -1):
        if v >> i & 1:
            v ^= 0x1FFF409 << (i - 24)
    return v


def adsb_muestras(hexa=ADSB, fs=2e6):
    """Envolvente ideal de la trama (preámbulo + PPM) muestreada a fs: 1 en pulso, 0 fuera."""
    bits = bin(int(hexa, 16))[2:].zfill(len(hexa) * 4)
    medio = [0] * 16
    for p in (0, 2, 7, 9):                    # pulsos del preámbulo en 0; 1; 3,5 y 4,5 µs
        medio[p] = 1
    for b in bits:
        medio += [1, 0] if b == "1" else [0, 1]
    paso = int(round(fs * 0.5e-6)) or 1
    return np.repeat(medio, paso) if fs >= 2e6 else np.array(medio[::2]), bits


# ---------------------------------------------------------------- evidencia
def evidencia(nombre):
    p = REPO / "evidencia" / f"{nombre}.json"
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}


def cifras():
    r = {}
    r["dclk_lvds"] = coma(DCLK_LVDS / 1e6) + " MHz"
    r["dclk_cmos"] = coma(DCLK_CMOS / 1e6) + " MHz"
    r["tcp_lvds"] = coma(1e9 / DCLK_LVDS, 3) + " ns"
    r["tcp_cmos"] = coma(1e9 / DCLK_CMOS, 3) + " ns"
    r["fs_max"] = coma(FS_MAX / 1e6) + " MS/s"
    r["fs_lvds_1r"] = coma(DCLK_LVDS / 2 / 1e6) + " MS/s"
    r["fs_lvds_2r"] = coma(DCLK_LVDS / 4 / 1e6) + " MS/s"
    r["dclk_1r_max"] = coma(f_dclk(FS_MAX, 1) / 1e6) + " MHz"
    r["bits_ciclo"] = "12"
    # ventana de captura
    r["ventana_lvds"] = coma(ventana(DCLK_LVDS) * 1e9, 3) + " ns"
    r["ventana_cmos"] = coma(ventana(DCLK_CMOS) * 1e9, 2) + " ns"
    r["semiperiodo_lvds"] = coma(PULSO_MIN / DCLK_LVDS * 1e9, 3) + " ns"
    r["f_ventana_cero"] = coma(PULSO_MIN / (TDDRX[1] - TDDRX[0]) / 1e6, 0) + " MHz"
    r["ventana_pct"] = coma(100 * ventana(DCLK_LVDS) * DCLK_LVDS, 1) + " %"
    # ensamblado
    r["ej_h"], r["ej_l"] = "−3", "41"
    r["ej_x"] = coma(-3 * 64 + 41)
    # errores de alineamiento con un tono
    n, k = 4096, 300
    i, q = tono(n, k)
    d0 = espectro_db(i, q)
    for nombre, desp in (("d1", 1), ("d2", 2)):
        ci, cq = desentrama_ciego(i, q, desp)
        d = espectro_db(ci, cq)
        r[f"raya_{nombre}"] = coma(peor_raya(d, int(np.argmax(d)))[0], 1) + " dBc"
        r[f"tono_{nombre}"] = "sí" if int(np.argmax(d)) == k else "no"
        err = (ci - i[:len(ci)]) + 1j * (cq - q[:len(cq)])
        r[f"error_{nombre}"] = coma(10 * np.log10(np.mean(np.abs(err) ** 2) / np.mean(i**2 + q**2)), 1) + " dB"
    r["raya_ok"] = coma(peor_raya(d0, k)[0], 1) + " dBc"
    r["k_tono"], r["k_imagen"] = str(k), str(n - k)
    dsw = espectro_db(q, i)
    r["k_swap"] = str(int(np.argmax(dsw)))
    # imagen por desfase de una muestra
    for f_rel, nom in ((1 / 8, "8"), (1 / 32, "32"), (1 / 100, "100"), (1 / 4, "4")):
        r[f"rechazo_{nom}"] = coma(rechazo_teo(f_rel), 2) + " dB"
    r["rechazo_med_8"] = coma(rechazo_medido(512), 2) + " dB"
    r["rechazo_med_32"] = coma(rechazo_medido(128), 2) + " dB"
    r["rechazo_teo_d2_32"] = coma(rechazo_teo(1 / 32, 2), 2) + " dB"
    r["rechazo_med_d2_32"] = coma(rechazo_medido(128, d=2), 2) + " dB"
    # caudal
    bps = lambda fs, nc: 2 * 16 * nc * fs
    r["usb"] = coma(USB / 1e6, 0) + " Mbit/s"
    r["fs_usb_1"] = coma(USB / bps(1, 1) / 1e6, 0) + " MS/s"
    r["fs_usb_2"] = coma(USB / bps(1, 2) / 1e6, 1) + " MS/s"
    r["fs_adi"] = coma(FS_USB_ADI / 1e6, 0) + " MS/s"
    r["caudal_adi"] = coma(bps(FS_USB_ADI, 1) / 1e6, 0) + " Mbit/s"
    r["efic_adi"] = coma(100 * bps(FS_USB_ADI, 1) / USB, 1) + " %"
    r["caudal_max"] = coma(bps(FS_MAX, 1) / 1e6, 0) + " Mbit/s"
    r["caudal_max_2"] = coma(bps(FS_MAX, 2) / 1e9, 2) + " Gbit/s"
    r["fs_decim"] = coma(FS_MAX / DECIM / 1e6) + " MS/s"
    r["caudal_decim"] = coma(bps(FS_MAX / DECIM, 1) / 1e6, 1) + " Mbit/s"
    r["decim"] = str(DECIM)
    r["paq_us"] = coma(256 / (FS_MAX / DECIM) * 1e6, 1) + " µs"
    r["adsb_caudal"] = coma(bps(2e6, 1) / 1e6, 0) + " Mbit/s"
    # ADS-B
    for fs in (1, 2, 4, 8):
        r[f"energia_{fs}"] = coma(100 * energia_pulso(fs * 1e6), 1) + " %"
    r["crc_ejemplo"] = f"{crc24(ADSB):06X}"
    r["adsb_bits"] = str(len(ADSB) * 4)
    r["cuarto_onda"] = coma(299792458 / 1090e6 / 4 * 100, 1) + " cm"
    r["adsb_us"] = coma(8 + len(ADSB) * 4) + " µs"
    r["adsb_muestras"] = str(int((8 + len(ADSB) * 4) * 2))
    # banco
    for d, nom in (("49a-lvds-iq", "a"), ("49b-rx-axis", "b"), ("49-e9-generador-lvds", "e9"),
                   ("49-e10-corrige-iq", "e10")):
        s = evidencia(d).get("sintesis", {})
        for fam in ("ice40", "ecp5", "gowin", "xilinx"):
            if "recursos" in s.get(fam, {}):
                rr = s[fam]["recursos"]
                r[f"lut_{nom}_{fam}"] = coma(rr["lut"])
                r[f"ff_{nom}_{fam}"] = coma(rr["ff"])
                r[f"acarreo_{nom}_{fam}"] = coma(rr["acarreo"])
                if s[fam].get("fmax_mhz") and fam != "gowin":
                    r[f"fmax_{nom}_{fam}"] = coma(s[fam]["fmax_mhz"], 0) + " MHz"
        k = s.get("kria", {})
        if "wns_ns" in k and k["wns_ns"] is not None:
            r[f"wns_{nom}_kria"] = coma(k["wns_ns"], 3) + " ns"
            r[f"objetivo_{nom}_kria"] = coma(k["objetivo_mhz"]) + " MHz"
            r[f"lut_{nom}_kria"] = coma(k["recursos"]["lut"])
            r[f"ff_{nom}_kria"] = coma(k["recursos"]["ff"])
            r[f"z7010_{nom}"] = coma(100 * k["recursos"]["lut"] / Z7010["lut"], 1) + " %"
    # ejercicios
    r["ej1_dclk_1r"] = coma(f_dclk(30.72e6, 1) / 1e6) + " MHz"
    r["ej1_dclk_2r"] = coma(f_dclk(30.72e6, 2) / 1e6) + " MHz"
    r["ej5_122"] = coma(ventana(122.88e6) * 1e9, 3) + " ns"
    r["ej5_200"] = coma(ventana(200e6) * 1e9, 2) + " ns"
    r["ej5_1ns"] = coma(PULSO_MIN / (1e-9 + TDDRX[1]) / 1e6, 0) + " MHz"
    r["ej5_max"] = coma(PULSO_MIN / (0.3e-9 + TDDRX[1]) / 1e6, 0) + " MHz"
    h6, l6 = 0b100110 - 64, 0b011101
    r["ej6_h"], r["ej6_l"] = coma(h6), coma(l6)
    r["ej6_x"] = coma(64 * h6 + l6)
    r["ej6_sw"] = coma(LVDS.s12(l6 << 6 | (h6 & 63)))
    lim = 10 ** (-30 / 20)
    r["ej7_f30"] = coma(2e6 * math.atan(lim) / math.pi / 1e3, 1) + " kHz"
    r["ej7_f30_d2"] = coma(2e6 * math.atan(lim) / math.pi / 2 / 1e3, 1) + " kHz"
    r["ej8_a1"] = coma(32 * 1 * 4e6 / 1e6, 0) + " Mbit/s"
    r["ej8_a2"] = coma(32 * 2 * 2e6 / 1e6, 0) + " Mbit/s"
    dmin = math.ceil(FS_MAX / FS_USB_ADI)
    r["ej8_decim"] = str(dmin)
    r["ej8_fs"] = coma(FS_MAX / dmin / 1e6) + " MS/s"
    r["ej8_palabras"] = coma(FS_MAX / DECIM / 1e6) + " millones"
    r["ej4_fs"] = coma(2e6 * 0.5 / 0.25 / 1e6, 0) + " MS/s"
    cam = REPO / "evidencia" / "caminos" / "49a-lvds-iq-ice40.txt"
    if cam.exists():
        t = cam.read_text(encoding="utf-8")
        import re
        m = re.search(r"([\d.]+) ns logic, ([\d.]+) ns routing", t)
        r["camino_ice40_luts"] = str(len(re.findall(r"^Info:\s+logic ", t, re.M)))
        r["camino_ice40_rutado"] = coma(float(m.group(2)), 2) + " ns"
        r["camino_ice40_pct_rutado"] = coma(100 * float(m.group(2)) / (float(m.group(1)) + float(m.group(2))), 0) + " %"
    r["z7010_lut"] = coma(Z7010["lut"])
    r["z7010_dsp"] = str(Z7010["dsp"])
    r["z7010_bram"] = str(Z7010["bram"])
    return r


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
