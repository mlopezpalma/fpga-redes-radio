"""Cifras del capítulo 19 (Procesadores dentro de la FPGA): {=cap19.clave}.

Salen de la evidencia del banco: evidencia/19a-acelerador-wb.json y 19b-soc-picorv32.json (síntesis),
evidencia/trazas/19b-ciclos.json (ciclos e instrucciones que mide el programa con rdcycle y rdinstret)
y evidencia/trazas/19b-soc-bus.json (el bus de la CPU, ciclo a ciclo). Lo demás, de NumPy.
Las funciones las usan también figuras/19_graficas.py y figuras/19_figuras.py.

Uso: python calculos/cap19.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]
EVID = REPO / "evidencia"

# CPI de PicoRV32 con memoria de un ciclo y banco de registros de doble puerto
# (README de YosysHQ/picorv32, «Cycles per Instruction Performance», commit ef203c2)
CPI_README = {"alu": 3, "jal": 3, "load": 5, "store": 5, "branch_taken": 5, "branch_not": 3,
              "jalr": 6}
CPI_MEDIO_README = 4          # «approximately 4», ídem
# bucle de producto_hw (sw/programa.lst): lw, addi, addi, sw, lw, addi, sw, blt (salta)
BUCLE_HW = ["load", "alu", "alu", "store", "load", "alu", "store", "branch_taken"]
# bucle de producto_sw: lb, lb, addi, addi, mul, add, bne (salta); mul aparte
BUCLE_SW = ["load", "load", "alu", "alu", "alu", "branch_taken"]
CARRILES = 4


def _json(ruta):
    return json.loads((EVID / ruta).read_text(encoding="utf-8"))


def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        v = int(v)
        s = f"{abs(v):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(v))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


# ---------------------------------------------------------------- medidas de 19b
def medidas():
    m = _json("trazas/19b-ciclos.json")["medidas"]
    n = np.array([x["n"] for x in m])
    return (n, np.array([x["ciclos_sw"] for x in m]), np.array([x["instr_sw"] for x in m]),
            np.array([x["ciclos_hw"] for x in m]), np.array([x["instr_hw"] for x in m]))


def ajuste():
    """Rectas T = a + b·n por mínimos cuadrados: (a_s, b_s, a_h, b_h)."""
    n, cs, _, ch, _ = medidas()
    b_s, a_s = np.polyfit(n, cs, 1)
    b_h, a_h = np.polyfit(n, ch, 1)
    return a_s, b_s, a_h, b_h


def ganancia(n, a_s, b_s, a_h, b_h):
    return (a_s + b_s * n) / (a_h + b_h * n)


def traza_bus():
    return _json("trazas/19b-soc-bus.json")


def accesos(t=None):
    """Lista de (ciclo de inicio, dirección, escritura) de cada acceso de la CPU al bus."""
    t = t or traza_bus()
    d = t["datos"]
    stb, adr, we = d["wb_stb"], d["wb_adr"], d["wb_we"]
    return [(i, adr[i], we[i]) for i in range(len(stb)) if stb[i] and (i == 0 or not stb[i - 1])]


def ciclos_alu_con_bus():
    """Ciclos entre dos búsquedas seguidas de instrucciones de ALU (direcciones +4, sin dato)."""
    acc = accesos()
    inter = [b[0] - a[0] for a, b in zip(acc, acc[1:])
             if a[1] < 0x800 and b[1] == a[1] + 4]
    vals, cuenta = np.unique(inter, return_counts=True)
    return int(vals[np.argmax(cuenta)])


def delta_bus():
    """Ciclos de más por acceso al bus frente a la memoria de un ciclo del README."""
    return ciclos_alu_con_bus() - CPI_README["alu"]


def ciclos_bucle(clases, accesos_por_iter, delta):
    """CPI_0 de cada instrucción más Δ por cada acceso: ecuación eq:cpi-bus por iteración."""
    return sum(CPI_README[c] for c in clases) + accesos_por_iter * delta


def bits_acumulador(n):
    """Bits con signo que necesita la suma de n productos int8 × int8 en el peor caso."""
    return 16 + math.ceil(math.log2(n)) if n > 1 else 16


def n_max(bits=32):
    """Mayor n cuya suma de productos int8 cabe en `bits` con signo: n·2¹⁴ ≤ 2^(bits−1) − 1."""
    return (2 ** (bits - 1) - 1) // 2 ** 14


def relu8(acc, s):
    return np.clip(np.floor(np.asarray(acc) / 2.0 ** s), 0, 127)


def wishbone_ciclos(n, w=1, segmentado=False, lat=1):
    """Ciclos de n transferencias: clásico con w esperas, o segmentado con latencia lat."""
    return n + lat if segmentado else n * (1 + w)


def sintesis(diseno):
    return _json(f"{diseno}.json")["sintesis"]


# ---------------------------------------------------------------- cifras
def cifras():
    c = {}
    n, cs, is_, ch, ih = medidas()
    a_s, b_s, a_h, b_h = ajuste()
    k = list(n).index(256)
    c["cpi_sw_256"] = coma(cs[k] / is_[k])
    c["cpi_hw_256"] = coma(ch[k] / ih[k])
    c["cpi_readme"] = str(CPI_MEDIO_README)
    c["ciclos_sw_256"] = coma(int(cs[k]))
    c["ciclos_hw_256"] = coma(int(ch[k]))
    c["instr_sw_256"] = coma(int(is_[k]))
    c["instr_hw_256"] = coma(int(ih[k]))
    c["ciclos_sw_4"] = coma(int(cs[0]))
    c["ciclos_hw_4"] = coma(int(ch[0]))
    c["ganancia_4"] = coma(cs[0] / ch[0])
    c["ganancia_256"] = coma(cs[k] / ch[k])
    c["a_s"] = coma(a_s, 0)
    c["b_s"] = coma(b_s, 1)
    c["a_h"] = coma(a_h, 0)
    c["b_h"] = coma(b_h, 2)
    c["b_h_iter"] = coma(b_h * CARRILES, 1)
    c["s_inf"] = coma(b_s / b_h)
    n_eq = (a_h - a_s) / (b_s - b_h)
    c["n_equilibrio"] = coma(n_eq, 1)
    n_mitad = a_h / b_h - 2 * a_s / b_s
    c["n_mitad"] = coma(n_mitad, 1)
    res = np.concatenate([cs - (a_s + b_s * n), ch - (a_h + b_h * n)])
    c["resid_max"] = coma(int(np.max(np.abs(np.round(res)))))
    # bus
    alu = ciclos_alu_con_bus()
    dl = delta_bus()
    c["ciclos_alu_bus"] = str(alu)
    c["cpi_alu_readme"] = str(CPI_README["alu"])
    c["delta"] = str(dl)
    pred_hw = ciclos_bucle(BUCLE_HW, 12, dl)
    c["pred_hw_iter"] = str(pred_hw)
    c["base_hw_iter"] = str(sum(CPI_README[x] for x in BUCLE_HW))
    c["med_hw_iter"] = coma(b_h * CARRILES, 1)
    c["err_hw_iter"] = coma(100 * (b_h * CARRILES - pred_hw) / (b_h * CARRILES), 1) + " %"
    base_sw = sum(CPI_README[x] for x in BUCLE_SW)
    c["base_sw_sin_mul"] = str(base_sw)
    c["mul_deducido"] = coma(b_s - base_sw - 9 * dl, 0)
    c["m_hw"] = coma(12 / 8, 2)
    c["m_sw"] = coma(9 / 7, 2)
    c["cpi_pred_hw"] = coma(pred_hw / 8, 2)
    # el primer acceso al acelerador en la traza
    acc = accesos()
    pr = next(a for a in acc if a[1] == 0x1000_0008)
    c["ciclo_sw_a"] = str(pr[0])
    c["ciclos_totales"] = coma(int(_json("trazas/19b-ciclos.json")["ciclos_totales"]))
    # tiempos a 50 MHz
    f = 50e6
    c["t_sw_256_50"] = coma(cs[k] / f * 1e6, 1) + " µs"
    c["t_hw_256_50"] = coma(ch[k] / f * 1e6, 1) + " µs"
    # acumulador
    c["bits_256"] = str(bits_acumulador(256))
    c["bits_4"] = str(bits_acumulador(4))
    c["n_max_32"] = coma(n_max(32))
    c["prod_max"] = coma(128 * 128)
    c["prod_min"] = coma(-128 * 127)
    # Wishbone: bytes por ciclo
    c["wb_clasico_bpc"] = coma(4 / wishbone_ciclos(1, 1), 0)
    c["wb_seg_64"] = coma(4 * 64 / wishbone_ciclos(64, segmentado=True), 2)
    c["wb_clasico_50"] = coma(4 * 50e6 / 2 / 1e6, 0) + " MB/s"
    c["wb_seg_50"] = coma(4 * 50e6 / 1e6, 0) + " MB/s"
    c["cpu_bpc"] = coma(4 / alu, 2)
    # techo con L carriles por palabra (int4: 8, int2: 16): el bucle cuesta lo mismo por palabra
    for L in (8, 16):
        c[f"s_inf_L{L}"] = coma(b_s / (b_h * CARRILES / L))
    # síntesis
    s_a, s_b = sintesis("19a-acelerador-wb"), sintesis("19b-soc-picorv32")
    for nom, s in (("a", s_a), ("b", s_b)):
        for fam in ("ice40", "ecp5", "gowin", "xilinx", "intel", "efinix", "gatemate", "nexus"):
            if fam in s and "recursos" in s[fam]:
                r = s[fam]["recursos"]
                for rec in ("lut", "ff", "bram", "dsp", "acarreo"):
                    c[f"{rec}_{nom}_{fam}"] = coma(int(r[rec]))
                if s[fam].get("fmax_mhz"):
                    c[f"fmax_{nom}_{fam}"] = coma(s[fam]["fmax_mhz"], 1) + " MHz"
        kr = s.get("kria")
        if kr:
            for rec in ("lut", "ff", "dsp"):
                c[f"{rec}_{nom}_kria"] = coma(int(kr["recursos"][rec]))
            c[f"bram_{nom}_kria"] = coma(float(kr["recursos"]["bram"]), 1)
            c[f"objetivo_{nom}_kria"] = f"{kr['objetivo_mhz']} MHz"
            c[f"wns_{nom}_kria"] = coma(kr["wns_ns"], 3) + " ns"
    if "ecp5" in s_b and "recursos" in s_b["ecp5"]:
        c["lut_cpu_ecp5"] = coma(int(s_b["ecp5"]["recursos"]["lut"]) - int(s_a["ecp5"]["recursos"]["lut"]))
        c["frac_acel_ecp5"] = coma(100 * s_a["ecp5"]["recursos"]["lut"] / s_b["ecp5"]["recursos"]["lut"], 0) + " %"
    c["ff_dif_dsp"] = coma(int(s_a["ecp5"]["recursos"]["ff"]) - int(s_a["ice40"]["recursos"]["ff"]))
    if "ice40" in s_b and "recursos" in s_b["ice40"]:
        c["frac_up5k"] = coma(100 * s_b["ice40"]["recursos"]["lut"] / 5280, 0) + " %"
    # ---- soluciones de los ejercicios
    c["ej_bits_1024"] = str(bits_acumulador(1024))
    c["ej_bits_int4_256"] = str(8 + math.ceil(math.log2(256)))
    c["ej_t_sw_100"] = coma(cs[k] / 100e6 * 1e6, 2) + " µs"
    c["ej_t_hw_100"] = coma(ch[k] / 100e6 * 1e6, 2) + " µs"
    c["ej_neuronas_hw"] = coma(int(50e6 // ch[k]))
    c["ej_neuronas_sw"] = coma(int(50e6 // cs[k]))
    c["ej_s_1024"] = coma(ganancia(1024, a_s, b_s, a_h, b_h))
    c["ej_seg_c64"] = str(wishbone_ciclos(64, segmentado=True))
    c["ej_clas_c64"] = str(wishbone_ciclos(64, 1))
    c["ej_eta_seg_64"] = coma(100 * 64 / wishbone_ciclos(64, segmentado=True), 1) + " %"
    c["ej_mbs_seg_64"] = coma(4 * 64 * 50e6 / wishbone_ciclos(64, segmentado=True) / 1e6, 1) + " MB/s"
    c["ej_cpi_hw_d1"] = coma(ciclos_bucle(BUCLE_HW, 12, 1) / 8, 2)
    c["ej_cpi_hw_d0"] = coma(ciclos_bucle(BUCLE_HW, 12, 0) / 8, 2)
    for acc_, nombre in ((12345, "a"), (-500, "b"), (40000, "c")):
        c[f"ej_relu_{nombre}"] = str(int(relu8(acc_, 8)))
    c["ej_relu_s20"] = str(next(s_ for s_ in range(32) if ((2 ** 20 - 1) >> s_) <= 127))
    c["ej_bits_arbol_int4"] = str(8 + 3)
    c["ej_n90"] = str(next(k for k in range(1, 100) if k / wishbone_ciclos(k, segmentado=True) > 0.9))
    libres = 4096 - 480 - 256                         # RAM − programa − pila
    c["ej_libres"] = coma(libres)
    c["ej_pares"] = coma(libres // 2)
    # memoria de 4 KiB en bloques de 4 kbit (iCE40) y de 18 kbit (ECP5)
    c["ej_bram_ice40"] = str(math.ceil(4096 * 8 / 4096))
    c["ej_bram_ecp5"] = str(math.ceil(4096 * 8 / 18432))
    # instrucción propia por PCPI: lw, lw, dot4 (4 ciclos), add, addi, addi, blt; 9 accesos
    ciclos_pcpi = (2 * CPI_README["load"] + 4 + 3 * CPI_README["alu"] + CPI_README["branch_taken"]
                   + 9 * dl)
    c["ej_pcpi_base"] = str(ciclos_pcpi - 9 * dl)
    c["ej_pcpi_iter"] = str(ciclos_pcpi)
    c["ej_pcpi_bh"] = coma(ciclos_pcpi / CARRILES, 2)
    c["ej_pcpi_sinf"] = coma(b_s / (ciclos_pcpi / CARRILES))
    return c


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
