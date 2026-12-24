"""Cifras del capítulo 55 (Redes convolucionales en hardware): {=cap55.clave}.

Salen del modelo y de la red entrenada de hdl/55a-conv2d (modelo.py, red.json, resultados.json),
de la evidencia del banco (evidencia/55a-conv2d.json y la traza 55a-plegado) y de NumPy.
Las funciones de este módulo las usan también figuras/55_graficas.py y figuras/55_figuras.py.

Uso: python calculos/cap55.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
D49 = REPO / "hdl" / "55a-conv2d"


def _modelo():
    spec = importlib.util.spec_from_file_location("modelo_55a", D49 / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


M = _modelo()
# formas de un bloque de 18 kbit (capítulo 2): profundidad × anchura
FORMAS_18K = [(16384, 1), (8192, 2), (4096, 4), (2048, 9), (1024, 18), (512, 36)]
# multiplicadores de cada chip (tabla del capítulo 2)
DSP = {"iCE40 UP5K": 8, "ECP5 25K": 28, "GW2A-18": 48, "K26": 1248}
FCLK = 100e6     # reloj del banco y de las cuentas de caudal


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


# ---------------------------------------------------------------- teoría
def tamano(H, K=3, p=0, s=1):
    return (H + 2 * p - K) // s + 1


def mac_capa(H, W, CI, CO, K=3):
    return tamano(H, K) * tamano(W, K) * CO * K * K * CI


def duplicacion(H, K=3):
    """Elementos de la matriz de im2col frente a los de la imagen (mismo número de canales)."""
    return tamano(H, K) ** 2 * K * K / H ** 2


def memoria_linea(W, CI, B=8, K=3):
    return (K - 1) * W * CI * B


def bloques(W, ancho):
    """Bloques de 18 kbit para una memoria de W palabras de «ancho» bits (la mejor forma)."""
    return min(math.ceil(ancho / a) * math.ceil(W / d) for d, a in FORMAS_18K)


def plegados(CI, CO, K=3):
    """(PI, PO, P, F) para los divisores de CI y CO."""
    out = []
    for pi in [d for d in range(1, CI + 1) if CI % d == 0]:
        for po in [d for d in range(1, CO + 1) if CO % d == 0]:
            out.append((pi, po, K * K * pi * po, (CI // pi) * (CO // po)))
    return out


def cola_conv2(F, S):
    """Píxeles que esperan como máximo en una cola delante de conv2 durante una imagen:
    llegan cada 2S ciclos en las líneas impares del máximo 1; los de las columnas 0 y 1 o de
    las dos primeras líneas solo pasan por la ventana; los demás ocupan F ciclos."""
    llegadas = [((2 * y + 1) * 26 + 2 * x + 1) * S for y in range(13) for x in range(13)]
    libre, maximo, fin = 0, 0, []
    for k, t in enumerate(llegadas):
        y, x = divmod(k, 13)
        inicio = max(t, libre)
        libre = inicio + (F if (x >= 2 and y >= 2) else 1)
        fin.append(inicio)
        maximo = max(maximo, sum(1 for j in range(k + 1) if fin[j] > t) )
    return maximo


def mnist_prueba():
    spec = importlib.util.spec_from_file_location("mnist48", REPO / "hdl" / "53a-mlp-mnist" / "mnist.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m.cargar("test")


def evidencia():
    f = REPO / "evidencia" / "55a-conv2d.json"
    return json.loads(f.read_text(encoding="utf-8")) if f.exists() else {}


def traza():
    f = REPO / "evidencia" / "trazas" / "55a-plegado.json"
    return json.loads(f.read_text(encoding="utf-8"))["datos"] if f.exists() else None


def latencia_traza():
    """Ciclos entre el píxel que completa la ventana de conv2 (p1_val con dentro) y su salida."""
    d = traza()
    if d is None:
        return None
    ent = [i for i, v in enumerate(d["p1_val"]) if v == 1]
    sal = [i for i, v in enumerate(d["c2_val"]) if v == 1]
    act = [i for i, v in enumerate(d["act"]) if v == 1]
    e = max(i for i in ent if i < act[0])
    return sal[0] - e, act[0] - e, M.ciclos_por_pixel(4, 8)


def main():
    c = {}
    R = M.carga_red()
    res = json.loads((D49 / "resultados.json").read_text(encoding="utf-8"))
    ops = M.operaciones()
    for f in ops:
        n = f["capa"]
        c[f"mac_{n}"] = coma(f["mac"])
        c[f"pesos_{n}"] = coma(f["pesos"])
    mac_tot = sum(f["mac"] for f in ops)
    c["mac_total"] = coma(mac_tot)
    c["pesos_total"] = coma(sum(f["pesos"] for f in ops))
    c["frac_mac_conv"] = pct(sum(f["mac"] for f in ops[:2]) / mac_tot, 1)
    c["frac_pesos_densa"] = pct(ops[2]["pesos"] / sum(f["pesos"] for f in ops), 1)
    c["bits_pesos"] = coma(8 * sum(r["W"].size for r in R.values()) + 32 * sum(r["b"].size for r in R.values()))
    # reutilización
    c["rw_conv1"], c["rw_conv2"] = coma(26 * 26), coma(11 * 11)
    c["ra_conv1"], c["ra_conv2"] = coma(9 * 4), coma(9 * 8)
    # im2col
    c["dup_c1"] = coma(duplicacion(28), 2)
    c["dup_c2"] = coma(duplicacion(13), 2)
    c["dup_vga"] = coma(duplicacion(640), 2)
    c["xt_c2_filas"], c["xt_c2_cols"] = coma(9 * 4), coma(11 * 11)
    # line buffers
    c["lb_c1"] = coma(memoria_linea(28, 1)) + " bits"
    c["lb_c2"] = coma(memoria_linea(13, 4)) + " bits"
    c["lb_vga1"] = coma(memoria_linea(640, 1)) + " bits"
    c["lb_vga64"] = coma(memoria_linea(640, 64)) + " bits"
    c["bloques_vga1"] = coma(bloques(640, 2 * 8))
    c["bloques_vga16"] = coma(bloques(640, 2 * 8 * 16))
    c["bloques_vga64"] = coma(bloques(640, 2 * 8 * 64))
    c["bloques_vga64_min"] = coma(math.ceil(memoria_linea(640, 64) / 18432))
    c["bloques_vga64_extra"] = pct(bloques(640, 2 * 8 * 64) / math.ceil(memoria_linea(640, 64) / 18432) - 1, 0)
    mac_vga = mac_capa(480, 640, 16, 32)
    p30 = 30 * mac_vga / 300e6
    c["p_vga30_300"] = coma(int(math.ceil(p30)))
    c["frac_k26_vga30"] = pct(p30 / DSP["K26"], 0)
    c["bloques_c2"] = coma(bloques(13, 2 * 8 * 4))
    c["pool_c1"] = coma(13 * 32) + " bits"
    # plegado
    c["f_c1"], c["f_c2"] = coma(M.ciclos_por_pixel(1, 4)), coma(M.ciclos_por_pixel(4, 8))
    c["p_c1"], c["p_c2"] = coma(9), coma(9)
    c["mac_ciclo_max_c2"] = coma(9 * 4 * 8)
    S = M.SEPARACION
    c["sep"] = coma(S)
    c["sep2"] = coma(2 * S)
    c["mult_55a"] = coma(9 + 9)
    c["ciclos_imagen"] = coma(28 * 28 * S)
    c["t_imagen_us"] = coma(28 * 28 * S / FCLK * 1e6, 2) + " µs"
    c["imagenes_s"] = coma(int(round(FCLK / (28 * 28 * S))))
    c["mpix_s"] = coma(FCLK / S / 1e6, 2) + " Mpíxeles/s"
    c["util_c1"] = pct(M.ciclos_por_pixel(1, 4) / S, 0)
    c["util_c2"] = pct(M.ciclos_por_pixel(4, 8) / (2 * S), 0)
    c["util_media_c2"] = pct(M.ciclos_por_pixel(4, 8) * 11 * 11 / (28 * 28 * S), 1)
    c["vga_fps30_mpix"] = coma(640 * 480 * 30 / 1e6, 2) + " Mpíxeles/s"
    # ejercicios
    c["e4_h"] = coma(tamano(32))
    c["e4_mac"] = coma(mac_capa(32, 32, 16, 32))
    c["e4_pesos"] = coma(32 * (9 * 16 + 1))
    c["e4_rw"], c["e4_ra"] = coma(30 * 30), coma(9 * 32)
    c["e4_bytes_w"] = coma(32 * 9 * 16)
    c["e4_xt"] = coma(9 * 16 * 30 * 30)
    c["e4_img"] = coma(32 * 32 * 16)
    for ci in (8, 32):
        c[f"e5_m{ci}"] = coma(memoria_linea(640, ci))
        c[f"e5_b{ci}"] = coma(bloques(640, 16 * ci))
        c[f"e5_min{ci}"] = coma(math.ceil(memoria_linea(640, ci) / 18432))
        c[f"e5_b{ci}_512"] = coma(bloques(512, 16 * ci))
        c[f"e5_forma{ci}"] = "{} × {}".format(*min(FORMAS_18K, key=lambda f: math.ceil(16 * ci / f[1]) * math.ceil(640 / f[0])))
    media2 = 28 * 28 * S / (13 * 13)
    c["e6_media"] = coma(media2, 1)
    c["e6_factor"] = coma(media2 / 32, 2)
    c["e6_f_partida"] = coma(2 * 32)
    c["e6_cola"] = coma(cola_conv2(2 * 32, S))
    c["e6_periodo"] = coma(2 * 26 * S)
    mac7 = mac_capa(480, 640, 3, 16)
    c["e7_mac"] = coma(mac7)
    c["e7_p"] = coma(30 * mac7 / 150e6, 1)
    c["e7_bloques"] = coma(bloques(640, 2 * 8 * 3))
    c["e7_m"] = coma(memoria_linea(640, 3))
    c["e8_pool"] = coma(2)
    c["e11_mac"] = coma(3 * 3 * 16 * 9 * 8)
    c["e11_pesos"] = coma(16 * (9 * 8 + 1))
    c["e11_f"] = coma(8 * 16)
    c["e11_sep"] = coma(4 * S)
    # precisión
    c["prec_float"] = pct(res["precision_float"])
    c["prec_int8"] = pct(res["precision_int8"])
    c["prec_dif"] = coma(100 * (res["precision_float"] - res["precision_int8"]), 2) + " puntos"
    c["coinciden"] = pct(res["coinciden"])
    c["n_fallos"] = coma(int(round((1 - res["precision_int8"]) * 10000)))
    c["parametros"] = coma(res["parametros"])
    c["seg_ent"] = coma(res["segundos_entrenamiento"], 0) + " s"
    c["epocas"] = coma(json.loads((D49 / "red.json").read_text())["epocas"])
    c["m0_c1"] = coma(int(R["conv1"]["m0"][0]))
    c["desp_c1"] = coma(int(R["conv1"]["desp"][0]))
    c["acc_c1"], c["acc_c2"] = coma(M.anchura_acumulador(1)), coma(M.anchura_acumulador(4))
    # matriz de confusión de la red de 8 bits en las 10 000 imágenes de prueba
    X, y = mnist_prueba()
    pred = M.clasifica(R, X.reshape(-1, 28, 28).astype(np.int64))
    cm = np.zeros((10, 10), int)
    np.add.at(cm, (y.astype(int), pred), 1)
    pares = cm + cm.T
    np.fill_diagonal(pares, 0)
    orden = sorted(((pares[i, j], i, j) for i in range(10) for j in range(i + 1, 10)), reverse=True)
    for n, (v, i, j) in enumerate(orden[:3], 1):
        c[f"par{n}"] = f"{i} con {j}"
        c[f"par{n}_n"] = coma(int(v))
    d16 = np.load(D49 / "tb" / "mnist16.npz")
    c["aciertos16"] = coma(int((M.clasifica(R, d16["x"].astype(np.int64)) == d16["y"]).sum()))
    lt = latencia_traza()
    if lt:
        c["lat_c2"], c["arranque_c2"] = coma(lt[0]), coma(lt[1])
        c["lat0_c2"] = coma(lt[0] - lt[2])
        c["lat_c1"] = coma(lt[0] - lt[2] + M.ciclos_por_pixel(1, 4))
        l0 = lt[0] - lt[2]
        c["e8_c2_rapida"] = coma(l0 + 8)
        c["e8_c1_po2"] = coma(l0 + 2)
        c["e8_total"] = coma(2 * l0 + 4 + 32 + 2 + 2)
    # síntesis
    ev = evidencia().get("sintesis", {})
    for fam in ("ice40", "ecp5", "gowin", "xilinx", "intel", "efinix", "gatemate", "nexus", "kria"):
        s = ev.get(fam, {})
        r = s.get("recursos")
        if not r:
            continue
        for k in ("lut", "ff", "bram", "dsp"):
            v = r.get(k)
            if v is not None:
                c[f"{k}_{fam}"] = coma(int(round(float(v))))
        if s.get("fmax_mhz"):
            c[f"fmax_{fam}"] = coma(float(s["fmax_mhz"]), 1) + " MHz"
        for k in ("objetivo_mhz", "wns_ns"):
            if s.get(k) is not None:
                c[f"{k}_{fam}"] = coma(float(s[k]), 2 if k == "wns_ns" else 0) + (" ns" if k == "wns_ns" else " MHz")
    if ev.get("ecp5", {}).get("recursos"):
        c["dsp_req_ecp5"] = coma(int(ev["ecp5"]["recursos"]["dsp"]) - 18)
        cel = ev.get("gowin", {}).get("celdas", {})
        c["mult9_gowin"] = coma(int(cel.get("MULT9X9", 0)))
        ci = ev.get("intel", {}).get("celdas", {})
        c["mlab_intel"] = coma(int(ci.get("MISTRAL_MLAB", 0)))
        c["m10k_intel"] = coma(int(ci.get("MISTRAL_M10K", 0)))
        c["mult18_gowin"] = coma(int(cel.get("MULT18X18", 0)))
        c["lut_ratio_efinix"] = coma(ev["efinix"]["recursos"]["lut"] / ev["ecp5"]["recursos"]["lut"], 1)
        c["lut_mult_ice40"] = coma(18 + 2 - int(ev["ice40"]["recursos"]["dsp"]))
    if "fmax_mhz" in ev.get("ecp5", {}):
        f = float(ev["ecp5"]["fmax_mhz"]) * 1e6
        c["imagenes_s_ecp5"] = coma(int(f / (28 * 28 * S)))
    print(json.dumps(c, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main()
