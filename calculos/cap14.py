"""Cifras del capítulo 14 (Intel/Altera: Quartus y Cyclone): {=cap14.clave}.

Todo sale de aquí: del modelo de hdl/14a-avalon-mm (que se ejecuta ciclo a ciclo), de la evidencia del
banco (evidencia/14a-avalon-mm.json y las de las soluciones) y de las hojas de datos citadas en el capítulo
(formas de los bloques M9K y M10K). Las funciones las usan también figuras/14_graficas.py y 14_figuras.py.

Uso: python calculos/cap14.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True   # importar el modelo no debe dejar __pycache__ en hdl/

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))


def _modelo(ruta):
    spec = importlib.util.spec_from_file_location("modelo_" + ruta.replace("/", "_").replace("-", "_"),
                                                  REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


DIV = _modelo("hdl/14a-avalon-mm")
DOS = _modelo("soluciones/14-e10-divisor-dos-bits")


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, int):
        s = f"{abs(v):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(v))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


# ---------------------------------------------------------------- Avalon: caudal y latencia
def caudal(f_mhz, w_bits, espera):
    """Ecuación eq:caudal: MB/s de un agente que pide `espera` ciclos de waitrequest por transferencia."""
    return f_mhz * (w_bits / 8) / (1 + espera)


def ciclos_lecturas(n, L, segmentada=True):
    """Ecuación eq:segmentada: ciclos para n lecturas con latencia fija L."""
    return n + L if segmentada else n * (1 + L)


# ---------------------------------------------------------------- el divisor, ejecutado ciclo a ciclo
def ciclos_division(mod=DIV, W=32, a=4_000_000_000, d=7):
    """Ciclos de reloj de una división completa vista desde el anfitrión: escribir el dividendo, escribir
    el divisor, leer el cociente (con su espera) y recibir el dato. Ejecuta el modelo del diseño."""
    m = mod.Divisor(W)
    n = 0
    for adr, rd, wr, dato in [(2, 0, 1, a), (3, 0, 1, d), (4, 1, 0, 0)]:
        while m.flanco(adr, rd, wr, dato):
            n += 1
        n += 1
    n += 1                      # latencia de lectura: el dato llega un ciclo después
    assert m.readdata == a // d
    return n


def espera(k, W=32):
    return DIV.ciclos_espera(k, W)


# ---------------------------------------------------------------- bloques de memoria (eq:02:bloques)
# Formas (profundidad, anchura) de cada bloque en modo de doble puerto simple, de las hojas de datos.
FORMAS = {
    "M9K": [(8192, 1), (4096, 2), (2048, 4), (1024, 9), (512, 18), (256, 36)],
    "M10K": [(8192, 1), (4096, 2), (2048, 5), (1024, 10), (512, 20), (256, 40)],
    "18 kbit": [(16384, 1), (8192, 2), (4096, 4), (2048, 9), (1024, 18), (512, 36)],
}


def bloques(D, W, tipo):
    return min(math.ceil(D / d) * math.ceil(W / w) for d, w in FORMAS[tipo])


# ---------------------------------------------------------------- PLL (eq:02:pll con los rangos de Intel)
def pll(f_in, f_obj, vco=(600, 1300), pfd=(5, 325), mmax=512, nmax=512, cmax=512):
    """Mejor f_in·M/(N·C) entera para f_obj, con el VCO f_in·M/N y el comparador f_in/N en su ventana
    (Cyclone IV Device Datasheet, tabla 1-25; Cyclone V Device Datasheet, tabla 31)."""
    mejor = None
    for n in range(1, nmax + 1):
        if not pfd[0] <= f_in / n <= pfd[1]:
            continue
        for c in range(1, cmax + 1):
            m = round(f_obj * n * c / f_in)
            if not 1 <= m <= mmax or not vco[0] <= f_in * m / n <= vco[1]:
                continue
            f = f_in * m / (n * c)
            if mejor is None or abs(f - f_obj) < abs(mejor[0] - f_obj) - 1e-12:
                mejor = (f, m, n, c)
    return mejor


# ---------------------------------------------------------------- evidencia del banco
def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def cifras():
    c = {}
    # caudal de Avalon a 50 MHz y 32 bits
    for w in (0, 1, 3):
        c[f"caudal_w{w}"] = coma(caudal(50, 32, w), 0) + " MB/s"
    c["caudal_128"] = coma(caudal(50, 128, 0), 0) + " MB/s"
    # lecturas segmentadas
    c["lect_seg_8"] = str(ciclos_lecturas(8, 1))
    c["lect_bas_8"] = str(ciclos_lecturas(8, 1, False))
    c["efic_seg_8"] = coma(100 * 8 / ciclos_lecturas(8, 1), 0) + " %"
    # división de ejemplo (W = 8)
    q, r, tray = DIV.divide(100, 7, 8)
    c["ej_q"], c["ej_r"] = str(q), str(r)
    c["ej_tray"] = ", ".join(str(x) for x in tray)
    # espera y ciclos por división
    c["espera_k1"] = str(espera(1))
    c["espera_k1_w16"] = str(espera(1, 16))
    n32 = ciclos_division()
    c["ciclos_div"] = str(n32)
    c["div_por_s_50"] = coma(50 / n32, 2) + " millones"
    c["t_div_50"] = coma(1000 * n32 / 50, 0) + " ns"
    c["t_calc_50"] = coma(1000 * 32 / 50, 0) + " ns"
    c["ciclos_arm_eq"] = str(round(32 / 50 * 800))        # W/f a 50 MHz en ciclos de un ARM a 800 MHz
    n2 = ciclos_division(DOS)
    c["ciclos_div_dos"] = str(n2)
    # ejercicios
    c["ej4_128_100"] = coma(caudal(100, 128, 0), 0) + " MB/s"
    c["ej4_128_100_w1"] = coma(caudal(100, 128, 1), 0) + " MB/s"
    c["ej4_32_100"] = coma(caudal(100, 32, 0), 0) + " MB/s"
    c["ej4_veces"] = coma(caudal(100, 128, 1) / caudal(100, 32, 0), 1)
    c["ej6_t36"] = coma(1000 * n32 / 50, 0) + " ns"
    c["ej6_tdiv_200"] = coma(3 * 200 + 1000 * 32 / 50, 0) + " ns"
    c["ej6_tdiv_200_w16"] = coma(3 * 200 + 1000 * 16 / 50, 0) + " ns"
    c["ej6_frac"] = coma(100 * 600 / (3 * 200 + 1000 * 32 / 50), 0) + " %"
    c["ej6_tdiv_inf"] = coma(3 * 200.0, 0) + " ns"
    c["ciclos_div_w16"] = str(ciclos_division(W=16, a=60000, d=7))
    c["t_div_w16"] = coma(1000 * ciclos_division(W=16, a=60000, d=7) / 50, 0) + " ns"
    # PLL: 50 MHz → 148,5 MHz (HDMI 1080p) en Cyclone IV y en Cyclone V de grado I7
    for clave, vco in [("c4", (600, 1300)), ("c5", (600, 1600))]:
        f, m, n, cc = pll(50, 148.5, vco)
        c[f"pll_{clave}"] = f"M = {m}, N = {n}, C = {cc}"
        c[f"pll_{clave}_f"] = coma(f, 4) + " MHz"
        c[f"pll_{clave}_err"] = coma(1e6 * (f - 148.5) / 148.5, 0) + " ppm"
        c[f"pll_{clave}_vco"] = coma(50 * m / n, 1) + " MHz"
    # bloques de memoria
    for D, W in [(1024, 20), (256, 40), (1024, 16)]:
        for t, clave in [("M9K", "m9k"), ("M10K", "m10k"), ("18 kbit", "b18")]:
            c[f"bl_{clave}_{D}x{W}"] = str(bloques(D, W, t))
    # evidencia de 14a y de las soluciones
    ev = evidencia("14a-avalon-mm")["sintesis"]
    for fam in ("ice40", "ecp5", "gowin", "xilinx", "intel", "efinix", "gatemate", "nexus"):
        r = ev[fam]["recursos"]
        for k in ("lut", "ff", "acarreo", "bram", "dsp"):
            c[f"{k}_{fam}"] = coma(int(r[k]))
        if ev[fam].get("fmax_mhz") and fam != "gowin":   # la de Gowin en nextpnr no es fiable
            c[f"fmax_{fam}"] = coma(ev[fam]["fmax_mhz"], 1) + " MHz"
    if "kria" in ev:
        k = ev["kria"]
        c["lut_kria"], c["ff_kria"] = coma(k["recursos"]["lut"]), coma(k["recursos"]["ff"])
        c["objetivo_kria"] = f"{k['objetivo_mhz']} MHz"
        c["wns_kria"] = coma(k["wns_ns"], 3) + " ns"
    celdas = ev["intel"]["celdas"]
    c["intel_alut"] = coma(sum(v for t, v in celdas.items() if "ALUT" in t))
    c["intel_alut_arit"] = coma(sum(v for t, v in celdas.items() if "ALUT_ARITH" in t))
    c["intel_ff"] = coma(sum(v for t, v in celdas.items() if t.startswith("MISTRAL_FF")))
    s2 = evidencia("14-e10-divisor-dos-bits")["sintesis"]
    for fam in ("ecp5", "ice40"):
        c[f"dos_fmax_{fam}"] = coma(s2[fam]["fmax_mhz"], 1) + " MHz"
        c[f"dos_lut_{fam}"] = coma(int(s2[fam]["recursos"]["lut"]))
    f1, f2 = ev["ecp5"]["fmax_mhz"], s2["ecp5"]["fmax_mhz"]
    c["tcalc_fmax_1"] = coma(1000 * 32 / f1, 0) + " ns"
    c["tcalc_fmax_2"] = coma(1000 * 16 / f2, 0) + " ns"
    c["dos_lut_intel"] = coma(int(s2["intel"]["recursos"]["lut"]))
    s9 = evidencia("14-e9-contador-64")["sintesis"]
    c["c64_lut_ecp5"] = coma(int(s9["ecp5"]["recursos"]["lut"]))
    c["c64_ff_ecp5"] = coma(int(s9["ecp5"]["recursos"]["ff"]))
    c["c64_fmax_ecp5"] = coma(s9["ecp5"]["fmax_mhz"], 1) + " MHz"
    return c


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
