"""Cifras del capítulo 34 (Interfaces serie en HDL): {=cap34.clave}.

Salen de los modelos de hdl/34a-uart, hdl/34b-spi y hdl/34c-crc, de la evidencia del banco (evidencia/29*.json,
la traza del barrido de tolerancia y el barrido de LUT de calculos/cap34_barrido.py) o de NumPy.
Los datos de hojas de datos y normas llevan su fuente al lado. Las figuras importan este módulo.

Uso: python calculos/cap34.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
EVID = REPO / "evidencia"


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


UART = _modelo("34a-uart")
SPI = _modelo("34b-spi")
CRC = _modelo("34c-crc")


def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def pct(v, dec=2):
    return coma(100 * v, dec) + " %"


# ---------------------------------------------------------------- UART
BAUD = 115_200
RELOJES = {"tang_nano_20k": 27e6, "colorlight_i5": 25e6, "icebreaker": 12e6, "kria": 100e6}


def error_divisor(f_clk, baud=BAUD, os_=16):
    """Divisor entero: N = round(f_clk / (OS·baud)); error relativo de la velocidad."""
    n = max(1, round(f_clk / (os_ * baud)))
    return n, f_clk / (os_ * n * baud) - 1


def error_acumulador(f_clk, baud=BAUD, os_=16, acc=16):
    inc = UART.incremento(int(f_clk), baud, os_, acc)
    return inc, f_clk * inc / (os_ * (1 << acc) * baud) - 1


def tolerancia_medida():
    """Del barrido del banco: el mayor |eps| por cada lado en el que pasan todas las fases."""
    d = json.loads((EVID / "trazas" / "34a-uart-tolerancia.json").read_text())
    por_eps = {}
    for e, _, ok in d["filas"]:
        por_eps.setdefault(e, []).append(ok)
    buenos = sorted(e for e, v in por_eps.items() if all(v))
    malos = sorted(e for e, v in por_eps.items() if not all(v))
    pos = max(e for e in buenos if e >= 0)
    neg = min(e for e in buenos if e <= 0)
    return pos, neg, por_eps, malos


def barrido_modelo(os_, eps, fases=12):
    """Fracción de fases sin error con el modelo de 34a (idéntico al diseño en el banco) y OS cualquiera."""
    inc = UART.incremento(UART.F_CLK, UART.BAUD, os_, UART.ACC)
    tb = UART.periodo_bit(inc, os_)
    res = []
    for e in eps:
        T = tb / (1 + e)
        ok = 0
        for k in range(fases):
            fase = 1 + k * tb / os_ / fases
            n = int(fase + 30 * T + 2 * tb)
            v = UART.onda([0x55] * 3, T, fase, n)
            _, _, rec = UART.simula(n, rxd=v, os_=os_, inc=inc)
            ok += [x for _, x in rec] == [0x55] * 3
        res.append(ok / fases)
    return res


# ---------------------------------------------------------------- SPI
C0 = 299_792_458.0
V_CABLE = C0 / 1.5            # dieléctrico de polietileno, ε_r ≈ 2,25
T_V_FLASH = 6e-9              # W25Q128JV, tCLQV máx. (Winbond, hoja de datos rev. I, 2021)
T_FPGA = 5e-9                 # supuesto del ejemplo: t_co + t_su de la FPGA


def fmax_spi(largo_m, t_v=T_V_FLASH, t_fpga=T_FPGA):
    return SPI.fmax_sck(t_fpga, 0.0, t_v, 0.0) if largo_m == 0 else 1 / (2 * (t_fpga + t_v + 2 * largo_m / V_CABLE))


# ---------------------------------------------------------------- I2C (NXP UM10204 rev. 7, 2021)
TR = {"Sm": 1000e-9, "Fm": 300e-9, "Fm+": 120e-9}
IOL = {"Sm": 3e-3, "Fm": 3e-3, "Fm+": 20e-3}
VOL = 0.4


def r_max(modo, cb):
    return TR[modo] / (math.log(7 / 3) * cb)


def r_min(modo, vdd=3.3):
    return (vdd - VOL) / IOL[modo]


# ---------------------------------------------------------------- CRC
def matriz_crc32(D=8):
    a, b = CRC.matrices(D, **CRC.CRC32)
    return CRC.filas(a, 32), CRC.filas(b, 32)


def pesos(D=8):
    """Número de entradas de la XOR de cada bit de salida: estado y dato (las dos mitades de la fila)."""
    fa, fb = matriz_crc32(D)
    return [bin(x).count("1") + bin(y).count("1") for x, y in zip(fa, fb)]


def luts_xor(w, k):
    """LUT de k entradas para una XOR de w entradas (árbol): ⌈(w − 1)/(k − 1)⌉; niveles ⌈log_k w⌉."""
    return 0 if w <= 1 else math.ceil((w - 1) / (k - 1))


def niveles(w, k):
    return 0 if w <= 1 else math.ceil(math.log(w) / math.log(k) - 1e-12)


def estima_luts(D, k):
    return sum(luts_xor(w, k) for w in pesos(D))


def barrido():
    p = EVID / "34c-barrido.json"
    return json.loads(p.read_text())["familias"] if p.exists() else None


def no_detectados(W, poly, n_bits=64, ensayos=400_000, semilla=29):
    """Fracción de patrones de error aleatorios (cada bit con p = 1/2) que dan resto cero: la CRC no los ve.
    Por linealidad basta con el resto del propio error, con estado inicial cero."""
    rng = np.random.default_rng(semilla)
    s = np.zeros(ensayos, dtype=np.uint64)
    mask, top = np.uint64((1 << W) - 1), np.uint64(W - 1)
    pesos = np.zeros(ensayos, dtype=np.int64)
    for _ in range(n_bits):
        b = rng.integers(0, 2, size=ensayos, dtype=np.uint64)
        pesos += b.astype(np.int64)
        fb = ((s >> top) & np.uint64(1)) ^ b
        s = ((s << np.uint64(1)) & mask) ^ (fb * np.uint64(poly))
    validos = pesos > 0          # el patrón sin errores no cuenta
    return float(np.sum((s == 0) & validos)) / float(np.sum(validos))


def rafagas(W, poly, n_bits=48):
    """Fracción de ráfagas no detectadas, por longitud b (extremos a 1), en un mensaje de n_bits."""
    a = CRC.matrices(1, W=W, POLY=poly, INIT=0, XOROUT=0, REFLEJADO=0)
    res = {}
    for b in range(2, W + 4):
        malos = total = 0
        for medio in range(1 << (b - 2)):
            patron = (1 << (b - 1)) | (medio << 1) | 1
            # el resto de x^j·patron vale cero para un j si y solo si vale cero para todos: basta j = 0
            s = 0
            for i in range(b - 1, -1, -1):
                s = CRC.paso_bit(s, (patron >> i) & 1, W=W, POLY=poly, REFLEJADO=0)
            malos += s == 0
            total += 1
        res[b] = malos / total
    return res


POLIS = {4: 0x3, 8: 0x07, 12: 0x80F, 16: 0x1021}
ENSAYOS = {4: 400_000, 8: 400_000, 12: 2_000_000, 16: 8_000_000}


# ---------------------------------------------------------------- evidencia del banco
def ev(d):
    return json.loads((EVID / f"{d}.json").read_text())


def cifras():
    r = {}
    # UART
    inc, e_acc = error_acumulador(27e6)
    r["inc"] = coma(inc)
    r["periodo_bit"] = coma(UART.periodo_bit(), 2)
    r["err_acc_27"] = coma(e_acc * 1e6, 1) + " ppm"
    r["err_acc_cota"] = coma(27e6 / ((1 << 17) * 16 * BAUD) * 1e6, 0) + " ppm"
    for k, f in RELOJES.items():
        n, e = error_divisor(f)
        r[f"div_{k}"] = coma(n)
        r[f"err_div_{k}"] = pct(e)
        r[f"err_acc_{k}"] = coma(error_acumulador(f)[1] * 1e6, 0) + " ppm"
    r["bit_us"] = coma(1e6 / BAUD, 2) + " µs"
    r["ratio_12"] = coma(12e6 / (16 * BAUD), 2)
    r["ratio_27"] = coma(27e6 / (16 * BAUD), 2)
    r["fluct_pct"] = pct(1 / UART.periodo_bit(), 1)
    r["desajuste_110k"] = pct((BAUD - 110_000) / BAUD, 1)
    r["caudal_115200"] = coma(BAUD // 10) + " bytes/s"
    for o in (4, 8, 16):
        r[f"tol_os{o}"] = pct(UART.tolerancia(o))
    r["tol_inf"] = pct(0.5 / 9.5)
    r["tol_8e1"] = pct(UART.tolerancia(16, 11))
    pos, neg, _, _ = tolerancia_medida()
    r["tol_med_pos"] = pct(pos, 1)
    r["tol_med_neg"] = pct(-neg, 1)
    r["sinc_bit"] = pct(2.5 / UART.periodo_bit(), 1)
    # SPI
    r["t_v_flash"] = "6 ns"
    for l in (0, 0.1, 0.3, 1.0):
        r[f"spi_fmax_{str(l).replace('.', '')}"] = coma(fmax_spi(l) / 1e6, 1) + " MHz"
    r["spi_ns_m"] = coma(1e9 / V_CABLE, 2) + " ns/m"
    # I2C
    r["ln73"] = coma(math.log(7 / 3), 4)
    r["rmin_sm"] = coma(r_min("Sm") / 1e3, 2) + " kΩ"
    r["rmin_fmp"] = coma(r_min("Fm+"), 0) + " Ω"
    for m, mm in (("Sm", "sm"), ("Fm", "fm")):
        for cb in (100e-12, 200e-12, 400e-12):
            r[f"rmax_{mm}_{int(cb * 1e12)}"] = coma(r_max(m, cb) / 1e3, 2) + " kΩ"
    r["cb_cierre_fm"] = coma(TR["Fm"] / (math.log(7 / 3) * r_min("Fm")) * 1e12, 0) + " pF"
    # CRC
    r["uno_de_32"] = coma(2 ** 32 / 1e9, 1) + " mil millones"
    r["check"] = f"0x{CRC.crc_mensaje(list(b'123456789'), **CRC.CRC32):08X}"
    r["residuo"] = f"0x{CRC.residuo(**CRC.CRC32):08X}"
    w = pesos(8)
    r["peso_max_8"], r["peso_min_8"] = coma(max(w)), coma(min(w))
    r["peso_med_8"] = coma(sum(w) / len(w), 1)
    r["xor_total_8"] = coma(sum(w))
    for k in (4, 6):
        r[f"lut_est_{k}"] = coma(estima_luts(8, k))
        r[f"lut_est32_{k}"] = coma(estima_luts(32, k))
        r[f"niveles_{k}"] = coma(max(niveles(x, k) for x in w))
        r[f"niveles32_{k}"] = coma(max(niveles(x, k) for x in pesos(32)))
    r["peso_max_32"] = coma(max(pesos(32)))
    b = barrido()
    if b:
        r["lut_yosys_ecp5_8"] = coma(b["ecp5"]["8"]["lut"])
        r["lut_yosys_xil_8"] = coma(b["xilinx"]["8"]["lut"])
        r["lut_yosys_ecp5_32"] = coma(b["ecp5"]["32"]["lut"])
        r["lut_yosys_xil_32"] = coma(b["xilinx"]["32"]["lut"])
        r["lut_yosys_xil_64"] = coma(b["xilinx"]["64"]["lut"])
    for W, p in POLIS.items():
        r[f"nd_{W}"] = coma(no_detectados(W, p, ensayos=ENSAYOS[W]), 6 if W < 12 else 7)
        r[f"nd_teo_{W}"] = coma(2.0 ** -W, 6 if W < 12 else 7)
    r["ensayos_16"] = coma(ENSAYOS[16])
    rf = rafagas(8, 0x07)
    r["raf8_9"] = coma(rf[9], 4)
    r["raf8_10"] = coma(rf[10], 4)
    r["raf8_9_teo"] = coma(2.0 ** -7, 4)
    r["raf8_10_teo"] = coma(2.0 ** -8, 4)
    r["eth_bits"] = coma(1500 * 8)
    # síntesis
    for d, cl in (("34a-uart", "a"), ("34b-spi", "b"), ("34c-crc", "c")):
        try:
            s = ev(d)["sintesis"]
        except FileNotFoundError:
            continue
        for f in ("ice40", "ecp5", "gowin", "xilinx", "intel", "efinix", "gatemate", "nexus"):
            if f in s and "recursos" in s[f]:
                r[f"lut_{cl}_{f}"] = coma(s[f]["recursos"]["lut"])
                r[f"ff_{cl}_{f}"] = coma(s[f]["recursos"]["ff"])
                if s[f].get("fmax_mhz") and f != "gowin":
                    r[f"fmax_{cl}_{f}"] = coma(s[f]["fmax_mhz"], 0) + " MHz"
        k = s.get("kria")
        if k and "recursos" in k:
            r[f"kria_{cl}_lut"] = coma(k["recursos"]["lut"])
            r[f"kria_{cl}_ff"] = coma(k["recursos"]["ff"])
            r[f"kria_{cl}_obj"] = f"{k['objetivo_mhz']} MHz"
            r[f"kria_{cl}_wns"] = coma(k["wns_ns"], 2) + " ns"
    # ejercicios
    r["ej1_8n2"] = pct(UART.tolerancia(16, 10))
    r["ej5_inc"] = coma(error_acumulador(12e6)[0])
    os_ok = next(o for o in range(2, 65) if abs(error_divisor(12e6, os_=o)[1]) < UART.tolerancia(o) / 2)
    r["ej5_os"] = coma(os_ok)
    r["ej5_n"] = coma(error_divisor(12e6, os_=os_ok)[0])
    r["ej5_err"] = pct(error_divisor(12e6, os_=os_ok)[1])
    r["ej5_tol"] = pct(UART.tolerancia(os_ok))
    tp = 0.4 / 2e8
    fa = 1 / (2 * (T_FPGA + T_V_FLASH + 2 * tp))
    fb = 1 / (T_FPGA + T_V_FLASH + 2 * tp)
    r["ej6_tp"] = coma(tp * 1e9, 1) + " ns"
    r["ej6_a"] = coma(fa / 1e6, 1) + " MHz"
    r["ej6_b"] = coma(fb / 1e6, 1) + " MHz"
    for k, f in (("a", fa), ("b", fb)):
        d = math.ceil(100e6 / (2 * f))
        r[f"ej6_div_{k}"] = coma(d)
        r[f"ej6_sck_{k}"] = coma(100e6 / (2 * d) / 1e6, 2) + " MHz"
    r["ej7_rmin"] = coma(r_min("Sm"), 0) + " Ω"
    r["ej7_rmax_sm"] = coma(r_max("Sm", 150e-12) / 1e3, 2) + " kΩ"
    r["ej7_rmax_fm"] = coma(r_max("Fm", 150e-12) / 1e3, 2) + " kΩ"
    r["ej7_tr"] = coma(math.log(7 / 3) * 4.7e3 * 150e-12 * 1e9, 0) + " ns"
    p8 = dict(W=8, POLY=0x07, INIT=0, XOROUT=0, REFLEJADO=0)
    a2, b2 = CRC.matrices(2, **p8)
    fa2, fb2 = CRC.filas(a2, 8), CRC.filas(b2, 8)
    r["ej8_a2"] = "; ".join(f"{x:08b}"[::-1] for x in fa2)
    r["ej8_b2"] = "; ".join(f"{x:02b}"[::-1] for x in fb2)
    w2 = [bin(x).count("1") + bin(y).count("1") for x, y in zip(fa2, fb2)]
    r["ej8_pesos"] = ", ".join(str(x) for x in w2)
    r["ej8_luts"] = coma(sum(luts_xor(x, 4) for x in w2))
    p3 = dict(W=3, POLY=0b011, INIT=0, XOROUT=0, REFLEJADO=0)
    _, b3 = CRC.matrices(3, **p3)
    r["ej3_b3"] = "; ".join(f"{x:03b}"[::-1] for x in CRC.filas(b3, 3))
    try:
        e9 = ev("34-e9-crc-32bits")["sintesis"]
        r["ej9_ecp5"] = coma(e9["ecp5"]["recursos"]["lut"])
        r["ej9_xil"] = coma(e9["xilinx"]["recursos"]["lut"])
    except (FileNotFoundError, KeyError):
        pass
    s = ev("34b-spi")["sintesis"]["ecp5"]
    r["sck_max_ecp5"] = coma(s["fmax_mhz"] / 2, 0) + " MHz"
    s = ev("34c-crc")["sintesis"]["ecp5"]
    r["crc_gbps_ecp5"] = coma(8 * s["fmax_mhz"] / 1000, 2) + " Gb/s"
    return r


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
