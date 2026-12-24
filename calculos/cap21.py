"""Cifras del capítulo 21 (Bloques de los fabricantes y diseños propios): {=cap21.clave}.

Salen de hdl/21a-pwm-axil/registros.yaml (el mapa), de la evidencia del banco
(evidencia/21a-pwm-axil.json y evidencia/trazas/21a-ciclos.json), del banco de la
solución 21-e9 (ciclos por el puente Wishbone), del desensamblado sw/pwm_rv32.lst
y de las medidas del capítulo 19 (Δ del bus de PicoRV32, recursos de 19a y 19b).
Lo marcado SUPUESTO es un dato de ejemplo, no una medida: el texto lo dice.
Las funciones las usan figuras/21_graficas.py y figuras/21_figuras.py.

Uso: python calculos/cap21.py  → imprime un JSON {clave: "texto ya formateado"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
EVID = REPO / "evidencia"
D21A = REPO / "hdl" / "21a-pwm-axil"
sys.path.insert(0, str(REPO))
sys.path.insert(0, str(D21A))
from calculos import cap19 as C19  # noqa: E402
import genera  # noqa: E402

PENDIENTE = "a sintetizar"
FAMILIAS = ["ice40", "ecp5", "gowin", "xilinx", "intel", "efinix", "gatemate", "nexus",
            "kria"]
# PicoRV32: ciclos con memoria ideal (README, como en cap19) del bucle de sondeo
# de pwm_espera_fin (sw/pwm_rv32.lst): lw, addi, andi, beqz tomado
BUCLE_SONDEO = ["load", "alu", "alu", "branch_taken"]
ACCESOS_SONDEO = 5          # 4 búsquedas y la carga de ESTADO
# AXI DMA en modo simple (PG021): DMACR, SA y LENGTH, y una lectura de estado
K_DMA = 4
L_DMA = 16                  # SUPUESTO: ciclos de latencia del DMA hasta el primer dato
F_SOC = 50e6                # reloj del SoC de 19b
# coste de llevar un bloque a P familias (SUPUESTO, horas de ejemplo)
H_DISENO, H_INTEGRA, H_PORTA = 40.0, 8.0, 2.0


def coma(v, dec=2):
    return C19.coma(v, dec)


def _json(ruta):
    p = EVID / ruta
    return json.loads(p.read_text(encoding="utf-8")) if p.is_file() else None


# ---------------------------------------------------------------- PWM
def f_pwm(f_reloj, presc, periodo):
    return f_reloj / ((presc + 1) * (periodo + 1))


def bits_resolucion(f_reloj, f, w=16):
    """Bits efectivos log2(PERIODO+1) con PRESC = 0, sin pasar de w."""
    return min(math.log2(f_reloj / f), w)


def presc_minimo(f_reloj, f, w=16):
    """Menor PRESC con el que PERIODO+1 = f_reloj/((PRESC+1) f) cabe en w bits."""
    return max(0, math.ceil(f_reloj / (f * (1 << w))) - 1)


# ---------------------------------------------------------------- multiplexor
def entradas_por_lut(k):
    """Mayor m con m datos + log2 m selección ≤ k: 2 en LUT4, 4 en LUT6."""
    m = 1
    while 2 * m + math.log2(2 * m) <= k:
        m *= 2
    return m


def luts_mux(n, k, w=1):
    """LUT de un multiplexor n:1 de w bits en árbol de LUT-k: w·⌈(n−1)/(m−1)⌉."""
    m = entradas_por_lut(k)
    return w * math.ceil(max(n - 1, 0) / (m - 1))


def fuentes_por_bit(mapa=None):
    """Para cada bit b de RDATA, cuántos registros dan un valor que no es 0 fijo."""
    mapa = mapa or genera.lee(D21A / "registros.yaml")
    n = [0] * 32
    for r in mapa["registros"]:
        for c in r["campos"]:
            for b in range(c["lsb"], c["msb"] + 1):
                if c["acceso"] != "const" or c["reset"] >> (b - c["lsb"]) & 1:
                    n[b] += 1
    return n


def luts_lectura(k, mapa=None):
    return sum(luts_mux(nb, k) for nb in fuentes_por_bit(mapa) if nb > 1)


# ---------------------------------------------------------------- tiempos
def t_acceso(c_m, c_e, s, f):
    """T = (c_m + c_e + 2 s)/f: maestro, esclavo y s etapas registradas."""
    return (c_m + c_e + 2 * s) / f


def ciclos_sondeo(delta=None):
    delta = C19.delta_bus() if delta is None else delta
    return sum(C19.CPI_README[x] for x in BUCLE_SONDEO) + ACCESOS_SONDEO * delta


def t_registros(n, t_a):
    return n * t_a


def t_dma(n, t_a, f=F_SOC, k=K_DMA, lat=L_DMA):
    return k * t_a + (n + lat) / f


def n_cruce(t_a, f=F_SOC, k=K_DMA, lat=L_DMA):
    return (k * t_a + lat / f) / (t_a - 1 / f)


def carga_sondeo(lat_media, t_s):
    """Fracción de CPU que gasta un sondeo periódico con latencia media dada."""
    return t_s / (2 * (lat_media - t_s))


def coste_familias(p, h_d=H_DISENO, h_i=H_INTEGRA, h_p=H_PORTA):
    """(horas con el IP de cada fabricante, horas con el bloque propio)."""
    return p * h_i, h_d + p * h_p


def ciclos_palabra_cpu():
    """Ciclos que gasta PicoRV32 (19b) por palabra llevada a un registro: bucle de 19a."""
    _, _, _, b_h = C19.ajuste()
    return b_h * C19.CARRILES / 2          # dos palabras (A y B) por vuelta


def sintesis(diseno):
    ev = _json(f"{diseno}.json")
    return (ev or {}).get("sintesis", {})


def recurso(diseno, fam, rec):
    s = sintesis(diseno).get(fam, {})
    return s.get("recursos", {}).get(rec)


# ---------------------------------------------------------------- cifras
def cifras():
    c = {}
    mapa = genera.lee(D21A / "registros.yaml")
    regs = mapa["registros"]
    c["n_registros"] = str(len(regs))
    c["n_campos"] = str(sum(len(r["campos"]) for r in regs))
    c["bytes_mapa"] = str(1 << mapa["ancho_direccion"])
    bits = {a: sum(cc["ancho"] for r in regs for cc in r["campos"] if cc["acceso"] == a)
            for a in genera.ACCESOS}
    c["bits_rw"] = str(bits["rw"] + bits["w1c"])
    lineas = {k: len(v.splitlines()) for k, v in genera.generados().items()}
    c["lineas_yaml"] = str(len((D21A / "registros.yaml").read_text().splitlines()))
    c["lineas_regs_v"] = str(lineas["rtl/pwm_regs.v"])
    c["lineas_h"] = str(lineas["sw/pwm_regs.h"])
    c["lineas_xml"] = str(lineas["ipxact/pwm_axil.xml"])
    c["lineas_generadas"] = str(sum(lineas.values()))

    # PWM
    c["pwm_1k_presc"] = str(presc_minimo(100e6, 1e3))
    pp = presc_minimo(100e6, 1e3)
    c["pwm_1k_periodo"] = coma(int(round(100e6 / (1e3 * (pp + 1)))) - 1)
    c["pwm_1k_bits"] = coma(math.log2(100e6 / (1e3 * (pp + 1))), 1)
    c["pwm_20k_bits_25"] = coma(bits_resolucion(25e6, 20e3), 1)
    c["pwm_20k_bits_100"] = coma(bits_resolucion(100e6, 20e3), 1)
    c["pwm_20k_pasos_25"] = coma(int(25e6 / 20e3))
    c["pwm_20k_pasos_27"] = coma(int(27e6 / 20e3))
    c["pwm_20k_bits_27"] = coma(bits_resolucion(27e6, 20e3), 1)
    c["pwm_banco_ciclos"] = str(3 * 10)
    c["pwm_banco_f"] = coma(f_pwm(100e6, 2, 9) / 1e6, 2) + " MHz"

    # multiplexor de lectura
    fb = fuentes_por_bit(mapa)
    c["fuentes_bit0"] = str(fb[0])
    c["fuentes_max"] = str(max(fb))
    c["lut_mux_k4"] = str(luts_lectura(4, mapa))
    c["lut_mux_k6"] = str(luts_lectura(6, mapa))
    c["mux16_k4"] = str(luts_mux(16, 4))
    c["mux16_k6"] = str(luts_mux(16, 6))
    c["mux9_k4"] = str(luts_mux(9, 4))
    c["mux9_k6"] = str(luts_mux(9, 6))

    # latencias medidas
    ci = _json("trazas/21a-ciclos.json")
    ce, cl = ci["escritura"], ci["lectura"]
    c["ciclos_escritura"], c["ciclos_lectura"] = str(ce), str(cl)
    c["t_escritura_100"] = coma(ce * 10) + " ns"
    c["t_lectura_100"] = coma(cl * 10) + " ns"
    c["ciclos_puente_wb"] = "4"       # banco de soluciones/21-e9-puente-wb (aserción)
    dl = C19.delta_bus()
    c["delta19"] = str(dl)
    lw = C19.CPI_README["load"] + 2 * dl
    c["ciclos_lw_19b"] = str(lw)
    c["t_lw_19b"] = coma(lw / F_SOC * 1e9, 0) + " ns"
    c["t_lectura_3etapas_100"] = coma(t_acceso(0, cl, 3, 100e6) * 1e9, 0) + " ns"

    # sondeo
    cs = ciclos_sondeo()
    c["ciclos_sondeo_base"] = str(sum(C19.CPI_README[x] for x in BUCLE_SONDEO))
    c["ciclos_sondeo"] = str(cs)
    t_s = cs / F_SOC
    c["t_sondeo_50"] = coma(t_s * 1e6, 2) + " µs"
    c["carga_10us"] = coma(100 * carga_sondeo(10e-6, t_s), 1) + " %"
    c["carga_100us"] = coma(100 * carga_sondeo(100e-6, t_s), 2) + " %"
    c["periodo_sondeo_10us"] = coma(2 * (10e-6 - t_s) * 1e6, 1) + " µs"

    # registros o flujo
    cpw = ciclos_palabra_cpu()
    c["ciclos_palabra_cpu"] = coma(cpw, 1)
    t_a = cpw / F_SOC
    c["t_palabra_cpu"] = coma(t_a * 1e9, 0) + " ns"
    c["caudal_cpu"] = coma(4 * F_SOC / cpw / 1e6, 1) + " MB/s"
    c["caudal_flujo"] = coma(4 * F_SOC / 1e6, 0) + " MB/s"
    c["n_cruce"] = coma(n_cruce(t_a), 1)
    c["n_cruce_ent"] = str(math.ceil(n_cruce(t_a)))
    c["k_dma"], c["l_dma"] = str(K_DMA), str(L_DMA)
    c["ganancia_1024"] = coma(t_registros(1024, t_a) / t_dma(1024, t_a), 1)
    c["ganancia_inf"] = coma(t_a * F_SOC, 1)

    # coste por familias (SUPUESTO)
    c["h_d"], c["h_i"], c["h_p"] = (coma(H_DISENO, 0), coma(H_INTEGRA, 0),
                                    coma(H_PORTA, 0))
    c["p_cruce"] = coma(H_DISENO / (H_INTEGRA - H_PORTA), 1)
    c["p_cruce_ent"] = str(math.ceil(H_DISENO / (H_INTEGRA - H_PORTA)))

    # recursos: 19 (medidos) y 21a (cuando el Orquestador lo sintetice)
    lut19b, lut19a = recurso("19b-soc-picorv32", "ecp5", "lut"), recurso(
        "19a-acelerador-wb", "ecp5", "lut")
    c["lut_19b_ecp5"] = coma(int(lut19b))
    c["lut_cpu19_ecp5"] = coma(int(lut19b - lut19a))
    c["lut_19b_kria"] = coma(int(recurso("19b-soc-picorv32", "kria", "lut")))
    for fam in FAMILIAS:
        for rec in ("lut", "ff", "bram", "dsp"):
            v = recurso("21a-pwm-axil", fam, rec)
            c[f"{rec}_21a_{fam}"] = PENDIENTE if v is None else coma(int(v))
        fm = sintesis("21a-pwm-axil").get(fam, {}).get("fmax_mhz")
        c[f"fmax_21a_{fam}"] = PENDIENTE if fm is None else coma(fm, 0) + " MHz"
    l21 = recurso("21a-pwm-axil", "ecp5", "lut")
    c["frac_21a_soc"] = (PENDIENTE if l21 is None else
                         coma(100 * l21 / (lut19b - lut19a + l21), 0) + " %")
    c["ff_cota"] = str(ff_cota(mapa))
    c["ff_nucleo"] = str(8 + 16 + 4)       # p, cuenta y pwm_o de pwm_nucleo.v
    c.update(soluciones())
    return c


def soluciones():
    """Cifras de soluciones/21.md (los datos son los de los enunciados)."""
    s = {}
    s["s1_p"] = coma(60 / (10 - 4), 1)
    t_a = ciclos_palabra_cpu() / F_SOC
    s["s4_n8"] = coma(n_cruce(t_a, k=8), 1)
    s["s4_n4"] = coma(n_cruce(t_a), 1)
    pr = presc_minimo(50e6, 20e3)
    n1 = int(round(50e6 / (20e3 * (pr + 1))))
    s["s5_presc"], s["s5_periodo"] = str(pr), coma(n1 - 1)
    s["s5_bits"] = coma(math.log2(n1), 1)
    for d in (10, 33, 90):
        cmp = round(d / 100 * n1)
        s[f"s5_cmp{d}"] = coma(cmp)
        s[f"s5_d{d}"] = coma(100 * cmp / n1, 2) + " %"
    s["s5_f8"] = coma(50e6 / 256 / 1e3, 1) + " kHz"
    t = {"cpu": 6 / 200e6, "puente": 2 * 3 / 100e6, "etapas": 2 * 2 / 100e6,
         "esclavo": 2 / 100e6}
    tt = sum(t.values())
    for k, v in t.items():
        s[f"s6_{k}"] = coma(v * 1e9, 0) + " ns"
    s["s6_total"] = coma(tt * 1e9, 0) + " ns"
    s["s6_frac"] = coma(100 * t["puente"] / tt, 0) + " %"
    s["s6_lecturas"] = coma(1 / tt / 1e6, 2) + " millones"
    cs = ciclos_sondeo()
    s["s7_ts25"] = coma(cs / 25e6 * 1e6, 2) + " µs"
    s["s7_ts100"] = coma(cs / 100e6 * 1e6, 2) + " µs"
    ts = cs / 50e6
    s["s7_tp"] = coma(2 * (5e-6 - ts) * 1e6, 2) + " µs"
    s["s7_carga"] = coma(100 * carga_sondeo(5e-6, ts), 1) + " %"
    s["s7_irq"] = coma(100 * 1000 * 200 / 50e6, 1) + " %"
    return s


def ff_cota(mapa):
    """Biestables a mano: campos rw/w1c, canal de escritura y de lectura, núcleo."""
    campos = sum(cc["ancho"] for r in mapa["registros"] for cc in r["campos"]
                 if cc["acceso"] in ("rw", "w1c"))
    aw = mapa["ancho_direccion"] - 2
    bus = 2 + aw + 32 + 4 + 2 + 1 + 32 + 1     # aw_ok, w_ok, aw_reg, w_dato, w_strb,
    nucleo = 8 + 16 + 4                         # bvalid+bresp, rvalid, rdata, rresp
    return campos + bus + nucleo


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
