"""Cifras del capítulo 22 (construir un producto con bloques IP): {=cap22.clave}.

Salen de lo que Vivado exporta y mide al construir el registrador de la KV260 (evidencia/22a-kv260.json y
evidencia/bd/22a-pasoK.json, de hdl/22a-registrador-adc/vivado/construir.py), del modelo del IP propio
(hdl/22a-registrador-adc/modelo.py) y de las guías de AMD citadas en cada constante. Las funciones las usan también
figuras/22_graficas.py y 22_figuras.py.

Uso: python calculos/cap22.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
EVID = REPO / "evidencia"

# MMCM de Zynq UltraScale+ (DS925, tabla de conmutación del MMCM, grados -1 y -2): VCO entre 800 y 1600 MHz
VCO_MIN, VCO_MAX = 800.0, 1600.0
PFD_MIN = 10.0          # DS925: el detector de fase trabaja entre 10 y 500 MHz, así que D ≤ f_in/10
# AD7476A (hoja de datos de Analog Devices): SCLK de hasta 20 MHz, 1 MSPS
SCLK_MAX_MHZ, ADC_MSPS = 20.0, 1.0
ANCHO_HP = 128          # bits del puerto S_AXI_HP0_FPD tal como se configura en paso5 (PSU__SAXIGP2__DATA_WIDTH)


def _modelo():
    spec = importlib.util.spec_from_file_location("modelo_22a", REPO / "hdl" / "22a-registrador-adc" / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


M = _modelo()


def coma(v, dec=2):
    if isinstance(v, int):
        s = f"{abs(v):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(v))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def ev(nombre):
    p = EVID / f"{nombre}.json"
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else None


def paso(k):
    return ev(f"bd/22a-paso{k}")


def f_salida(f_in, mult, div, o):
    """f_out = f_in·M/(D·O) y f_VCO = f_in·M/D (MHz)."""
    vco = f_in * mult / div
    return vco / o, vco


def combinaciones(f_in, objetivo, d_max=4, o_max=128):
    """(M, D, O, f_out, error) con el VCO en su rango, M en pasos de 0,125 (CLKFBOUT_MULT_F), O entero."""
    out = []
    for d in range(1, d_max + 1):
        for k in range(int(2 * 8), int(128 * 8) + 1):
            mult = k / 8
            vco = f_in * mult / d
            if not VCO_MIN <= vco <= VCO_MAX:
                continue
            o = max(1, round(vco / objetivo))
            if o <= o_max:
                out.append((mult, d, o, vco / o, vco / o - objetivo))
    return out


def ventana(bytes_):
    """Ventana mínima del editor de direcciones: potencia de dos ≥ tamaño y ≥ 4 KiB."""
    return max(4096, 1 << math.ceil(math.log2(max(bytes_, 1))))


def fs_max(f_clk, div):
    """Frecuencia de muestreo máxima del IP 22a: una conversión cada periodo_minimo(div) ciclos."""
    return f_clk / M.periodo_minimo(div)


def caudal_hp(f_mhz, ancho_bits=ANCHO_HP):
    """Bytes por segundo que el puerto HP acepta como mucho: un dato de ancho/8 bytes por ciclo."""
    return ancho_bits / 8 * f_mhz * 1e6


def cifras():
    r = {}
    e = ev("22a-kv260") or {}
    cw = e.get("clk_wiz") or {}
    p8 = paso(8)
    f_pl = None
    if p8:
        ps = next(c for c in p8["celdas"] if c["nombre"] == "ps")
        pin = next(p for p in ps["pines"] if p["nombre"] == "pl_clk0")
        f_pl = float(pin["freq_hz"]) / 1e6
        r["f_pl0"] = coma(f_pl, 6) + " MHz"
        reloj = next(c for c in p8["celdas"] if c["nombre"] == "reloj")
        f_out = float(next(p for p in reloj["pines"] if p["nombre"] == "clk_out1")["freq_hz"]) / 1e6
        r["f_pl"] = coma(f_out, 3) + " MHz"
        r["n_celdas"] = str(len(p8["celdas"]))
        r["n_redes"] = str(len(p8["redes"]))
        r["n_redes_intf"] = str(len(p8["redes_intf"]))
        for k in range(1, 9):
            pk = paso(k)
            r[f"paso{k}_celdas"] = str(len(pk["celdas"]))
        # direcciones del PS
        for d in p8["direcciones"]:
            if d["maestro"] == "ps/Data":
                nom = d["segmento"].removeprefix("SEG_").split("_")[0]
                if nom == "bram":
                    nom = "bram_ctrl"
                base, rango = int(d["desplazamiento"], 16), int(d["rango"], 16)
                r[f"dir_{nom}"] = "0x" + f"{base:08X}"[:4] + "_" + f"{base:08X}"[4:]
                r[f"rango_{nom}"] = (f"{rango // 1024} KiB" if rango < 2 ** 20 else f"{rango // 2 ** 20} MiB")
        p6 = paso(6)
        seg = next(d for d in p6["direcciones"] if d["segmento"].startswith("SEG_adc"))
        r["rango_adc_auto"] = f"{int(seg['rango'], 16) // 1024} KiB"
        n_dma = [d for d in p8["direcciones"] if d["maestro"].startswith("dma/")]
        r["dma_segmentos"] = str(len(n_dma))
    if cw:
        mult, div, o = float(cw["MMCM_CLKFBOUT_MULT_F"]), int(float(cw["MMCM_DIVCLK_DIVIDE"])), \
            float(cw["MMCM_CLKOUT0_DIVIDE_F"])
        f_in = f_pl or float(cw["PRIM_IN_FREQ"])
        fo, vco = f_salida(f_in, mult, div, o)
        r["cw_error"] = coma(100 * (fo - 150.0) / 150.0, 3) + " %"
        cand = [((f_in * (k / 8) / d) / (round(f_in * (k / 8) / d / 150.0 * 8) / 8), k / 8, d)
                for d in range(1, int(f_in // PFD_MIN) + 1) for k in range(16, 1025)
                if VCO_MIN <= f_in * (k / 8) / d <= VCO_MAX
                and 2 <= round(f_in * (k / 8) / d / 150.0 * 8) / 8 <= 128]
        mejor = min(cand, key=lambda x: abs(x[0] - 150.0))
        r["cw_mejor_err"] = coma(abs(mejor[0] - 150.0) * 1e3, 1) + " kHz"
        r["cw_err_khz"] = coma(abs(fo - 150.0) * 1e3, 0) + " kHz"
        r["cw_m"], r["cw_d"], r["cw_o"] = coma(mult, 3), str(div), coma(o, 3)
        r["cw_vco"] = coma(vco, 1) + " MHz"
        r["cw_fout"] = coma(fo, 3) + " MHz"
        r["cw_jitter"] = coma(float(cw["CLKOUT1_JITTER"]), 1) + " ps" if cw.get("CLKOUT1_JITTER") else "—"
        r["cw_primitiva"] = cw.get("PRIMITIVE") or "MMCM"
    r["vivado"] = e.get("vivado", "2024.2")
    r["vco_min"], r["vco_max"] = coma(VCO_MIN, 0) + " MHz", coma(VCO_MAX, 0) + " MHz"
    # recursos y tiempos de la implementación
    if e.get("bloques"):
        e["bloques"] = {n.removesuffix("_RnM"): b for n, b in e["bloques"].items()}   # Vivado: led → led_RnM
        for nom, b in e["bloques"].items():
            r[f"lut_{nom}"] = coma(b["lut"])
            r[f"ff_{nom}"] = coma(b["ff"])
            r[f"bram_{nom}"] = coma(b["bram"], 1).replace(",0", "")
        for k in ("lut", "ff", "bram", "dsp"):
            u = e[k]
            r[f"total_{k}"] = coma(int(u["usado"])) if float(u["usado"]).is_integer() else coma(u["usado"], 1)
            r[f"pct_{k}"] = coma(100 * u["usado"] / u["disponible"], 1) + " %"
        r["wns"] = coma(e["wns_ns"], 3) + " ns"
        r["whs"] = coma(e["whs_ns"], 3) + " ns"
        per = 1e3 / float(r["f_pl"].split()[0].replace(",", ".")) if "f_pl" in r else None
        if per:
            r["periodo_pl"] = coma(per, 3) + " ns"
            r["fmax_estimada"] = coma(1e3 / (per - e["wns_ns"]), 0) + " MHz"
        r["t_total"] = coma(e["segundos_total"] / 60, 1) + " min"
        for f, s in e["segundos"].items():
            r[f"t_{f}"] = f"{s} s"
        r["bit_mb"] = coma(e["bitstream_bytes"] / 2 ** 20, 2) + " MiB"
        r["xsa_kb"] = coma(e["xsa_bytes"] / 2 ** 20, 2) + " MiB"
        r["hwh_kb"] = coma(e["hwh_bytes"] / 1024, 0) + " KiB"
        ip_lut = sum(b["lut"] for n, b in e["bloques"].items() if n != "adc")
        r["lut_infra"] = coma(ip_lut)
        r["pct_adc_lut"] = coma(100 * e["bloques"]["adc"]["lut"] / e["lut"]["usado"], 1) + " %"
    # el IP propio: ADC y caudal
    f_clk = float(r["f_pl"].split()[0].replace(",", ".")) if "f_pl" in r else 150.0
    div_min = math.ceil(f_clk / (2 * SCLK_MAX_MHZ))
    r["div_min"] = str(div_min)
    r["sclk_div_min"] = coma(M.f_sclk(f_clk, div_min), 2) + " MHz"
    r["ciclos_conv"] = str(M.ciclos_conversion(div_min))
    r["periodo_min"] = str(M.periodo_minimo(div_min))
    fs = fs_max(f_clk * 1e6, div_min)            # muestras por segundo
    r["fs_max"] = coma(fs / 1e3, 0) + " kS/s"
    r["periodo_1msps"] = str(math.ceil(f_clk / ADC_MSPS))
    r["div_ej"] = "4"
    r["sclk_ej"] = coma(M.f_sclk(f_clk, 4), 2) + " MHz"
    b_hp = caudal_hp(f_clk)
    b_dma = caudal_hp(f_clk, 64)
    b_adc = fs * 2
    r["b_hp"] = coma(b_hp / 1e9, 2) + " GB/s"
    r["b_dma"] = coma(b_dma / 1e9, 2) + " GB/s"
    r["b_adc"] = coma(b_adc / 1e6, 2) + " MB/s"
    r["ocupacion"] = coma(100 * b_adc / b_dma, 2) + " %"
    r["ratio_dma"] = coma(int(round(b_dma / b_adc)))
    # espera máxima del DMA sin perder una muestra: un registro de salida
    r["espera_max"] = coma(1e6 / fs, 3) + " µs"
    r["espera_ciclos"] = str(M.periodo_minimo(div_min))
    # banco
    a = ev("trazas/22a-aleatoria")
    if a:
        r["al_muestras"] = coma(a["muestras"])
        r["al_perdidas"] = coma(a["perdidas"])
        r["al_ciclos"] = coma(a["ciclos"])
        r["al_conf"] = str(len(a["configuraciones"]))
    b = ev("22a-registrador-adc")
    if b:
        s = b["simulacion"]
        r["pruebas"] = str(sum(v["pasan"] for v in s.values()))
    r["id"] = f"0x{M.ID >> 16:04X}_{M.ID & 0xFFFF:04X}"
    # ejercicios
    r["ej_vco_200"] = coma(f_salida(100.0, 12, 1, 6)[0], 1) + " MHz"
    r["ej_ventana_40"] = f"{ventana(40)} B"
    r["ej_ventana_5k"] = f"{ventana(5000) // 1024} KiB"
    r["ej_fs_div2"] = coma(fs_max(100e6, 3) / 1e3, 1) + " kS/s"
    r["ej_sclk_div3"] = coma(M.f_sclk(100.0, 3), 2) + " MHz"
    r["ej_bytes_s_12b"] = coma(1e6 * 2 / 1e6, 0) + " MB/s"
    r["ej_trama_us"] = coma(256 / fs * 1e6, 1) + " µs"
    r["ej_irq_s"] = coma(int(round(fs / 256)))
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
