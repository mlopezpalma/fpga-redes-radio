"""Cifras del capítulo 52 (Arquitecturas de aceleradores): {=cap52.clave}.

Fuentes de los datos que no salen de un cálculo (verificadas el 2026-12-19):
  - AMD DS987 rev. 1.6 (2026), Kria K26 SOM: 1248 DSP, 144 BRAM de 36 Kb, 64 UltraRAM de 288 Kb,
    4 GB de DDR4 de 64 bits a 2400 Mb/s por patilla (los mismos datos que calculos/cap01.py).
  - AMD WP486 v1.0.1 (2017): dos MAC de 8 bits con un operando común en un DSP48E2; 1,75 veces más
    MAC por DSP en la práctica (8 DSP hacen 14 MAC).
  - Lattice FPGA-DS-02012-3.4 (2025), tabla 1.1: LFE5U-25 con 28 multiplicadores de 18 × 18 y
    56 EBR de 18 kb (1008 kb).
  - Colorlight i5 v7.0: SDRAM EM638325-6H de 32 bits y 8 MB (repositorio wuxx/Colorlight-FPGA-Projects y
    litex_boards/platforms/colorlight_i5.py). El reloj de 125 MHz es una HIPÓTESIS del capítulo.
El resto sale de los modelos (hdl/52a-sistolico/modelo.py), de los ciclos medidos en el banco
(evidencia/trazas/52a-*.json) y de la síntesis (evidencia/52a-sistolico.json).

Uso: python calculos/cap52.py → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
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

# ---------------------------------------------------------------- datos con fuente
K26_DSP, K26_BRAM36, K26_URAM = 1248, 144, 64          # DS987
K26_DDR_BITS, K26_DDR_MTS = 64, 2400                   # DS987
ECP5_MULT, ECP5_EBR = 28, 56                           # FPGA-DS-02012, LFE5U-25F
SDRAM_BITS, SDRAM_MHZ = 32, 125                        # Colorlight i5; 125 MHz es una hipótesis
WP486 = 1.75                                           # MAC de 8 bits por DSP48E2 (WP486)
F_KRIA = 300e6     # el reloj del ejemplo del capítulo 1 (y el objetivo que el banco pide a Vivado)


def _modelo():
    spec = importlib.util.spec_from_file_location("modelo_52a", REPO / "hdl/52a-sistolico/modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


M = _modelo()


def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def pct(v, dec=1):
    return coma(100 * v, dec) + " %"


def gops(v, dec=1):
    return coma(v / 1e9, dec) + "·10⁹ op/s"


# ---------------------------------------------------------------- fórmulas del capítulo
def ciclos_capa(M_, K, B, pm=1, pk=1, pb=1):
    """{eq:ciclos}: ciclos de una capa densa con P = pm·pk·pb MAC."""
    return math.ceil(B / pb) * math.ceil(M_ / pm) * math.ceil(K / pk)


def utilizacion(M_, K, B, pm=1, pk=1, pb=1):
    return M_ * K * B / (pm * pk * pb * ciclos_capa(M_, K, B, pm, pk, pb))


def ocupacion_os(N, K, R=M.R):
    """{eq:ocupacion} para un solo producto (o ΣK si se pasa la suma)."""
    return K / (K + 2 * (N - 1) + R)


def ocupacion_ws(N, B):
    """{eq:ws}: N ciclos de carga de pesos, B vectores y 2N − 2 de llenado y vaciado."""
    return B / (B + 3 * N - 2)


def i_densa(M_, K, B, bw=1, bx=1, by=1):
    """{eq:i-densa}: operaciones por byte de una capa densa (bytes por dato: bw, bx, by)."""
    return 2 * M_ * K * B / (M_ * K * bw + B * K * bx + B * M_ * by)


def i_conv(H, Wd, ci, co, k, b=1):
    """{eq:i-conv}: convolución k × k, salida H × Wd con 'same' (entrada del mismo tamaño)."""
    ops = 2 * H * Wd * ci * co * k * k
    return ops / (b * (k * k * ci * co + H * Wd * ci + H * Wd * co))


def i_tile(n, T, bc=1):
    """{eq:tiling}: producto n × n por bloques de T × T de C; A y B de 1 byte, C de bc bytes."""
    return 2 * T * n / (2 * n + T * bc)


def roofline(I, pi, beta):
    return np.minimum(pi, beta * np.asarray(I, dtype=float))


def t_capa(ops, Q, pi, beta):
    """{eq:t-capa}: tiempo de una capa, el mayor del cómputo y del tráfico."""
    return max(ops / pi, Q / beta)


# ---------------------------------------------------------------- máquinas
PI_K26 = 2 * K26_DSP * F_KRIA
BETA_K26 = K26_DDR_BITS / 8 * K26_DDR_MTS * 1e6
S_K26_BRAM = K26_BRAM36 * 36 * 1024 / 8                 # bytes
S_K26_URAM = K26_URAM * 288 * 1024 / 8
S_ECP5 = ECP5_EBR * 18 * 1024 / 8
BETA_ECP5 = SDRAM_BITS / 8 * SDRAM_MHZ * 1e6


def evidencia():
    return json.loads((EVID / "52a-sistolico.json").read_text(encoding="utf-8"))


def f_ecp5():
    """Reloj de la ECP5: la Fmax que da nextpnr para 52a, en Hz."""
    return evidencia()["sintesis"]["ecp5"]["fmax_mhz"] * 1e6


def pi_ecp5():
    return 2 * ECP5_MULT * f_ecp5()


def ciclos_medidos(N):
    return json.loads((EVID / "trazas" / f"52a-ciclos-n{N}.json").read_text(encoding="utf-8"))


def flujo_medido(N):
    return json.loads((EVID / "trazas" / f"52a-flujo-n{N}.json").read_text(encoding="utf-8"))


# capas de ejemplo: (nombre, operaciones, bytes)
def capas():
    d1 = (2 * 128 * 784, 128 * 784 + 784 + 128)
    d64 = (2 * 128 * 784 * 64, 128 * 784 + 64 * 784 + 64 * 128)
    cg = (2 * 56 * 56 * 64 * 64 * 9, 9 * 64 * 64 + 56 * 56 * 64 * 2)
    cp = (2 * 28 * 28 * 8 * 16 * 9, 9 * 8 * 16 + 28 * 28 * 8 + 28 * 28 * 16)
    return {"densa B = 1": d1, "densa B = 64": d64, "conv 3×3, 64 canales": cg, "conv 3×3, 8 → 16": cp}


def cifras():
    r = {}
    # paralelismo
    r["ej_ciclos_100_16"] = coma(ciclos_capa(100, 1, 1, pm=16))
    r["u_100_16"] = pct(utilizacion(100, 1, 1, pm=16))
    r["u_100_10"] = pct(utilizacion(100, 1, 1, pm=10))
    r["mnist_ops"] = coma(2 * 128 * 784)
    r["mnist_ciclos_16"] = coma(ciclos_capa(128, 784, 1, pm=16))
    r["acc_784"] = str(M.bits_acumulador(8, 784))
    r["acc_256"] = str(M.bits_acumulador(8, 256))
    r["acc_16"] = str(M.bits_acumulador(8, 16))
    r["arbol_64"] = str(math.ceil(math.log2(64)))
    # array sistólico
    r["lat_n4_k16"] = coma(M.latencia(4, 16))
    r["ult_mac_n4_k16"] = coma(M.ciclo_mac(3, 3, 15))
    r["u_n4_k4"] = pct(ocupacion_os(4, 4))
    r["u_n4_k4_ideal"] = pct(4 / (4 + 6))
    r["u_n32_k32"] = pct(ocupacion_os(32, 32))
    r["u_lim"] = pct(1 / 3, 1)
    for N in (4, 8):
        c = ciclos_medidos(N)
        r[f"lat_med_n{N}"] = ", ".join(coma(v) for v in c["latencia"][:4])
        r[f"lat_k40_n{N}"] = coma(c["latencia"][-1])
        r[f"nk_n{N}"] = str(len(c["K"]))
        f = flujo_medido(N)
        r[f"flujo_q_n{N}"] = str(len(f["K"]))
        r[f"flujo_sk_n{N}"] = coma(sum(f["K"]))
        r[f"flujo_ciclos_n{N}"] = coma(f["ciclos"])
        r[f"flujo_u_n{N}"] = pct(sum(f["K"]) / f["ciclos"])
        r[f"flujo_form_n{N}"] = coma(M.ciclos_flujo(N, f["K"]))
    r["ws_n4_b1"] = pct(ocupacion_ws(4, 1))
    r["ws_n4_b64"] = pct(ocupacion_ws(4, 64))
    r["ws_n256_b1"] = pct(ocupacion_ws(256, 1), 2)
    r["ws_n256_b2048"] = pct(ocupacion_ws(256, 2048))
    r["regs_pe"] = str(2 * 8 + 3 * 2 + 16 + 2 * 24 + 1)
    # intensidad
    r["i_d1"] = coma(i_densa(128, 784, 1))
    r["i_d64"] = coma(i_densa(128, 784, 64), 1)
    r["i_dlim"] = coma(2 * 128 * 784 / (784 + 128), 1)
    cs = capas()
    r["i_cg"] = coma(i_conv(56, 56, 64, 64, 3), 0)
    r["i_cp"] = coma(i_conv(28, 28, 8, 16, 3), 0)
    r["i_c1"] = coma(i_conv(56, 56, 64, 64, 1), 0)
    r["cg_ops"] = coma(cs["conv 3×3, 64 canales"][0] / 1e6, 0) + "·10⁶"
    r["cg_kb"] = coma(cs["conv 3×3, 64 canales"][1] / 1024, 0) + " KiB"
    r["i_t32"] = coma(i_tile(1024, 32), 1)
    r["i_t128"] = coma(i_tile(1024, 128), 1)
    # máquinas
    r["pi_k26"] = gops(PI_K26)
    r["pi_k26_x2"] = gops(2 * PI_K26)
    r["pi_k26_wp"] = gops(WP486 * PI_K26)
    r["codo_k26_wp"] = coma(WP486 * PI_K26 / BETA_K26, 1) + " op/B"
    r["beta_k26"] = coma(BETA_K26 / 1e9, 1) + " GB/s"
    r["codo_k26"] = coma(PI_K26 / BETA_K26, 1) + " op/B"
    r["codo_k26_x2"] = coma(2 * PI_K26 / BETA_K26, 1) + " op/B"
    r["n_max_k26"] = str(math.isqrt(K26_DSP))
    r["n_max_ecp5"] = str(math.isqrt(ECP5_MULT))
    r["n_max_ecp5_85"] = str(math.isqrt(156))          # LFE5U-85: 156 multiplicadores (FPGA-DS-02012)
    r["ff_sesgo_n4"] = coma(4 * 3 // 2 * 8)
    r["lat_k7_n4"] = coma(M.latencia(4, 7))
    r["ff_pe"] = coma(2 * 24)
    r["s_k26_bram"] = coma(S_K26_BRAM / 1024, 0) + " KiB"
    r["s_k26_uram"] = coma(S_K26_URAM / 1024 ** 2, 2) + " MiB"
    r["s_ecp5"] = coma(S_ECP5 / 1024, 0) + " KiB"
    r["t_max_k26"] = str(math.isqrt(int(S_K26_BRAM / 4)))
    r["t_max_ecp5"] = str(math.isqrt(int(S_ECP5 / 4)))
    r["beta_ecp5"] = coma(BETA_ECP5 / 1e9, 2) + " GB/s"
    r["sdram"] = f"{SDRAM_BITS} bits a {SDRAM_MHZ} MHz"
    try:
        fe = f_ecp5()
        r["f_ecp5"] = coma(fe / 1e6, 0) + " MHz"
        r["pi_ecp5"] = gops(pi_ecp5(), 2)
        r["codo_ecp5"] = coma(pi_ecp5() / BETA_ECP5, 1) + " op/B"
        r["t_min_ecp5"] = str(math.ceil(pi_ecp5() / BETA_ECP5))
        r["pi_52a_ecp5"] = gops(2 * 16 * fe, 2)
    except (FileNotFoundError, KeyError, TypeError):
        pass
    r["t_min_k26"] = str(math.ceil(PI_K26 / BETA_K26))
    # tiempos de las capas en la Kria
    ops, Q = cs["densa B = 1"]
    r["d1_kb"] = coma(Q / 1024, 0) + " KiB"
    r["d1_t_mem"] = coma(Q / BETA_K26 * 1e6, 2) + " µs"
    r["d1_t_cmp"] = coma(ops / PI_K26 * 1e6, 2) + " µs"
    r["d1_frac"] = pct(i_densa(128, 784, 1) * BETA_K26 / PI_K26)
    ops, Q = cs["conv 3×3, 64 canales"]
    r["cg_t"] = coma(t_capa(ops, Q, PI_K26, BETA_K26) * 1e6, 0) + " µs"
    r["cg_t_mem"] = coma(Q / BETA_K26 * 1e6, 1) + " µs"
    # 52a en la Kria
    r["pi_52a_k26"] = gops(2 * 16 * F_KRIA, 1)
    r["beta_52a_k26"] = coma(2 * 4 * F_KRIA / 1e9, 1) + " GB/s"
    r["frac_52a_k26"] = pct(16 / K26_DSP, 2)
    # ejercicios
    r["ej5_ciclos_10"] = coma(ciclos_capa(128, 784, 1, pm=10))
    r["ej5_u_10"] = pct(utilizacion(128, 784, 1, pm=10))
    r["ej5_ciclos_12"] = coma(ciclos_capa(128, 784, 1, pm=12))
    r["ej5_u_12"] = pct(utilizacion(128, 784, 1, pm=12))
    try:
        r["ej5_t_16"] = coma(ciclos_capa(128, 784, 1, pm=16) / f_ecp5() * 1e6, 1) + " µs"
    except (FileNotFoundError, KeyError, TypeError):
        pass
    r["ej7_n16_ciclos"] = coma(288 + 2 * 15 + M.R)
    r["ej7_n16_u"] = pct(288 / (288 + 2 * 15 + M.R))
    r["ej7_k12_n4"] = coma(M.latencia(4, 12))
    r["ej12_int8"] = str(M.bits_acumulador(8, 4608))
    r["ej12_int4"] = str(M.bits_acumulador(4, 4608))
    r["ej4_lim"] = coma(9 * 64)
    import random                       # el flujo del banco de soluciones/52-e10-ocupacion (semilla 10)
    rng = random.Random(10)
    ks = [rng.randint(7, 16) for _ in range(24)]
    r["ej10_sk"] = coma(sum(ks))
    r["ej10_total"] = coma(M.ciclos_flujo(4, ks))
    r["ej10_u"] = pct(M.ocupacion(4, ks), 2)
    r["d1_bytes"] = coma(cs["densa B = 1"][1])
    r["cg_bytes"] = coma(cs["conv 3×3, 64 canales"][1])
    r["cg_ops_n"] = coma(cs["conv 3×3, 64 canales"][0])
    r["cg_t_cmp"] = coma(cs["conv 3×3, 64 canales"][0] / PI_K26 * 1e6, 0) + " µs"
    r["ej3_t32_c4"] = coma(i_tile(1024, 32, bc=4), 1)
    r["ej9_lat_k7"] = coma(7 + 1 + 5 + M.R)
    r["ej2_os_b1"] = pct(ocupacion_os(4, 4))
    r["ws_n16_b16"] = pct(ocupacion_ws(16, 16))
    # camino crítico de la ECP5 (nextpnr, guardado en evidencia/caminos/)
    try:
        import re
        t = (EVID / "caminos" / "52a-sistolico-ecp5.txt").read_text(encoding="utf-8")
        logica = [float(x) for x in re.findall(r"logic\s+([\d.]+)", t)]
        r["mult_ecp5"] = coma(max(logica), 2) + " ns"
        m = re.search(r"([\d.]+) ns logic, ([\d.]+) ns routing", t)
        r["rut_ecp5"] = coma(float(m.group(2)), 2) + " ns"
    except FileNotFoundError:
        pass
    # síntesis
    try:
        ev = evidencia()["sintesis"]
        for fam, s in ev.items():
            if "recursos" in s:
                for rec, v in s["recursos"].items():
                    r[f"{rec}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
            if s.get("fmax_mhz") and fam in ("ice40", "ecp5"):
                r[f"fmax_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
        k = ev.get("kria", {})
        if "recursos" in k:
            r["ff_dif_kria"] = coma(ev["ecp5"]["recursos"]["ff"] - k["recursos"]["ff"])
        if "wns_ns" in k:
            r["wns_kria"] = coma(k["wns_ns"], 2) + " ns"
            r["objetivo_kria"] = coma(k["objetivo_mhz"]) + " MHz"
    except (FileNotFoundError, KeyError):
        pass
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
