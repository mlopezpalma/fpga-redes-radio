"""Cifras del capítulo 13 (AMD: Vivado, Zynq y Kria): {=cap13.clave}.

Salen del modelo de hdl/13b-axis, de la evidencia del banco (evidencia/13a-axi-lite.json, 13b-axis.json,
13a-caudal.json y 13b-caudal.json, que escriben los bancos cocotb), de Vivado 2024.2 (evidencia/13a-kv260.json
13-partes.json y 13-ps-ip.json, de hdl/13a-axi-lite/vivado/construir.py) o de NumPy.
Las funciones de este módulo las usan también figuras/13_graficas.py y figuras/13_figuras.py.

Uso: python calculos/cap13.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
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


AXIS = _modelo("13b-axis")
LITE = _modelo("13a-axi-lite")


def _json(nombre):
    return json.loads((EVID / nombre).read_text(encoding="utf-8"))


def coma(v, dec=2):
    if isinstance(v, int):
        s = f"{abs(v):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(v))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


# ---------------------------------------------------------------- teoría
F_PL = 100e6          # pl_clk0 del diseño de bloques


def caudal_lite(ciclos, f=F_PL, bytes_=4):
    """Bytes por segundo de un esclavo AXI4-Lite que tarda `ciclos` por transacción."""
    return bytes_ * f / ciclos


def little(n, lat):
    """Transacciones por ciclo con n pendientes y latencia lat (ciclos), limitado a 1."""
    return min(1.0, n / lat)


def rafaga(n, c):
    """Eficiencia de una ráfaga de n datos con c ciclos de cabecera no solapados."""
    return n / (n + c)


def espera_p1(q):
    return q / (1 + q)


def wstrb(r, w, strb):
    m = LITE.mascara_bytes(strb)
    return (r & ~m | w & m) & 0xFFFF_FFFF


EJ_R, EJ_W, EJ_STRB = 0x1122_3344, 0xAABB_CCDD, 0b0101


def _hex(v):
    return f"0x{v >> 16:04X}_{v & 0xFFFF:04X}"


# ---------------------------------------------------------------- evidencia
def caudal_13b():
    return _json("13b-caudal.json")


def sintesis(diseno):
    return _json(f"{diseno}.json")["sintesis"]


def cifras():
    c = {}
    lc = _json("13a-caudal.json")
    ce, cl = lc["ciclos_escritura"], lc["ciclos_lectura"]
    c["ciclos_e"], c["ciclos_l"] = str(ce), str(cl)
    c["b_lite_e"] = coma(caudal_lite(ce) / 1e6, 1) + " MB/s"
    c["b_lite_l"] = coma(caudal_lite(cl) / 1e6, 1) + " MB/s"
    c["ciclos_e_q05"] = coma(lc["q0.5"]["escritura"], 2)
    c["ciclos_l_q05"] = coma(lc["q0.5"]["lectura"], 2)
    c["ciclos_e_q025"] = coma(lc["q0.25"]["escritura"], 2)
    c["b_stream"] = coma(2 * F_PL / 1e6, 0) + " MB/s"
    c["ratio_stream_e"] = coma(2 * F_PL / caudal_lite(ce), 1)
    # Little: ejemplo con una latencia de 30 ciclos
    c["little_l"] = "30"
    c["little_x1"] = coma(little(1, 30) * 4 * F_PL / 1e6, 1) + " MB/s"
    c["little_n"] = "30"
    # WSTRB
    c["ws_r"], c["ws_w"] = _hex(EJ_R), _hex(EJ_W)
    c["ws_res"] = _hex(wstrb(EJ_R, EJ_W, EJ_STRB))
    # ráfagas
    for n in (1, 16, 256):
        c[f"raf_{n}"] = coma(100 * rafaga(n, 4), 1) + " %"
    # caudal de AXI-Stream: teoría y medida
    cq = caudal_13b()
    c["esp_teo_q05"] = coma(espera_p1(0.5), 3)
    c["esp_med_q05"] = coma(cq["0"]["1.0_0.5"], 3)
    c["esp_med_q1"] = coma(cq["0"]["1.0_1.0"], 3)
    c["esp_teo_p05"] = coma(AXIS.caudal_espera(0.5, 1.0), 3)
    c["esp_med_p05"] = coma(cq["0"]["0.5_1.0"], 3)
    c["esp_teo_pq05"] = coma(AXIS.caudal_espera(0.5, 0.5), 3)
    c["esp_med_pq05"] = coma(cq["0"]["0.5_0.5"], 3)
    c["seg_med_pq05"] = coma(cq["1"]["0.5_0.5"], 3)
    c["skid_med_pq05"] = coma(cq["2"]["0.5_0.5"], 3)
    c["seg_med_pq07"] = coma(cq["1"]["0.7_0.7"], 3)
    c["skid_med_pq07"] = coma(cq["2"]["0.7_0.7"], 3)
    c["skid_med_q05"] = coma(cq["2"]["1.0_0.5"], 3)
    err = max(abs(cq["0"][k] - AXIS.caudal_espera(*map(float, k.split("_")))) for k in cq["0"])
    c["esp_err_max"] = coma(err, 3)
    # síntesis
    for d, nombre in (("13a-axi-lite", "a"), ("13b-axis", "b")):
        s = sintesis(d)
        for fam in ("ecp5", "ice40", "gowin", "xilinx", "intel"):
            r = s[fam]["recursos"]
            c[f"lut_{nombre}_{fam}"] = str(r["lut"])
            c[f"ff_{nombre}_{fam}"] = str(r["ff"])
            c[f"dsp_{nombre}_{fam}"] = str(r["dsp"])
            if s[fam].get("fmax_mhz") and fam in ("ecp5", "ice40"):
                c[f"fmax_{nombre}_{fam}"] = coma(s[fam]["fmax_mhz"], 1) + " MHz"
        k = s["kria"]
        c[f"lut_{nombre}_kria"] = str(k["recursos"]["lut"])
        c[f"ff_{nombre}_kria"] = str(k["recursos"]["ff"])
        c[f"dsp_{nombre}_kria"] = str(k["recursos"]["dsp"])
        c[f"objetivo_{nombre}_kria"] = f"{k['objetivo_mhz']} MHz"
        c[f"wns_{nombre}_kria"] = coma(k["wns_ns"], 3) + " ns"
    # diseño de bloques de la KV260
    try:
        bd = _json("13a-kv260.json")
    except FileNotFoundError:
        bd = None
    if bd:
        c["bd_seg_total"] = coma(bd["segundos_total"] / 60, 1) + " min"
        for paso, clave in (("synth_design", "synth"), ("place_design", "place"),
                            ("route_design", "route"), ("write_bitstream", "bit")):
            if paso in bd["segundos"]:
                c[f"bd_seg_{clave}"] = f"{bd['segundos'][paso]} s"
        c["bd_lut"] = coma(int(bd["lut"]["usado"]))
        c["bd_lut_pct"] = coma(100 * bd["lut"]["usado"] / bd["lut"]["disponible"], 2) + " %"
        c["bd_ff"] = coma(int(bd["ff"]["usado"]))
        c["bd_dsp"] = coma(int(bd["dsp"]["usado"]))
        c["bd_wns"] = coma(bd["wns_ns"], 3) + " ns"
        c["bd_whs"] = coma(bd["whs_ns"], 3) + " ns"
        c["bd_bytes"] = coma(bd["bitstream_bytes"] / 2 ** 20, 1) + " MiB"
        vlnv = dict(bd["celdas"])
        for nombre, b in bd["bloques"].items():
            for clave, patron in (("mac", "axi_lite_mac"), ("sc", "smartconnect"), ("rst", "proc_sys_reset")):
                if patron in vlnv.get(nombre, ""):
                    c[f"bd_lut_{clave}"] = coma(b["lut"])
                    c[f"bd_ff_{clave}"] = coma(b["ff"])
        for n, off, rango in bd["direcciones"]:
            if "mac" in n:
                v = int(off, 16)
                c["bd_dir"] = f"0x{v >> 16:04X}_{v & 0xFFFF:04X}"
                c["bd_rango"] = f"{int(rango, 16) // 1024} KiB"
        c["bd_fpl"] = coma(bd["pl_clk0_real_mhz"], 6) + " MHz"
    an = _json("13-ps-ip.json")["anchos_hpm0"]
    c["anchos_hpm0"] = ", ".join(map(str, an[:-1])) + " y " + str(an[-1])
    # partes de AMD (Vivado 2024.2)
    p = _json("13-partes.json")["partes"]
    for parte, clave in (("xc7z010clg400-1", "z7010"), ("xc7z020clg400-1", "z7020"),
                         ("xczu1cg-sbva484-1-e", "zu1cg"), ("xck26-sfvc784-2LV-c", "k26")):
        for r in ("lut", "ff", "bram36", "dsp"):
            c[f"{clave}_{r}"] = coma(int(p[parte][r]))
    c["k26_uram"] = p["xck26-sfvc784-2LV-c"]["uram"]
    c["k26_bram_mbit"] = coma(int(p["xck26-sfvc784-2LV-c"]["bram36"]) * 36 / 1024, 2) + " Mbit"
    c["ratio_k26_z7010"] = coma(int(p["xck26-sfvc784-2LV-c"]["lut"]) / int(p["xc7z010clg400-1"]["lut"]), 1)
    # ---- soluciones de los ejercicios
    import math
    for n in (16, 256):   # ej. 2: N·n/(L+n) ≥ 1 con L = 40
        c[f"ej2_n{n}"] = str(math.ceil((40 + n) / n))
        c[f"ej2_x{n}"] = coma(n / (40 + n), 3)   # una sola ráfaga pendiente
    c["ej5_e250"] = coma(caudal_lite(ce, 250e6) / 1e6, 1) + " MB/s"
    c["ej5_l250"] = coma(caudal_lite(cl, 250e6) / 1e6, 1) + " MB/s"
    for n in (1, 8, 64):  # ej. 6: c = 6, 64 bits a 200 MHz
        c[f"ej6_eta{n}"] = coma(100 * rafaga(n, 6), 1) + " %"
        c[f"ej6_b{n}"] = coma(8 * 200 * rafaga(n, 6), 0) + " MB/s"
    c["ej6_n90"] = str(next(n for n in range(1, 1000) if rafaga(n, 6) > 0.9))
    c["ej6_lim"] = coma(8 * 200.0, 0) + " MB/s"
    for q in (0.2, 0.5, 0.8):
        c[f"ej7_q{int(q * 10)}"] = coma(espera_p1(q), 3)
    c["ej7_pq07_teo"] = coma(AXIS.caudal_espera(0.7, 0.7), 3)
    c["ej7_pq07_med"] = coma(cq["0"]["0.7_0.7"], 3)
    k26_dsp = int(p["xck26-sfvc784-2LV-c"]["dsp"])
    k26_lut = int(p["xck26-sfvc784-2LV-c"]["lut"])
    dsp_a = sintesis("13a-axi-lite")["kria"]["recursos"]["dsp"]
    c["ej8_copias_dsp"] = coma(k26_dsp // dsp_a)
    if bd:
        c["ej8_copias_lut"] = coma(int(k26_lut // bd["lut"]["usado"]))
    c["ej8_bits_linea"] = coma(1920 * 24)
    c["ej8_bram"] = str(math.ceil(1920 * 24 / (36 * 1024)))
    return c


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
