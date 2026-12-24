"""Cifras del capítulo 23 (Buses externos: USB, PCIe, CAN y QSPI): {=cap23.clave}.

Salen de los modelos de hdl/23a-usb-linea y hdl/23b-can, de la evidencia del banco (evidencia/22*.json y los
barridos de tolerancia de evidencia/trazas/) o de fórmulas con datos de normas y hojas de datos, cuya fuente va
al lado de cada constante. Las figuras importan este módulo.

Uso: python calculos/cap23.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
EVID = REPO / "evidencia"


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


USB = _modelo("23a-usb-linea")
CAN = _modelo("23b-can")


def coma(v, dec=2):
    if isinstance(v, int):
        s = f"{abs(v):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(v))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def pct(v, dec=2):
    return coma(100 * v, dec) + " %"


# ---------------------------------------------------------------- datos de normas y hojas de datos
FS_BPS = 12e6          # USB 2.0, 7.1.11
HS_BPS = 480e6         # USB 2.0, cap. 7
TRAMA_S = 1e-3         # trama FS de 1 ms; microtrama HS de 125 µs (USB 2.0, 5.3.3 y 8.4.3)
MICRO_S = 125e-6
SOBRE_BULK_FS = 13     # bytes de protocolo por transacción bulk o interrupt FS (tablas 5-9 y 5-7)
SOBRE_ISO_FS = 9       # isócrona FS (tabla 5-4)
SOBRE_BULK_HS = 55     # bulk HS (tabla 5-10): a verificar
ULPI_MHZ, ULPI_BITS = 60, 8          # USB3300, DS00001783C
FT232H_MBS = 40                      # FT232H, FT_000288 v1.9: FIFO síncrono hasta 40 MB/s
FT601_MHZ, FT601_BITS = 100, 32      # FT601 (FT_001118): a verificar en la hoja oficial
UART_BAUD = 115_200
# PCIe: bytes de entramado por TLP sin ECRC (WP350; Gen3 con el token STP de 4 bytes)
PCIE = {  # generación: (GT/s por carril, eficiencia del código, entramado + LCRC en bytes)
    1: (2.5, 8 / 10, 1 + 2 + 4 + 1), 2: (5.0, 8 / 10, 1 + 2 + 4 + 1),
    3: (8.0, 128 / 130, 4 + 4), 4: (16.0, 128 / 130, 4 + 4)}
CAB3, CAB4 = 12, 16    # cabecera de 3 o 4 palabras dobles
CREDITO = 16           # bytes por crédito de datos
# QSPI: W25Q128JV (rev. C, 2018): 03h a 50 MHz sin espera; 0Bh, 3Bh, 6Bh con 8 ciclos de espera; EBh con
# dirección por 4 líneas (6 ciclos) + 2 de modo + 4 de espera; hasta 133 MHz
QSPI_MODOS = {  # nombre: (instrucción, f máx en MHz, ciclos de orden, de dirección, de espera, líneas de datos)
    "03h (1-1-1)": (0x03, 50, 8, 24, 0, 1), "0Bh (1-1-1)": (0x0B, 133, 8, 24, 8, 1),
    "3Bh (1-1-2)": (0x3B, 133, 8, 24, 8, 2), "6Bh (1-1-4)": (0x6B, 133, 8, 24, 8, 4),
    "EBh (1-4-4)": (0xEB, 133, 8, 6, 6, 4)}
UP5K_BITS = 833_288          # iCE40 UP5K, FPGA-TN-02001 tabla 9.2
ECP5_25_BITS = 5.42e6        # LFE5U-25F sin comprimir (TN1260 según una fuente secundaria): a verificar
ECP5_MCLK = (2.4e6, 62e6)    # MCLK por defecto y máximo nominal (FPGA-DS-02012, tabla 2.16)
# CAN de los diseños
BRP, TSEG1, TSEG2, SJW = 2, 6, 3, 2
PROP, PS1, PS2 = 3, 3, 3
NBT = 1 + TSEG1 + TSEG2
F_CLK = 50e6


# ---------------------------------------------------------------- USB
def relleno_teo_usb(k=6):
    return 1 / (2 ** (k + 1) - 2)


def relleno_teo_can(k=5):
    return 1 / (2 ** k - 2)


def relleno_sim(f, n_bits=20_000, semilla=22):
    rng = random.Random(semilla)
    b = [rng.getrandbits(1) for _ in range(n_bits)]
    return (len(f(b)) - n_bits) / n_bits


def rellena_usb_k(bits, k):
    sal, unos = [], 0
    for b in bits:
        sal.append(b)
        unos = unos + 1 if b else 0
        if unos == k:
            sal.append(0)
            unos = 0
    return sal


def rellena_can_k(bits, k):
    sal, ultimo, n = [], None, 0
    for b in bits:
        sal.append(b)
        n = n + 1 if b == ultimo else 1
        ultimo = b
        if n == k:
            sal.append(1 - b)
            ultimo, n = 1 - b, 1
    return sal


def caudal_trama(P, sobre, bps=FS_BPS, t=TRAMA_S, relleno=1.0, max_por_trama=None):
    """Bytes útiles por segundo: transacciones enteras por trama × carga, con un factor de relleno."""
    bytes_trama = bps * t / 8
    n = math.floor(bytes_trama / ((P + sobre) * relleno))
    if max_por_trama:
        n = min(n, max_por_trama)
    return n * P / t, n


def tolerancia_medida(nombre="23a-usb-tolerancia"):
    d = json.loads((EVID / "trazas" / f"{nombre}.json").read_text())
    por = {}
    for fila in d["filas"]:
        por.setdefault(fila[0], []).append(fila[-1])
    buenos = sorted(e for e, v in por.items() if all(v))
    return por, min(buenos), max(buenos)


# ---------------------------------------------------------------- PCIe
def eta_pcie(P, gen=2, cab=CAB3):
    gt, cod, ent = PCIE[gen]
    return cod * P / (P + cab + ent)


def caudal_pcie(P, gen=2, carriles=1, cab=CAB3):
    gt = PCIE[gen][0]
    return gt * 1e9 * carriles * eta_pcie(P, gen, cab) / 8      # bytes/s


def caudal_creditos(cd, t_rt, enlace):
    """Cota por créditos: no se pueden tener en vuelo más de 16·cd bytes durante un viaje de ida y vuelta."""
    return min(enlace, CREDITO * cd / t_rt)


# ---------------------------------------------------------------- CAN
def bits_can(n, peor=True):
    return CAN.bits_sin_relleno(n) + (CAN.relleno_peor(n) if peor else 0)


def max_relleno_modelo(n, ensayos=3000, semilla=3):
    """Mayor relleno encontrado en el modelo con patrones que alternan rachas de 4 y 5 bits, y al azar."""
    rng = random.Random(semilla)
    mejor = 0
    cands = [(0, [0x00] * n), (0, [0xF0] * n), (0x7FF, [0xFF] * n), (0, [0x0F] * n), (0x3E0, [0x78] * n)]
    cands += [(rng.randrange(2048), [rng.randrange(256) for _ in range(n)]) for _ in range(ensayos)]
    for ident, d in cands:
        mejor = max(mejor, len(CAN.rellena(CAN.con_crc(ident, n, d))) - (34 + 8 * n))
    return mejor


def separacion_flancos(bits):
    """Mayor número de bits entre dos flancos de recesivo a dominante en una secuencia del bus."""
    pos = [i for i in range(1, len(bits)) if bits[i - 1] == 1 and bits[i] == 0]
    return max(b - a for a, b in zip(pos, pos[1:]))


# ---------------------------------------------------------------- QSPI
def t_lectura(N, modo):
    _, fmhz, c_ord, c_dir, c_esp, lineas = QSPI_MODOS[modo]
    ciclos = c_ord + c_dir + c_esp + 8 * N / lineas
    return ciclos / (fmhz * 1e6)


def caudal_qspi(N, modo):
    return N / t_lectura(N, modo)


def ev(d):
    return json.loads((EVID / f"{d}.json").read_text())


def sintesis(r, diseno, cl):
    try:
        s = ev(diseno).get("sintesis", {})
    except FileNotFoundError:
        s = {}
    for f in ("ice40", "ecp5", "gowin", "xilinx", "intel", "efinix", "gatemate", "nexus"):
        if f in s and "recursos" in s[f]:
            r[f"lut_{cl}_{f}"] = coma(s[f]["recursos"]["lut"])
            r[f"ff_{cl}_{f}"] = coma(s[f]["recursos"]["ff"])
            r[f"fmax_{cl}_{f}"] = (coma(s[f]["fmax_mhz"], 0) + " MHz") if s[f].get("fmax_mhz") and \
                f != "gowin" else "sin rutado abierto"
        else:
            r[f"lut_{cl}_{f}"] = r[f"ff_{cl}_{f}"] = r[f"fmax_{cl}_{f}"] = "a sintetizar"
    k = s.get("kria")
    if k and "recursos" in k:
        r[f"kria_{cl}_lut"] = coma(k["recursos"]["lut"])
        r[f"kria_{cl}_obj"] = f"{k['objetivo_mhz']} MHz"
    else:
        r[f"kria_{cl}_lut"] = r[f"kria_{cl}_obj"] = "a sintetizar"
    if "ice40" in s and "recursos" in s["ice40"]:
        r[f"pct_{cl}_ice40"] = pct(s["ice40"]["recursos"]["lut"] / 5280, 1)
    else:
        r[f"pct_{cl}_ice40"] = "a sintetizar"


def cifras():
    r = {}
    # relleno
    r["relleno_usb_peor"] = pct(1 / 6, 1)
    r["relleno_can_peor"] = pct(1 / 4, 0)
    r["relleno_usb_medio"] = pct(relleno_teo_usb(), 2)
    r["relleno_can_medio"] = pct(relleno_teo_can(), 2)
    r["relleno_usb_sim"] = pct(relleno_sim(USB.rellena), 2)
    r["relleno_can_sim"] = pct(relleno_sim(CAN.rellena), 2)
    # tolerancia del receptor USB
    pos, neg = USB.tolerancia(4, 2, 7)
    r["tol_usb_pos"] = pct(pos, 2)
    r["tol_usb_neg"] = pct(neg, 2)
    p1, n1 = USB.tolerancia(4, 1, 7)
    r["tol_usb_s1_pos"] = pct(p1, 2)
    r["tol_usb_s1_neg"] = pct(n1, 2)
    r["tol_usb_ventana"] = pct(pos + neg, 2)
    _, lo, hi = tolerancia_medida()
    r["tol_usb_med_pos"] = pct(hi, 2)
    r["tol_usb_med_neg"] = pct(-lo, 2)
    r["tol_usb_margen"] = coma(neg / 0.0025, 0)
    # caudal USB
    c, n = caudal_trama(64, SOBRE_BULK_FS)
    r["bulk_fs_n"] = coma(n)
    r["bulk_fs_bytes"] = coma(n * 64)
    r["bulk_fs_mbs"] = coma(c / 1e6, 3) + " MB/s"
    r["bulk_fs_ef"] = pct(c * 8 / FS_BPS, 1)
    c7, n7 = caudal_trama(64, SOBRE_BULK_FS, relleno=7 / 6)
    r["bulk_fs_peor_n"] = coma(n7)
    r["bulk_fs_peor_mbs"] = coma(c7 / 1e6, 3) + " MB/s"
    c8, n8 = caudal_trama(8, SOBRE_BULK_FS)
    r["bulk_fs_8_kbs"] = coma(c8 / 1e3, 0) + " kB/s"
    r["int_fs_kbs"] = coma(64 / TRAMA_S / 1e3, 0) + " kB/s"
    r["int_hid_kbs"] = coma(8 / TRAMA_S / 1e3, 0) + " kB/s"
    r["iso_fs_mbs"] = coma(1023 / TRAMA_S / 1e6, 3) + " MB/s"
    r["iso_fs_ef"] = pct((1023 + SOBRE_ISO_FS) / (FS_BPS * TRAMA_S / 8), 0)
    ch, nh = caudal_trama(512, SOBRE_BULK_HS, bps=HS_BPS, t=MICRO_S)
    r["bulk_hs_n"] = coma(nh)
    r["bulk_hs_mbs"] = coma(ch / 1e6, 1) + " MB/s"
    r["uart_kbs"] = coma(UART_BAUD / 10 / 1e3, 1) + " kB/s"
    r["cdc_frente_uart"] = coma(c / (UART_BAUD / 10), 0)
    r["ulpi_mbps"] = coma(ULPI_MHZ * ULPI_BITS) + " Mb/s"
    r["ft232h_mbs"] = f"{FT232H_MBS} MB/s"
    r["ft232h_frente_bulk"] = coma(FT232H_MBS * 1e6 / ch, 2)
    r["ft601_mbs"] = coma(FT601_MHZ * FT601_BITS // 8) + " MB/s"
    r["bit_hs_ns"] = coma(1e9 / HS_BPS, 2) + " ns"
    r["g2x1_256"] = coma(caudal_pcie(256, 2, 1) / 1e6, 0) + " MB/s"
    r["bit_fs_ns"] = coma(1e9 / FS_BPS, 2) + " ns"
    r["trama_fs_bytes"] = coma(int(FS_BPS * TRAMA_S / 8))
    r["micro_hs_bytes"] = coma(int(HS_BPS * MICRO_S / 8))
    # PCIe
    for P in (64, 128, 256, 512, 4096):
        r[f"eta_g2_{P}"] = pct(eta_pcie(P, 2), 1)
        r[f"eta_g3_{P}"] = pct(eta_pcie(P, 3), 1)
    r["eta_g2_4dw_256"] = pct(eta_pcie(256, 2, CAB4), 1)
    r["ent_g12"] = coma(PCIE[1][2] + CAB3)
    r["ent_g3"] = coma(PCIE[3][2] + CAB3)
    r["g2x4_256"] = coma(caudal_pcie(256, 2, 4) / 1e9, 2) + " GB/s"
    r["g2x4_bruto"] = coma(5e9 * 4 / 8 / 1e9, 1) + " GB/s"
    r["g3x4_256"] = coma(caudal_pcie(256, 3, 4) / 1e9, 2) + " GB/s"
    r["g1x1_128"] = coma(caudal_pcie(128, 1, 1) / 1e6, 0) + " MB/s"
    enl = caudal_pcie(256, 2, 4)
    t_rt = 1e-6
    r["cred_necesarios"] = coma(math.ceil(enl * t_rt / CREDITO))
    r["cred_bytes_vuelo"] = coma(int(round(enl * t_rt)))
    r["cred_32_gbs"] = coma(caudal_creditos(32, t_rt, enl) / 1e9, 3) + " GB/s"
    r["lectura_dw"] = coma(4096 // 4)
    # CAN
    for n in (0, 1, 8):
        r[f"can_bits_{n}"] = coma(bits_can(n, False))
        r[f"can_peor_{n}"] = coma(bits_can(n, True))
        r[f"can_rell_{n}"] = coma(CAN.relleno_peor(n))
    r["can_rell_mod_8"] = coma(max_relleno_modelo(8))
    r["can_t8_500k_us"] = coma(bits_can(8) / 500e3 * 1e6, 0) + " µs"
    r["can_ef_8"] = pct(64 / bits_can(8), 1)
    r["can_ef_8_medio"] = pct(64 / (bits_can(8, False) + (34 + 64) * relleno_teo_can()), 1)
    r["can_tramas_s_500k"] = coma(int(500e3 // bits_can(8)))
    r["can_nbt"] = coma(NBT)
    r["can_tq_ns"] = coma(BRP / F_CLK * 1e9, 0) + " ns"
    r["can_bit_ns"] = coma(NBT * BRP / F_CLK * 1e9, 0) + " ns"
    r["can_kbps"] = coma(F_CLK / (BRP * NBT) / 1e6, 1) + " Mb/s"
    r["can_pm"] = pct((1 + TSEG1) / NBT, 0)
    t1, t2 = CAN.tolerancia(PS1, PS2, SJW, NBT)
    r["can_tol1"] = pct(t1, 2)
    r["can_tol2"] = pct(t2, 2)
    r["can_tol_rel"] = pct(2 * min(t1, t2), 1)
    por, lo, hi = tolerancia_medida("23b-can-tolerancia")
    r["can_tol_med"] = pct(min(hi, -lo), 2)
    r["can_tol_falla"] = pct(min(hi, -lo) + 0.0025, 2)
    try:
        e10 = json.loads((EVID / "trazas" / "23-e10-can-sjw1.json").read_text())
        r["can_tol_sjw1_med"] = pct(e10["limite"], 2)
    except FileNotFoundError:
        r["can_tol_sjw1_med"] = "a medir"
    r["can_tol_sjw1_teo"] = pct(2 * CAN.tolerancia(PS1, PS2, 1, NBT)[1], 2)
    t1b, t2b = CAN.tolerancia(4, 4, 4, 10)
    r["can_tol_b_1"] = pct(t1b, 2)
    r["can_tol_b_2"] = pct(t2b, 2)
    bus = CAN.trama(0x0F0, 8, [0xF0] * 8)
    r["can_sep_f0"] = coma(separacion_flancos(bus[:-10]))
    L = separacion_flancos(bus[:-10])
    r["can_tol_l"] = pct(SJW / (L * NBT), 2)
    r["can_tol_l_ef"] = pct((SJW - 0.5) / (L * NBT), 2)
    r["can_brp_500k"] = coma(int(F_CLK / (500e3 * NBT)))
    # QSPI
    for modo in QSPI_MODOS:
        k = modo.split()[0][:2].lower()
        r[f"qspi_{k}_256"] = coma(caudal_qspi(256, modo) / 1e6, 1) + " MB/s"
        r[f"qspi_{k}_max"] = coma(QSPI_MODOS[modo][1] * QSPI_MODOS[modo][5] / 8, 1) + " MB/s"
        r[f"qspi_{k}_4"] = coma(caudal_qspi(4, modo) / 1e6, 1) + " MB/s"
    r["qspi_eb_ciclos_4"] = coma(int(8 + 6 + 6 + 8 * 4 / 4))
    r["up5k_kb"] = coma(UP5K_BITS // 8)
    r["up5k_t_24"] = coma(UP5K_BITS / ECP5_MCLK[0] * 1e3, 0) + " ms"
    r["ecp5_t_24"] = coma(ECP5_25_BITS / ECP5_MCLK[0], 2) + " s"
    r["ecp5_t_62"] = coma(ECP5_25_BITS / ECP5_MCLK[1] * 1e3, 0) + " ms"
    r["ecp5_t_62x4"] = coma(ECP5_25_BITS / (4 * ECP5_MCLK[1]) * 1e3, 0) + " ms"
    # síntesis
    sintesis(r, "23a-usb-linea", "a")
    sintesis(r, "23b-can", "b")
    # ejercicios
    r["ej_tol_n8_pos"] = pct(USB.tolerancia(8, 4, 7)[0], 2)
    r["ej_tol_n8_neg"] = pct(USB.tolerancia(8, 4, 7)[1], 2)
    c32, n32 = caudal_trama(32, SOBRE_BULK_FS)
    r["ej_bulk32_n"] = coma(n32)
    r["ej_bulk32_kbs"] = coma(c32 / 1e3, 0) + " kB/s"
    r["ej_g1x1_64"] = pct(eta_pcie(64, 1), 1)
    r["ej_g1x1_64_mbs"] = coma(caudal_pcie(64, 1, 1) / 1e6, 0) + " MB/s"
    r["ej_g3x8_512"] = coma(caudal_pcie(512, 3, 8) / 1e9, 2) + " GB/s"
    r["ej_can_1m_8"] = coma(bits_can(8) / 1e6 * 1e6, 0) + " µs"
    r["ej_can_carga"] = pct(100 * bits_can(8) / 500e3, 1)   # 100 tramas/s a 500 kb/s
    r["ej_qspi_1mb"] = coma(1 << 20) + " bytes"
    r["ej_qspi_t_eb"] = coma(t_lectura(1 << 20, "EBh (1-4-4)") * 1e3, 2) + " ms"
    r["ej_qspi_t_03"] = coma(t_lectura(1 << 20, "03h (1-1-1)") * 1e3, 1) + " ms"
    # ejercicio 1 c): probabilidad de que 512 bits al azar no lleven relleno (cadena con estado absorbente)
    p = [1.0] + [0.0] * 5
    for _ in range(512):
        q = [0.0] * 6
        for c, v in enumerate(p):
            q[0] += v / 2
            if c < 5:
                q[c + 1] += v / 2
        p = q
    r["ej1_sin_relleno"] = pct(sum(p), 2)
    r["ej1_poisson"] = pct(math.exp(-512 * relleno_teo_usb()), 2)
    r["ej_tol_n8_ventana"] = pct(7 / 56, 1)
    r["ej4_tol"] = pct(CAN.tolerancia(4, 4, 4, 16)[1], 2)
    c7, n7 = caudal_trama(32, SOBRE_BULK_FS, relleno=7 / 6)
    r["ej5_rho_n"] = coma(n7)
    r["ej5_rho_kbs"] = coma(c7 / 1e3, 0) + " kB/s"
    r["ej5_adc_kbs"] = coma(200e3 * 2 / 1e3, 0) + " kB/s"
    r["ej6_perdida"] = coma(100 * (eta_pcie(256, 2) - eta_pcie(256, 2, CAB4)), 1) + " puntos"
    r["ej7_trt_64"] = coma(64 * CREDITO / caudal_pcie(256, 2, 4) * 1e9, 0) + " ns"
    r["ej12_24"] = coma(2e6 * 24 / 8 / 1e6, 0) + " MB/s"
    r["ej12_32"] = coma(2e6 * 32 / 8 / 1e6, 0) + " MB/s"
    return r


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
