"""Cifras del capítulo 41 (Kria KR260 y ROS 2): {=cap41.clave}.

Salen del modelo de hdl/41a-estereo-sad (escena sintética con verdad del terreno), de la evidencia del banco
(evidencia/41a-*.json, 41b-*.json), del diseño de bloques de la KR260 (evidencia/41b-kr260.json) y de la traza
de la simulación. La cámara de los ejemplos (640 píxeles, 70° de campo horizontal, base de 6 cm) es un ejemplo
de cálculo, no una cámara concreta. Las funciones las usan también figuras/41_graficas.py y 41_figuras.py.

Uso: python calculos/cap41.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


SAD = _modelo("41a-estereo-sad")


def _modelo_sol(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "soluciones" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m
ANCHO_EJ, CAMPO_EJ, BASE_EJ = 640, 70.0, 0.06      # cámara de ejemplo: píxeles, grados, metros
K26_LUT, K26_FF = 117120, 234240                    # DS987 v1.6 (2026), tabla de la PL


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


def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


# ---------------------------------------------------------------- geometría
def focal_px(ancho=ANCHO_EJ, campo=CAMPO_EJ):
    """Distancia focal en píxeles de una cámara de «ancho» píxeles y campo horizontal «campo» grados."""
    return (ancho / 2) / math.tan(math.radians(campo / 2))


def profundidad(d, f=None, b=BASE_EJ):
    return (f or focal_px()) * b / np.asarray(d, float)


def error_z(z, dd=1.0, f=None, b=BASE_EJ):
    return np.asarray(z, float) ** 2 / ((f or focal_px()) * b) * dd


# ---------------------------------------------------------------- coste y ruido
def operaciones(w, d=16):
    """(directa, por columnas) operaciones por píxel: restas-valor absoluto y sumas."""
    return d * (2 * w * w - 1), d * (3 * w - 2)


def bits_sad(w, b=8):
    return math.ceil(math.log2(w * w * (2 ** b - 1) + 1))


def visibles(gt):
    """Píxeles izquierdos que también ve la cámara derecha (no tapados por algo más cercano)."""
    alto, ancho = gt.shape
    prof = np.full((alto, ancho), -1)
    for y in range(alto):
        for x in range(ancho):
            xr = x - gt[y, x]
            if 0 <= xr < ancho:
                prof[y, xr] = max(prof[y, xr], gt[y, x])
    vis = np.zeros_like(gt, bool)
    for y in range(alto):
        for x in range(ancho):
            xr = x - gt[y, x]
            vis[y, x] = 0 <= xr < ancho and prof[y, xr] == gt[y, x]
    return vis


def tasa_error(sigma, w, semilla=36):
    """Fracción de píxeles visibles con |d − d_verdad| > 1 en la escena, ventana w × w y D = 16."""
    izq, der, gt = SAD.escena(sigma=sigma, semilla=semilla)
    m = SAD.mapa(izq, der, 16, w)
    ok = (m >= 0) & visibles(gt)
    return float(np.mean(np.abs(m[ok] - gt[ok]) > 1))


def sad_correcta(sigma, semilla=36):
    """SAD media 3 × 3 en la disparidad verdadera (píxeles visibles con la ventana en una sola superficie)."""
    izq, der, gt = SAD.escena(sigma=sigma, semilla=semilla)
    c = SAD.costes(izq, der, 16, 3)
    vis = visibles(gt)
    alto, ancho = gt.shape
    vals = []
    for y in range(2, alto):
        for x in range(18, ancho):
            g = gt[y - 2:y + 1, x - 2:x + 1]
            if (g == g[1, 1]).all() and vis[y - 2:y + 1, x - 2:x + 1].all():
                vals.append(c[g[1, 1], y, x])
    return float(np.mean(vals))


def curva_sad(y, x, sigma=4):
    """SAD 3 × 3 frente a d en un píxel de la escena (centro en y, x) y su disparidad verdadera."""
    izq, der, gt = SAD.escena(sigma=sigma)
    c = SAD.costes(izq, der, 16, 3)
    return c[:, y + 1, x + 1], int(gt[y, x])


def cifras():
    r = {}
    f = focal_px()
    r["f_ej"] = coma(f, 0) + " píxeles"
    r["f_ej_160"] = coma(focal_px(160), 0) + " píxeles"
    r["b_ej"] = coma(100 * BASE_EJ, 0) + " cm"
    for d in (1, 4, 15, 63):
        r[f"z_d{d}"] = coma(float(profundidad(d)), 2) + " m"
    r["zmin_160"] = coma(float(profundidad(15, focal_px(160))), 2) + " m"
    r["zmax_160"] = coma(float(profundidad(1, focal_px(160))), 2) + " m"
    for z in (0.5, 1, 2, 5):
        k = str(z).replace(".", "")
        r[f"dz_{k}"] = coma(float(error_z(z)) * 100, 1) + " cm"
        r[f"dz_{k}_cuarto"] = coma(float(error_z(z, 0.25)) * 100, 1) + " cm"
    r["dz_2_160"] = coma(float(error_z(2, 1, focal_px(160))) * 100, 0) + " cm"
    # operaciones y bits
    for w in (3, 5, 7):
        a, b = operaciones(w)
        r[f"ops_dir_{w}"], r[f"ops_col_{w}"] = coma(a), coma(b)
        r[f"ops_ratio_{w}"] = coma(a / b, 1)
        r[f"bits_{w}"] = str(bits_sad(w))
    r["sad_max"] = coma(9 * 255)
    # ruido
    for s in (2, 4, 8, 16):
        r[f"sad_teo_{s}"] = coma(9 * 2 * s / math.sqrt(math.pi), 1)
        r[f"sad_med_{s}"] = coma(sad_correcta(s), 1)
    for s in (0, 4, 16):
        for w in (3, 5, 7):
            r[f"err_s{s}_w{w}"] = pct(tasa_error(s, w))
    izq, der, gt = SAD.escena(sigma=4)
    m = SAD.mapa(izq, der, 16, 3)
    vis = visibles(gt)
    r["visibles"] = pct(float(np.mean(vis[2:-1, 17:-1])))
    ok = (m >= 0) & vis
    r["exactos_s4"] = pct(float(np.mean(m[ok] == gt[ok])))
    # curvas de SAD de dos píxeles: textura en la caja y borde de la caja
    c1, g1 = curva_sad(90, 120)
    r["curva_g1"], r["curva_min1"], r["curva_d1"] = str(g1), coma(int(c1.min())), str(int(np.argmin(c1)))
    srt = np.sort(c1)
    r["curva_margen1"] = coma(int(srt[1] - srt[0]))
    # caudal y memoria
    r["lat_41a"] = str(SAD.latencia(16))
    r["lat_41b"] = str(SAD.latencia(16) + 1)
    r["mem_160"] = coma(160 * 32) + " bits"
    r["mem_640"] = coma(640 * 32) + " bits"
    r["hist_ff"] = str(15 * 3 * 8)
    for nom, (w, h) in {"vga": (640, 480), "720": (1280, 720), "1080": (1920, 1080)}.items():
        r[f"px_{nom}"] = coma(w * h)
        r[f"mpx30_{nom}"] = coma(w * h * 30 / 1e6, 1) + " Mpíxel/s"
        r[f"fps200_{nom}"] = coma(200e6 / (w * h), 0)
        r[f"lat_lin_{nom}"] = coma((w + 1 + SAD.latencia(16)) / 200e6 * 1e6, 2) + " µs"
        r[f"t_img200_{nom}"] = coma(w * h / 200e6 * 1e3, 2) + " ms"
    r["gops_200"] = coma(200e6 * operaciones(3)[1] / 1e9, 1) + " Gop/s"
    r["gops_200_dir"] = coma(200e6 * operaciones(3)[0] / 1e9, 1) + " Gop/s"
    r["bytes_vga"] = coma(640 * 480 * 2) + " bytes"
    r["mbs_vga30"] = coma(640 * 480 * 2 * 2 * 30 / 1e6, 1) + " MB/s"
    # síntesis
    for d, nom in (("41a-estereo-sad", "a"), ("41b-estereo-axis", "b")):
        try:
            ev = evidencia(d)
        except FileNotFoundError:
            continue
        for k, v in ev.get("simulacion", {}).items():
            r[f"pruebas_{nom}_{k.split('/')[1]}"] = str(v["pasan"])
        for fam, s_ in ev.get("sintesis", {}).items():
            for rec, v in s_.get("recursos", {}).items():
                r[f"{rec}_{nom}_{fam}"] = coma(int(v)) if float(v).is_integer() else coma(v, 1)
            if fam in ("ice40", "ecp5") and s_.get("fmax_mhz"):
                r[f"fmax_{nom}_{fam}"] = coma(s_["fmax_mhz"], 0) + " MHz"
                if nom == "a":
                    r[f"fps_vga_{fam}"] = coma(s_["fmax_mhz"] * 1e6 / (640 * 480), 0)
            if fam == "kria" and s_.get("wns_ns") is not None:
                r[f"wns_{nom}_kria"] = coma(s_["wns_ns"], 2) + " ns"
                r[f"objetivo_{nom}_kria"] = coma(s_["objetivo_mhz"]) + " MHz"
                lk = s_["recursos"]["lut"]
                r[f"pct_k26_{nom}"] = pct(lk / K26_LUT, 2)
                if nom == "a":
                    r["fps_vga_kria"] = coma(s_["objetivo_mhz"] * 1e6 / (640 * 480), 0)
                    r["gops_kria"] = coma(s_["objetivo_mhz"] * 1e6 * operaciones(3)[1] / 1e9, 1) + " Gop/s"
        if nom == "a" and "ecp5" in ev.get("sintesis", {}) and "xilinx" in ev["sintesis"]:
            le = ev["sintesis"]["ecp5"]["recursos"]["lut"]
            lx = ev["sintesis"]["xilinx"]["recursos"]["lut"]
            r["ratio_lut_ecp5_xilinx"] = coma(le / lx, 1)
    try:
        k = evidencia("41b-kr260")
        r["bd_seg_total"] = coma(k["segundos_total"] / 60, 1) + " min"
        for p, nom in (("synth_design", "synth"), ("place_design", "place"), ("route_design", "route"),
                       ("write_bitstream", "bit")):
            if p in k["segundos"]:
                r[f"bd_seg_{nom}"] = coma(k["segundos"][p]) + " s"
        r["bd_lut"] = coma(int(k["lut"]["usado"]))
        r["bd_lut_pct"] = pct(k["lut"]["usado"] / k["lut"]["disponible"])
        r["bd_ff"] = coma(int(k["ff"]["usado"]))
        r["bd_bram"] = coma(int(k["bram"]["usado"])) if float(k["bram"]["usado"]).is_integer() else coma(k["bram"]["usado"], 1)
        r["bd_dsp"] = coma(int(k["dsp"]["usado"]))
        r["bd_wns"] = coma(k["wns_ns"], 3) + " ns"
        r["bd_whs"] = coma(k["whs_ns"], 3) + " ns"
        r["bd_fpl"] = coma(k["pl_clk0_real_mhz"], 3) + " MHz"
        r["bd_bytes"] = coma(k["bitstream_bytes"]) + " bytes"
        for b, v in k["bloques"].items():
            r[f"bd_lut_{b}"] = coma(v["lut"])
            r[f"bd_ff_{b}"] = coma(v["ff"])
        for nombre, off, rng in k["direcciones"]:
            clave = "sad" if "sad" in nombre else "dma" if "dma" in nombre else None
            if clave:
                r[f"dir_{clave}"] = f"0x{int(off, 16):08X}"
                r[f"rango_{clave}"] = f"{int(rng, 16) // 1024} KiB"
    except FileNotFoundError:
        pass
    if "lut_b_kria" in r and "lut_a_kria" in r:
        r["lut_env_kria"] = coma(int(r["lut_b_kria"].replace(" ", "")) - int(r["lut_a_kria"].replace(" ", "")))
    # ejercicios 9 y 10: umbral de confianza y census con brillo distinto
    um = _modelo_sol("41-e9-umbral")
    izq, der, gt = SAD.escena(sigma=20)
    o = um.estereo_umbral(izq, der)
    dentro = [x for x, (k, _, _) in zip(o, SAD.estereo(izq, der, 16)) if k]
    r["ej9_umbral"] = str(um.UMBRAL)
    r["ej9_no_fiables"] = pct(sum(1 for f, _, _ in dentro if not f) / len(dentro))
    ce = _modelo_sol("41-e10-census")
    izq, der, gt = SAD.escena(sigma=4)
    der2 = np.clip(der * 7 // 10 + 20, 0, 255)
    vis = visibles(gt)
    for nom, m in (("sad", SAD.mapa(izq, der2, 16, 3)), ("census", ce.mapa_census(izq, der2)),
                   ("census_igual", ce.mapa_census(izq, der))):
        ok = (m >= 0) & vis
        r[f"ej10_err_{nom}"] = pct(float(np.mean(np.abs(m[ok] - gt[ok]) > 1)))
    # ejercicios
    r["ej4_f"] = coma(focal_px(1280, 90), 0)
    r["ej4_z"] = coma(float(profundidad(40, focal_px(1280, 90), 0.12)), 2) + " m"
    r["ej4_dz"] = coma(float(error_z(profundidad(40, focal_px(1280, 90), 0.12), 1, focal_px(1280, 90), 0.12))
                       * 100, 1) + " cm"
    r["ej4_dmin"] = str(math.ceil(focal_px(1280, 90) * 0.12 / 0.5))
    r["ej4_D"] = str(math.ceil(focal_px(1280, 90) * 0.12 / 0.5) + 1)
    r["ej2_k"] = coma(math.sqrt(math.pi / 2 - 1), 3)
    t_flujo = (640 + 1 + SAD.latencia(16)) / 200e6
    r["ej8_t_flujo"] = coma(t_flujo * 1e6, 2) + " µs"
    r["ej8_t_img"] = coma(640 * 480 / 200e6 * 1e3, 2) + " ms"
    r["ej8_t_cam"] = coma(1000 / 30, 1) + " ms"
    r["ej8_x_flujo"] = coma(2 * t_flujo * 1e6, 1) + " µm"
    r["ej8_x_img"] = coma(2 * 640 * 480 / 200e6 * 1e3, 2) + " mm"
    r["ej8_x_cam"] = coma(2 / 30 * 100, 1) + " cm"
    r["ej5_ops"] = coma(operaciones(7, 64)[1])
    r["ej5_ops_dir"] = coma(operaciones(7, 64)[0])
    r["ej5_gops"] = coma(1920 * 1080 * 30 * operaciones(7, 64)[1] / 1e9, 1) + " Gop/s"
    r["ej5_bits"] = str(bits_sad(7))
    r["ej6_mem"] = coma(1920 * 2 * 2 * 8) + " bits"
    r["ej6_bram"] = str(math.ceil(1920 * 2 * 2 * 8 / (36 * 1024)))
    r["ej6_hist"] = coma(63 * 3 * 8)
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
