"""Cifras del capítulo 1 (Qué es una FPGA y cuándo gana a un procesador): {=cap01.clave}.

Fuentes de los datos que no salen de un cálculo (verificadas el 2026-12-19):
  - Horowitz (2014), ISSCC, fig. 1.1.9: energías en 45 nm a 0,9 V (suma de 32 bits 0,1 pJ, instrucción 70 pJ…).
  - Kuon y Rose (2007), IEEE TCAD 26(2): FPGA frente a ASIC en 90 nm, área ×35 (×18 con bloques duros),
    retardo ×3–4 y potencia dinámica ×14.
  - AMD DS987 v1.2 (2022), Kria K26 SOM: 1248 DSP, 117 120 LUT, A53 a 1333 MHz, DDR4 de 64 bits a 2400 Mb/s.
  - Sipeed, wiki de la Tang Nano 9K: GW1NR-9, 8640 LUT4, 20 multiplicadores de 18 × 18, oscilador de 27 MHz.
  - La CPU de escritorio (Intel Core i7-11700KF) se mide aquí: `python calculos/cap01.py --medir` escribe
    evidencia/01-cpu.json (producto de matrices, copia de memoria y retraso de una tarea periódica).
El resto sale de la evidencia del banco (evidencia/01a-contador-led.json, 01a-tang-nano-9k.txt) o de NumPy.

Uso: python calculos/cap01.py → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path

import numpy as np

REPO = Path(__file__).resolve().parents[1]
EVID = REPO / "evidencia"

# ---------------------------------------------------------------- datos con fuente
HOROWITZ = {   # pJ, 45 nm, 0,9 V (Horowitz 2014, fig. 1.1.9)
    "suma 8 bits": 0.03, "suma 32 bits": 0.1, "producto 8 bits": 0.2, "producto 32 bits": 3.1,
    "suma CF 16 bits": 0.4, "suma CF 32 bits": 0.9, "producto CF 16 bits": 1.1, "producto CF 32 bits": 3.7,
}
E_INSTRUCCION = 70.0        # pJ por instrucción de un procesador en orden sencillo (ibíd.)
E_ICACHE, E_REGISTROS = 25.0, 6.0
E_CACHE_32K = 20.0          # pJ por lectura de 64 bits de una caché de 32 kB
E_DRAM = (1300.0, 2600.0)   # pJ por acceso de 64 bits a DRAM
KUON_POTENCIA = 14          # potencia dinámica FPGA / ASIC (Kuon y Rose 2007)
KUON_AREA, KUON_AREA_DUROS = 35, 18
K26_DSP, K26_LUT, K26_A53_MHZ = 1248, 117120, 1333
K26_DDR_BITS, K26_DDR_MTS = 64, 2400
TN9K_MULT, TN9K_LUT, TN9K_MHZ = 20, 8640, 27.0

# ---------------------------------------------------------------- hipótesis del ejemplo (las dice el texto)
F_FPGA = 300e6          # frecuencia de trabajo supuesta en la Kria (la que pide el banco a Vivado)
F_CPU = K26_A53_MHZ * 1e6
NUCLEOS, IPC = 4, 1.0   # cuatro A53 y una MAC por ciclo y núcleo (supuesto optimista sin SIMD)
TAPS = 64               # FIR de 64 coeficientes: 64 MAC por muestra
T_LOG, T_REG = 10e-9, 0.5e-9   # retardo de la lógica sin segmentar y sobrecoste de un registro (ejemplo)


def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


# ---------------------------------------------------------------- modelos del capítulo
def t_cpu(n, n_ins, ipc=IPC, f=F_CPU, nucleos=1):
    return n * n_ins / (ipc * nucleos * f)


def t_fpga(n, p=1, lat=8, f=F_FPGA):
    return (lat + np.ceil(n / p) - 1) / f


def segmentado(L, t_log=T_LOG, t_reg=T_REG):
    """Frecuencia y latencia con L etapas: f = 1/(t_log/L + t_reg), latencia = L/f."""
    f = 1 / (t_log / L + t_reg)
    return f, L / f


def amdahl(p, s, c=0.0):
    return 1 / ((1 - p) + p / s + c)


def roofline(I, pi, beta):
    return np.minimum(pi, beta * I)


def energia_cpu(e_op, lanes=1):
    return E_INSTRUCCION / lanes + e_op


def energia_fpga(e_op):
    return KUON_POTENCIA * e_op


# ---------------------------------------------------------------- medidas de la CPU de escritorio
PERIODICA_C = r"""
#define _GNU_SOURCE
#include <stdio.h>
#include <time.h>
int main(void) {
    struct timespec t, a;
    const long periodo = 1000000;  /* 1 ms */
    clock_gettime(CLOCK_MONOTONIC, &t);
    for (int i = 0; i < 20000; i++) {
        t.tv_nsec += periodo;
        if (t.tv_nsec >= 1000000000) { t.tv_nsec -= 1000000000; t.tv_sec++; }
        clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &t, NULL);
        clock_gettime(CLOCK_MONOTONIC, &a);
        printf("%ld\n", (a.tv_sec - t.tv_sec) * 1000000000L + (a.tv_nsec - t.tv_nsec));
    }
    return 0;
}
"""


def medir():
    """Mide el i7-11700KF de este ordenador y guarda evidencia/01-cpu.json (se ejecuta una vez)."""
    n = 4096
    a = np.random.default_rng(1).random((n, n), dtype=np.float32)
    b = a.T.copy()
    mejor = 1e9
    for _ in range(5):
        t0 = time.perf_counter()
        a @ b
        mejor = min(mejor, time.perf_counter() - t0)
    gflops = 2 * n ** 3 / mejor / 1e9
    x = np.ones(1 << 26, dtype=np.float32)   # 256 MiB
    y = np.empty_like(x)
    mejor = 1e9
    for _ in range(8):
        t0 = time.perf_counter()
        np.copyto(y, x)
        mejor = min(mejor, time.perf_counter() - t0)
    gbs = 2 * x.nbytes / mejor / 1e9          # lee y escribe
    with tempfile.TemporaryDirectory() as d:
        (Path(d) / "p.c").write_text(PERIODICA_C)
        subprocess.run(["gcc", "-O2", "-o", f"{d}/p", f"{d}/p.c"], check=True)
        retrasos = [int(v) for v in subprocess.run([f"{d}/p"], capture_output=True, text=True).stdout.split()]
    cpu = next((l.split(":")[1].strip() for l in Path("/proc/cpuinfo").read_text().splitlines()
                if l.startswith("model name")), "?")
    carga = os.getloadavg()[0]
    (EVID / "01-cpu.json").write_text(json.dumps({
        "cpu": cpu, "hilos": os.cpu_count(), "carga_1min": round(carga, 1), "fecha": time.strftime("%Y-%m-%d"),
        "gflops_f32_matmul": round(gflops, 1), "gbs_copia": round(gbs, 2),
        "retraso_ns": retrasos}) + "\n", encoding="utf-8")


def cpu_medida():
    return json.loads((EVID / "01-cpu.json").read_text(encoding="utf-8"))


def evidencia(nombre):
    return json.loads((EVID / f"{nombre}.json").read_text(encoding="utf-8"))


def tang_nano_9k():
    t = (EVID / "01a-tang-nano-9k.txt").read_text(encoding="utf-8")
    num = lambda pat: int(re.search(pat, t).group(1))   # noqa: E731
    return {"lut": num(r"LUT4:\s+(\d+)"), "alu": num(r"ALU:\s+(\d+)"), "dff": num(r"DFF:\s+(\d+)"),
            "fmax": float(re.findall(r"Max frequency[^:]*:\s+([\d.]+) MHz", t)[-1]),
            "bytes": num(r"led.fs:\s+(\d+)")}


# ---------------------------------------------------------------- cifras
def cifras():
    c = {}
    # --- ejemplo del FIR
    ns_cpu = t_cpu(1, TAPS, nucleos=NUCLEOS) * 1e9
    c["fir_ns_cpu"] = coma(ns_cpu) + " ns"
    c["fir_mss_cpu"] = coma(1e3 / ns_cpu, 1) + " MS/s"
    c["fir_mss_fpga"] = coma(F_FPGA / 1e6, 0) + " MS/s"
    c["fir_mac_s"] = coma(TAPS * F_FPGA / 1e9, 1) + "·10⁹ MAC/s"
    c["fir_dsp_pct"] = coma(100 * TAPS / K26_DSP, 1) + " %"
    c["fir_s"] = coma(TAPS * F_FPGA / (IPC * NUCLEOS * F_CPU), 1)
    c["fir_copias"] = coma(K26_DSP // TAPS)
    c["fir_s_todas"] = coma((K26_DSP // TAPS) * TAPS * F_FPGA / (IPC * NUCLEOS * F_CPU), 0)
    p_eq = IPC * NUCLEOS * F_CPU / F_FPGA
    c["p_equilibrio"] = coma(p_eq, 1)
    c["tn9k_mult"] = coma(TN9K_MULT)
    c["tn9k_mhz"] = coma(TN9K_MHZ, 0) + " MHz"
    c["k26_dsp"] = coma(K26_DSP)
    c["k26_lut"] = coma(K26_LUT)
    c["k26_a53"] = coma(K26_A53_MHZ) + " MHz"
    c["f_fpga"] = coma(F_FPGA / 1e6, 0) + " MHz"
    c["fcpu_ffpga"] = coma(F_CPU / F_FPGA, 1)
    # latencia del FIR: N muestras pequeñas
    c["lat_fir_ns"] = coma(8 / F_FPGA * 1e9, 1) + " ns"
    n_igual = None
    for n in range(1, 10000):
        if t_cpu(n, TAPS, nucleos=NUCLEOS) > t_fpga(n):
            n_igual = n
            break
    c["n_cruce"] = coma(n_igual)
    # --- segmentación
    for L in (1, 4, 16):
        f, lat = segmentado(L)
        c[f"seg_f_{L}"] = coma(f / 1e6, 0) + " MHz"
        c[f"seg_lat_{L}"] = coma(lat * 1e9, 1) + " ns"
    c["seg_fmax"] = coma(1 / T_REG / 1e6, 0) + " MHz"
    c["t_log"] = coma(T_LOG * 1e9, 0) + " ns"
    c["t_reg"] = coma(T_REG * 1e9, 1) + " ns"
    # Little: FIR a 300 MS/s con 8 ciclos de latencia
    c["little_n"] = coma(8)
    # --- energía
    for k, v in HOROWITZ.items():
        c["e_" + k.replace(" ", "_").replace("CF", "cf")] = coma(v, 2 if v < 1 else 1) + " pJ"
    c["e_instr"] = coma(E_INSTRUCCION, 0) + " pJ"
    c["e_icache"] = coma(E_ICACHE, 0) + " pJ"
    c["e_regs"] = coma(E_REGISTROS, 0) + " pJ"
    c["e_cache"] = coma(E_CACHE_32K, 0) + " pJ"
    c["e_dram"] = f"{coma(E_DRAM[0] / 1000, 1)}–{coma(E_DRAM[1] / 1000, 1)} nJ"
    c["kuon_pot"] = coma(KUON_POTENCIA)
    c["kuon_area"] = coma(KUON_AREA)
    c["kuon_area_duros"] = coma(KUON_AREA_DUROS)
    c["kuon_retardo"] = "3 a 4"
    for k in ("suma 32 bits", "producto 8 bits", "producto CF 32 bits"):
        e = HOROWITZ[k]
        clave = k.replace(" ", "_").replace("CF", "cf")
        c["ratio_" + clave] = coma(energia_cpu(e) / energia_fpga(e), 1)
        c["ratio8_" + clave] = coma(energia_cpu(e, 8) / energia_fpga(e), 1)
        c["ecpu_" + clave] = coma(energia_cpu(e), 1) + " pJ"
        c["efpga_" + clave] = coma(energia_fpga(e), 1) + " pJ"
    e_cruce = E_INSTRUCCION / (KUON_POTENCIA - 1)
    c["e_cruce"] = coma(e_cruce, 1) + " pJ"
    c["e_cruce8"] = coma(E_INSTRUCCION / 8 / (KUON_POTENCIA - 1), 2) + " pJ"
    # --- Amdahl
    c["amdahl_09_50"] = coma(amdahl(0.9, 50), 2)
    c["amdahl_09_inf"] = coma(1 / (1 - 0.9), 0)
    c["amdahl_099_50"] = coma(amdahl(0.99, 50), 1)
    c["amdahl_09_50_c"] = coma(amdahl(0.9, 50, 0.05), 2)
    c["amdahl_09_inf_c"] = coma(1 / (0.1 + 0.05), 2)
    # --- techo
    pi_k26 = 2 * K26_DSP * F_FPGA
    beta_k26 = K26_DDR_BITS / 8 * K26_DDR_MTS * 1e6
    c["pi_k26"] = coma(pi_k26 / 1e9, 1) + "·10⁹ op/s"
    c["beta_k26"] = coma(beta_k26 / 1e9, 1) + " GB/s"
    c["codo_k26"] = coma(pi_k26 / beta_k26, 1) + " op/B"
    pi_tn = 2 * TN9K_MULT * 100e6
    c["pi_tn9k"] = coma(pi_tn / 1e9, 1) + "·10⁹ op/s"
    m = cpu_medida()
    c["cpu_nombre"] = "Intel Core i7-11700KF"
    c["cpu_gflops"] = coma(m["gflops_f32_matmul"], 0) + "·10⁹ op/s"
    c["cpu_gbs"] = coma(m["gbs_copia"], 1) + " GB/s"
    c["cpu_codo"] = coma(m["gflops_f32_matmul"] / m["gbs_copia"], 1) + " op/B"
    c["cpu_fecha"] = m["fecha"]
    c["cpu_carga"] = coma(m["carga_1min"], 1)
    r = np.array(m["retraso_ns"]) / 1000
    c["jit_med"] = coma(float(np.median(r)), 1) + " µs"
    c["jit_p99"] = coma(float(np.percentile(r, 99)), 1) + " µs"
    c["jit_max"] = coma(float(r.max()), 0) + " µs"
    c["jit_min"] = coma(float(r.min()), 1) + " µs"
    c["jit_n"] = coma(len(r))
    # intensidades de tres núcleos de cálculo
    c["i_axpy"] = coma(2 / 4, 1) + " op/B"       # y = a·x + b, int16: 2 op por 2 B leídos y 2 escritos
    c["i_fir"] = coma(2 * TAPS / 4, 0) + " op/B"  # 64 MAC por 4 B
    c["i_mm"] = coma(2 * 256 / 3, 0) + " op/B"    # n = 256, int8: 2n³ / 3n²
    c["axpy_k26"] = coma(beta_k26 * 0.5 / 1e9, 1) + "·10⁹ op/s"
    c["axpy_pct"] = coma(100 * beta_k26 * 0.5 / pi_k26, 1) + " %"
    # --- el diseño 01a
    N, W = 25, 8
    c["led_n"], c["led_w"] = str(N), str(W)
    c["f_parpadeo"] = coma(TN9K_MHZ * 1e6 / 2 ** N, 3) + " Hz"
    c["t_parpadeo"] = coma(2 ** N / (TN9K_MHZ * 1e6), 2) + " s"
    c["f_pwm"] = coma(TN9K_MHZ * 1e6 / 2 ** W / 1e3, 1) + " kHz"
    c["t_escalon"] = coma(2 ** (N - 1 - W) / (TN9K_MHZ * 1e6) * 1e3, 2) + " ms"
    c["ciclos_vuelta"] = coma(2 ** N)
    c["n_1hz"] = coma(float(np.log2(TN9K_MHZ * 1e6)), 2)
    ev = evidencia("01a-contador-led")
    s = ev["sintesis"]
    for fam in ("ice40", "ecp5", "gowin"):
        c[f"fmax_{fam}"] = coma(s[fam]["fmax_mhz"], 0) + " MHz"
        c[f"lut_{fam}"] = coma(s[fam]["recursos"]["lut"])
        c[f"ff_{fam}"] = coma(s[fam]["recursos"]["ff"])
        c[f"acarreo_{fam}"] = coma(s[fam]["recursos"]["acarreo"])
    c["lut_xilinx"] = coma(s["xilinx"]["recursos"]["lut"])
    k = s.get("kria", {})
    if k.get("cumple") is not None:
        c["kria_objetivo"] = coma(k["objetivo_mhz"]) + " MHz"
        c["kria_wns"] = coma(k["wns_ns"], 3) + " ns"
        c["kria_lut"] = coma(k["recursos"]["lut"])
        c["kria_ff"] = coma(k["recursos"]["ff"])
        c["kria_pct"] = coma(100 * k["recursos"]["lut"] / K26_LUT, 3) + " %"
    tn = tang_nano_9k()
    c["tn9k_lut_usadas"] = coma(tn["lut"])
    c["tn9k_alu"] = coma(tn["alu"])
    c["tn9k_dff"] = coma(tn["dff"])
    c["tn9k_fmax"] = coma(tn["fmax"], 0) + " MHz"
    c["tn9k_pct"] = coma(100 * (tn["lut"] + tn["alu"]) / TN9K_LUT, 1) + " %"
    c["tn9k_bytes"] = coma(tn["bytes"])
    c["tn9k_margen"] = coma(tn["fmax"] / TN9K_MHZ, 1)
    # ejercicios
    c["ej_1hz_cuenta"] = coma(int(TN9K_MHZ * 1e6 / 2) - 1)
    c["ej_amdahl_s"] = coma(amdahl(0.95, 20), 2)
    c["ej_amdahl_lim"] = coma(1 / 0.05, 0)
    c["ej_amdahl_c"] = coma(amdahl(0.95, 20, 0.02), 2)
    c["ej_pmin"] = coma((1 - 1 / 5) / (1 - 1 / 20), 3)
    c["ej_cruce_lanes"] = coma(E_INSTRUCCION / 4 / (KUON_POTENCIA - 1), 2) + " pJ"
    c["ej_tn9k_pico"] = coma(2 * TN9K_MULT * TN9K_MHZ * 1e6 / 1e9, 2) + "·10⁹ op/s"
    c["ej_mm_n"] = coma(int(np.ceil(3 * (pi_k26 / beta_k26) / 2)))
    c["fir_techo"] = coma(beta_k26 * 2 * TAPS / 4 / 1e9, 1) + "·10⁹ op/s"
    c["fir_todas_gbs"] = coma((K26_DSP // TAPS) * F_FPGA * 4 / 1e9, 1) + " GB/s"
    # ejercicio 5: FIR de 128 coeficientes a 50 MS/s
    c["ej5_mac"] = coma(128 * 50e6 / 1e9, 1) + "·10⁹ MAC/s"
    c["ej5_cpu"] = coma(IPC * NUCLEOS * F_CPU / 1e9, 2) + "·10⁹ MAC/s"
    c["ej5_dsp200"] = coma(int(128 * 50e6 / 200e6))
    c["ej5_dsp_pct"] = coma(100 * 128 * 50e6 / 200e6 / K26_DSP, 1) + " %"
    # ejercicio 8
    c["ej8_f24"] = coma(TN9K_MHZ * 1e6 / 2 ** 24, 3) + " Hz"
    c["ej8_pwm10"] = coma(TN9K_MHZ * 1e6 / 2 ** 10 / 1e3, 2) + " kHz"
    c["ej8_escalones"] = coma(2 ** 10)
    S = TAPS * F_FPGA / (IPC * NUCLEOS * F_CPU)
    c["ej1_cota"] = coma(7 / (S - 1), 2)
    e16 = HOROWITZ["producto CF 16 bits"]
    c["ej7_fp16_cpu"] = coma(energia_cpu(e16, 4), 1) + " pJ"
    c["ej7_fp16_fpga"] = coma(energia_fpga(e16), 1) + " pJ"
    c["ej7_suma_cpu"] = coma(energia_cpu(HOROWITZ["suma 32 bits"], 4), 1) + " pJ"
    c["ej7_suma_fpga"] = coma(energia_fpga(HOROWITZ["suma 32 bits"]), 1) + " pJ"
    f5, lat5 = segmentado(5)
    c["ej11_f"] = coma(f5 / 1e6, 0) + " MHz"
    c["ej11_lat"] = coma(lat5 * 1e9, 1) + " ns"
    c["ej5_turnos"] = coma(int(200e6 / 50e6))
    for d, pref in (("01-e9-respira-cuadratica", "e9"), ("01-e10-divisor-exacto", "e10")):
        try:
            sd = evidencia(d)["sintesis"]
        except FileNotFoundError:
            continue
        for fam in ("ecp5", "xilinx", "ice40", "gowin"):
            r = sd[fam]["recursos"]
            c[f"{pref}_{fam}_lut"], c[f"{pref}_{fam}_ff"] = coma(r["lut"]), coma(r["ff"])
            c[f"{pref}_{fam}_dsp"], c[f"{pref}_{fam}_acarreo"] = coma(r["dsp"]), coma(r["acarreo"])
        c[f"{pref}_fmax_ecp5"] = coma(sd["ecp5"]["fmax_mhz"], 0) + " MHz"
        kk = sd.get("kria", {})
        if kk.get("recursos"):
            c[f"{pref}_kria_lut"], c[f"{pref}_kria_dsp"] = coma(kk["recursos"]["lut"]), coma(kk["recursos"]["dsp"])
    c["ej_seg_l"] = coma(int(np.ceil(T_LOG / (1 / 400e6 - T_REG))))
    return c


if __name__ == "__main__":
    if "--medir" in sys.argv:
        medir()
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
