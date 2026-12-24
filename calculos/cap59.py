"""Cifras del capítulo 59 (Aplicaciones): {=cap59.clave}.

Salen de los modelos de hdl/59a…59d y de los diseños que reutilizan (28a, 30b, 29b, 31c, 33b, 33d, 40b,
51a, 53a, 55a), de sus resultados de entrenamiento (resultados.json), de la evidencia del banco
(evidencia/53*.json, la precisión medida en la FPGA simulada y la potencia de Vivado de
calculos/cap59_potencia.py) y de la simulación de vídeo (calculos/cap59_video.py).
Las funciones de este módulo las usan también figuras/59_graficas.py y 59_figuras.py.
Uso: python calculos/cap59.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
HDL = REPO / "hdl"
EVI = REPO / "evidencia"


def _mod(nombre, ruta):
    spec = importlib.util.spec_from_file_location(nombre, ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


ESP = _mod("modelo_59a", HDL / "59a-espectrograma" / "modelo.py")
FFT = ESP.FFT
PAL = _mod("modelo_59b", HDL / "59b-palabras" / "modelo.py")
MOD = _mod("modelo_59c", HDL / "59c-modulaciones" / "modelo.py")
CNN = _mod("modelo_55a", HDL / "55a-conv2d" / "modelo.py")


def evidencia(nombre):
    f = EVI / f"{nombre}.json"
    return json.loads(f.read_text()) if f.exists() else {}


def resultados(d):
    f = HDL / d / "resultados.json"
    return json.loads(f.read_text()) if f.exists() else {}


# ---------------------------------------------------------------- formato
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


# ---------------------------------------------------------------- aplicaciones y sus piezas
APLICACIONES = {
    "palabras": ["30b-pdm", "29b-polifasico", "29b-polifasico", "59a-espectrograma", "59b-palabras"],
    "video": ["33b-mediana", "33d-centroide", "55a-conv2d", "51a-neurona"],
    "modulaciones": ["59c-modulaciones"],
    "robot": ["59d-anomalias"],
}
NOMBRE_APP = {"palabras": "Palabras clave", "video": "Detección en vídeo",
              "modulaciones": "Modulaciones", "robot": "Anomalías en un robot"}
ECP5_25 = {"lut": 24000, "dsp": 28, "bram": 56}      # Lattice, selección de dispositivos ECP5 (LFE5U-25)
ECP5_85 = {"lut": 84000, "dsp": 156, "bram": 208}    # LFE5U-85
K26_DSP = 1248


def recursos(app, familia):
    tot = {"lut": 0, "ff": 0, "bram": 0.0, "dsp": 0}
    for d in APLICACIONES[app]:
        r = evidencia(d).get("sintesis", {}).get(familia, {}).get("recursos")
        if r is None:
            return None
        for k in tot:
            tot[k] += r[k]
    return tot


def fmax(app, familia):
    """La pieza más lenta marca el reloj común: Fmax de nextpnr (ECP5) o el objetivo cumplido (Kria)."""
    vals = []
    for d in APLICACIONES[app]:
        s = evidencia(d).get("sintesis", {}).get(familia, {})
        v = s.get("fmax_mhz") if familia != "kria" else (s.get("objetivo_mhz") if s.get("cumple") else None)
        if v is None:
            return None
        vals.append(v)
    return min(vals)


def potencia(app):
    p = evidencia("59-potencia")
    din = 0.0
    est = None
    for d in APLICACIONES[app]:
        if d not in p or p[d].get("dinamica_w") is None:
            return None
        din += p[d]["dinamica_w"]
        est = p[d]["estatica_w"]
    return din, est


# ---------------------------------------------------------------- teoría
def dsp_minimo(ops_por_s, fclk):
    return max(1, math.ceil(ops_por_s / fclk))


def productos_kws():
    """Productos reales por segundo de la cadena de palabras clave (ventana, FFT, |X|², red)."""
    fs, N = ESP.FS, ESP.N
    tramas = fs / N
    fft = (N // 2) * int(math.log2(N)) * 4            # mariposas × 4 productos reales
    return {"ventana": fs, "fft": tramas * fft, "potencia": tramas * N, "red": tramas * (384 * 32 + 32 * 6),
            "diezmado": 48000 * 40 / 2 + 24000 * 40 / 2}


def latencia_fft_muestras():
    """Muestras desde el final de una trama hasta que sale la última banda (bin N/2 - 1)."""
    N = ESP.N
    return (N // 2 - 1) + FFT.latencia(N) - (N - 1)


def q_gauss(z):
    return 0.5 * math.erfc(z / math.sqrt(2))


def p_mediana(sigma, umbral=100, fondo=16, sp=0.02):
    q = (1 - sp) * q_gauss((umbral - fondo) / sigma) + sp / 2 if sigma > 0 else sp / 2
    return sum(math.comb(9, k) * q ** k * (1 - q) ** (9 - k) for k in range(5, 10))


def cruce_teorico(rho):
    return 0.5 - np.arcsin(rho) / np.pi


def c42_dispersion(Ns=(64, 128, 256, 512, 1024, 2048, 4096), snr_db=10, n=400, semilla=53):
    """Desviación típica de |C42|/C21² estimado con N muestras de QPSK con ruido (semilla 53)."""
    rng = np.random.default_rng(semilla)
    out = []
    for N in Ns:
        v = []
        for _ in range(n):
            s = (rng.choice([-1, 1], N) + 1j * rng.choice([-1, 1], N)) / np.sqrt(2)
            sg = np.sqrt(1 / (2 * 10 ** (snr_db / 10)))
            x = s + sg * (rng.standard_normal(N) + 1j * rng.standard_normal(N))
            c21 = np.mean(np.abs(x) ** 2)
            c20 = np.mean(x ** 2)
            c42 = np.mean(np.abs(x) ** 4) - np.abs(c20) ** 2 - 2 * c21 ** 2
            v.append(c42 / c21 ** 2)
        out.append((N, float(np.mean(v)), float(np.std(v))))
    return out


def recorte_relacion(W, H, s=4, K=28):
    return ((W - K) // s + 1) * ((H - K) // s + 1)


def mac_55a():
    return sum(f["mac"] for f in CNN.operaciones())


# ---------------------------------------------------------------- todo
def cifras():
    r = {}
    fs, N, NB = ESP.FS, ESP.N, ESP.NB
    r["fs"] = coma(fs) + " Hz"
    r["trama_ms"] = coma(1000 * N / fs, 1) + " ms"
    r["clip_ms"] = coma(1000 * 24 * N / fs, 0) + " ms"
    r["res_hz"] = coma(fs / N, 1) + " Hz"
    b = ESP.BORDES
    r["banda0"] = f"{coma(int(round(b[0] * fs / N)))}–{coma(int(round(b[1] * fs / N)))} Hz"
    r["banda15"] = f"{coma(int(round(b[-2] * fs / N)))}–{coma(int(round(b[-1] * fs / N)))} Hz"
    r["bins_banda0"] = coma(int(b[1] - b[0]))
    r["bins_banda15"] = coma(int(b[-1] - b[-2]))
    lat = latencia_fft_muestras()
    r["lat_fft_muestras"] = coma(lat)
    r["lat_fft_ms"] = coma(1000 * lat / fs, 1) + " ms"
    r["lat_fft_n"] = coma(FFT.latencia(N))
    # 59a frente a 28a
    e53, e23 = evidencia("59a-espectrograma").get("sintesis", {}), evidencia("28a-fft").get("sintesis", {})
    if e53 and e23:
        for fam in ("ecp5", "kria"):
            r[f"a_lut_{fam}"] = coma(e53[fam]["recursos"]["lut"])
            r[f"a_dsp_{fam}"] = coma(e53[fam]["recursos"]["dsp"])
            r[f"a_dsp_extra_{fam}"] = coma(e53[fam]["recursos"]["dsp"] - e23[fam]["recursos"]["dsp"])
            r[f"a_lut_extra_{fam}"] = coma(e53[fam]["recursos"]["lut"] - e23[fam]["recursos"]["lut"])
        r["a_fmax_ecp5"] = coma(e53["ecp5"]["fmax_mhz"], 1) + " MHz"
        r["fft_fmax_ecp5"] = coma(e23["ecp5"]["fmax_mhz"], 1) + " MHz"
        r["a_kria_mhz"] = coma(e53["kria"]["objetivo_mhz"]) + " MHz"
        r["a_bram_ecp5"] = coma(e53["ecp5"]["recursos"]["bram"])
        r["fft_dsp_ecp5"] = coma(e23["ecp5"]["recursos"]["dsp"])
        r["poli_dsp_ecp5"] = coma(evidencia("29b-polifasico")["sintesis"]["ecp5"]["recursos"]["dsp"])
        r["a_lut_efinix"] = coma(e53["efinix"]["recursos"]["lut"])
    # presupuesto de productos
    pk = productos_kws()
    tot = sum(v for k, v in pk.items() if k != "diezmado")
    r["kws_productos_s"] = coma(tot / 1e6, 2) + " millones"
    r["kws_dsp_min"] = coma(dsp_minimo(tot, 100e6))
    r["kws_ocupacion"] = pct(tot / 100e6, 2)
    r["diezmado_productos_s"] = coma(pk["diezmado"] / 1e6, 2) + " millones"
    r["ecp5_dsp"], r["ecp5_lut"], r["ecp5_bram"] = coma(ECP5_25["dsp"]), "24 000", coma(ECP5_25["bram"])
    r["ecp5_85_dsp"] = coma(ECP5_85["dsp"])
    r["k26_dsp"] = coma(K26_DSP)
    # palabras clave
    rp = resultados("59b-palabras")
    if rp:
        r["kws_param"] = coma(rp["parametros"])
        r["kws_n_entrena"] = coma(rp["n_entrena"])
        r["kws_seg"] = coma(rp["segundos"], 0) + " s"
        for s, v in rp["por_snr"].items():
            r[f"kws_float_{s}"] = pct(v["float"])
            r[f"kws_ent_{s}"] = pct(v["entera"])
        c0 = np.array(rp["por_snr"]["0"]["confusion"])
        r["kws_n_prueba"] = coma(int(rp["por_snr"]["0"]["n"]))
        cl = rp["clases"]
        r["kws_sil_0"] = pct(c0[0, 0] / c0[0].sum())
        r["kws_otra_0"] = pct(c0[5, 5] / c0[5].sum())
        c30 = np.array(rp["por_snr"]["30"]["confusion"])
        r["kws_otra_30"] = pct(c30[5, 5] / c30[5].sum())
        r["kws_h_sat"] = pct(max(v["h_saturada"] for v in rp["por_snr"].values()), 2)
        assert cl[5] == "otra"
    ep = evidencia("59-palabras")
    if ep:
        for s, v in ep["por_snr"].items():
            r[f"kws_fpga_{s}"] = f"{v['aciertos']} de {v['n']}"
        r["kws_ciclos"] = coma(ep["ciclos"])
        r["kws_us"] = coma(ep["ciclos"] / 100, 1) + " µs"
        r["kws_n_fpga"] = coma(ep["n"])
    # modulaciones
    rm = resultados("59c-modulaciones")
    if rm:
        for s, v in rm["por_snr"].items():
            k = s.replace("-", "m")
            r[f"mod_float_{k}"] = pct(v["float"])
            r[f"mod_ent_{k}"] = pct(v["entera"])
        r["mod_sx"] = coma(rm["s_x"], 4)
        e = rm["escalas"]
        r["mod_m0_1"], r["mod_d_1"] = coma(e[0]["m0"]), coma(e[0]["desp"])
        r["mod_M_1"] = coma(e[0]["M"] * 1e3, 3) + "·10⁻³"
        r["mod_param"] = coma(sum(d1 * d2 + d2 for d1, d2 in zip(MOD.DIMS[:-1], MOD.DIMS[1:])))
    em = evidencia("59-modulaciones")
    if em:
        tot_a = sum(v["aciertos"] for v in em["por_snr"].values())
        r["mod_fpga_n"] = coma(em["n"])
        for s, v in em["por_snr"].items():
            r[f"mod_fpga_{s.replace('-', 'm')}"] = pct(v["aciertos"] / v["n"])
        r["mod_fpga_total"] = pct(tot_a / em["n"])
        r["mod_ciclos"] = coma(em["ciclos"])
    r["mod_ciclos_modelo"] = coma(MOD.ciclos())
    r["mod_mac"] = coma(sum(a * b for a, b in zip(MOD.DIMS[:-1], MOD.DIMS[1:])))
    r["mod_bloque_us"] = coma(1024 / 1e6 * 1e6 / 1, 0) + " µs"
    disp = c42_dispersion()
    d = {n: s for n, _, s in disp}
    r["c42_std_256"], r["c42_std_1024"] = coma(d[256], 3), coma(d[1024], 3)
    r["c42_media"] = coma(disp[-1][1], 2)
    r["bits_c4_12"] = coma(4 * 12 + 10)
    # vídeo
    v = evidencia("59-video")
    if v:
        ps = v["por_sigma"]
        for s, x in ps.items():
            r[f"vid_acierto_{s}"] = pct(x["aciertos"] / x["con_cifra"])
            r[f"vid_falsos_{s}"] = coma(x["pixeles_falsos"], 1)
            r[f"vid_falsas_{s}"] = f"{x['falsas']} de {x['vacias']}"
            r[f"vid_err_{s}"] = coma(x["error_centro_px"], 1) + " px"
            r[f"vid_teo_{s}"] = coma(158 * 118 * p_mediana(int(s)), 1)
        n_l = len([k for k in range(v["n"]) if k % 10 != 9])
        r["vid_limpias"] = pct(v["aciertos_limpias"] / n_l)
        r["vid_n"] = coma(n_l)
    r["vid_relacion"] = coma(recorte_relacion(160, 120))
    r["vid_relacion_vga"] = coma(recorte_relacion(640, 480))
    r["vid_mac"] = coma(mac_55a())
    r["vid_mac_desliz"] = coma(mac_55a() * recorte_relacion(160, 120) / 1e6, 1) + " millones"
    r["vid_imagen_ms"] = coma(1000 / 30, 1) + " ms"
    r["vid_lat_ms"] = coma(2000 / 30, 1) + " ms"
    r["vid_ciclos_px"] = coma(int(100e6 / (160 * 120 * 30)))
    # robot
    rr = resultados("59d-anomalias")
    if rr:
        r["rob_ent"] = pct(rr["exactitud_entera"])
        r["rob_float"] = pct(rr["exactitud_flotante"])
        r["rob_tramas_entrena"] = coma(rr["tramas_entrena"])
        r["rob_tramas_prueba"] = coma(rr["tramas_prueba"])
        X = np.array(rr["rasgos_prueba"])
        y = np.array(rr["clase_prueba"])
        for c, nom in enumerate(["normal", "golpes", "vib", "atasco"]):
            r[f"rob_z_{nom}"] = coma(float(np.mean(2 * X[y == c, 2] / 64)), 2)
    er = evidencia("59-anomalias")
    if er:
        r["rob_fpga"] = f"{er['aciertos']} de {er['tramas']}"
        r["rob_fpga_pct"] = pct(er["aciertos"] / er["tramas"])
    r["rob_trama_s"] = coma(64 / 100, 2) + " s"
    # presupuesto por aplicación
    for app in APLICACIONES:
        for fam in ("ecp5", "kria"):
            t = recursos(app, fam)
            if t:
                r[f"{app}_lut_{fam}"] = coma(int(t["lut"]))
                r[f"{app}_dsp_{fam}"] = coma(int(t["dsp"]))
                r[f"{app}_bram_{fam}"] = coma(t["bram"], 1) if fam == "kria" else coma(int(t["bram"]))
                r[f"{app}_ff_{fam}"] = coma(int(t["ff"]))
            f = fmax(app, fam)
            if f:
                r[f"{app}_mhz_{fam}"] = coma(f, 1 if fam == "ecp5" else 0) + " MHz"
        p = potencia(app)
        if p:
            r[f"{app}_din_mw"] = coma(1000 * p[0], 0) + " mW"
            r["k26_estatica_w"] = coma(p[1], 2) + " W"
    t = recursos("palabras", "ecp5")
    if t:
        r["palabras_dsp_veces"] = coma(t["dsp"] / ECP5_25["dsp"], 1)
    for d, k in (("31c-clasificador", "c26_fmax"), ("40b-kalman", "kal_fmax"), ("59d-anomalias", "rob_fmax")):
        f = evidencia(d).get("sintesis", {}).get("ecp5", {}).get("fmax_mhz")
        if f:
            r[k] = coma(f, 1) + " MHz"
    e = evidencia("59d-anomalias").get("sintesis", {})
    if e:
        r["rob_dsp_ecp5"] = coma(e["ecp5"]["recursos"]["dsp"])
        r["rob_kria_mhz"] = coma(e["kria"]["objetivo_mhz"]) + " MHz"
    r["mitchell_db"] = coma(20 * math.log10(2) / 8, 2) + " dB"
    r["mel_pend"] = coma(2595 / (700 * math.log(10)), 2)
    # soluciones
    for n in (128, 512):
        lat_n = ((n // 2 - 1) + FFT.latencia(n) - (n - 1)) / fs
        r[f"ej1_tau_{n}"] = coma(1000 * lat_n, 1) + " ms"
    r["ej1_mem_us"] = coma(N * math.log2(N) / 100, 1) + " µs"
    m = np.linspace(ESP.mel(100.0), ESP.mel(fs / 2), 17)
    fb = ESP.mel_inv(m)
    r["ej2_ancho0"] = coma(float(fb[1] - fb[0]), 0) + " Hz"
    r["ej2_ancho15"] = coma(float(fb[16] - fb[15]), 0) + " Hz"
    r["ej2_bins0"] = coma(float((fb[1] - fb[0]) / (fs / N)), 1)
    r["ej2_bins15"] = coma(float((fb[16] - fb[15]) / (fs / N)), 1)
    r["ej4_cruces"] = coma(2 * 20 / 100, 1)
    r["ej4_trama"] = coma(64 * 2 * 20 / 100, 1)
    q50 = 0.98 * q_gauss(84 / 50) + 0.01
    r["ej5_q"] = coma(q50, 4)
    r["ej5_p"] = coma(p_mediana(50) * 1e6, 2) + "·10⁻⁶"
    r["ej5_falsos"] = coma(158 * 118 * p_mediana(50), 2)
    T = 100
    while 158 * 118 * p_mediana(60, umbral=T) > 0.1:
        T += 1
    r["ej5_umbral"] = coma(T)
    for k, v in pk.items():
        r[f"ej6_{k}"] = coma(v / 1e3, 0) + " mil"
    r["ej6_total"] = coma(tot / 1e6, 2) + " millones"
    t = recursos("palabras", "ecp5")
    if t:
        r["ej6_eta"] = pct((tot + pk["diezmado"]) / (t["dsp"] * 100e6), 3)
    r["ej7_bits_fuera"] = coma(4 * 12 + 10 - 48)
    r["ej7_rel"] = "2⁻³²"
    p = potencia("palabras")
    if p:
        rt = fs / N
        r["ej8_mj"] = coma(1000 * (p[0] + p[1]) / rt, 1) + " mJ"
        r["ej8_frac"] = pct(p[1] / (p[0] + p[1]))
        r["ej8_horas"] = coma(3.7 * 1.0 / (p[0] + p[1]), 1) + " h"
        r["ej8_w"] = coma(p[0] + p[1], 2) + " W"
    rng = np.random.default_rng(53)                  # la ráfaga del banco de 59-e9-vad
    n = np.arange(20 * N)
    x = rng.normal(0, 30, len(n))
    x[5 * N:11 * N] += 8000 * np.sin(2 * np.pi * 1000 * n[5 * N:11 * N] / fs)
    S = ESP.espectrograma(np.round(x).astype(int)).sum(axis=1)
    sil, ton = np.r_[S[:5], S[11:]], S[5:11]
    r["ej9_sil"] = f"{coma(int(sil.min()))} y {coma(int(sil.max()))}"
    r["ej9_ton"] = f"{coma(int(ton.min()))} y {coma(int(ton.max()))}"
    r["ej11_prod"] = coma(256)
    r["ej11_prod_s"] = coma(256 * fs / N / 1e3, 1) + " mil"
    return r


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
