"""Cifras del capítulo 24 (Memorias externas: SDRAM, DDR y HyperRAM): {=cap24.clave}.

Salen de:
  - hdl/24a-sdram/modelo.py: la SDRAM EM638325 de la Colorlight i5 (Etron, Rev. 3.2, 2015, tabla 16) y las
    fórmulas del caudal del controlador 24a;
  - la evidencia del banco: evidencia/24-caudal-*.json (caudal medido por las pruebas), 24-mutantes.json
    (hdl/24a-sdram/mutantes.py) y 24a-sdram.json (síntesis, cuando el Orquestador la lance);
  - hojas de datos citadas en el capítulo: Micron 2Gb DDR3L (2Gb_DDR3L.pdf Rev. N 07/16, -125),
    Micron 8Gb DDR4 (8gb_ddr4_dram.pdf Rev. N 06/18, -083E) y Cypress S27KL0642 HyperRAM (002-24692 Rev. *F).
Las funciones las usan también figuras/24_graficas.py y figuras/24_figuras.py.

Uso: python calculos/cap24.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]
EVI = REPO / "evidencia"
PENDIENTE = "a sintetizar"


def _mod(nombre, ruta):
    spec = importlib.util.spec_from_file_location(nombre, ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


M = _mod("modelo_24a", REPO / "hdl" / "24a-sdram" / "modelo.py")
P = M.PARAMETROS_100
F_MHZ = 100

# ---------------------------------------------------------------- hojas de datos (ns salvo indicación)
EM = dict(M.TIEMPOS_NS, tREFI=M.TREFI_US * 1e3, ancho=32, f_max=166, bancos=4, filas=2048, cols=256)
# Micron MT41K128M16JT-125 (DDR3L-1600, 11-11-11), tabla 73 y AC: 8 bancos, 16K filas, 1K columnas, x16
DDR3 = dict(tCK=1.25, CL=13.75, tRCD=13.75, tRP=13.75, tRAS=35, tRC=48.75, tRFC=160, tREFI=7800, tWR=15,
            tRRD=7.5, tFAW=40, tWTR=7.5, mts=1600, ancho=16, bancos=8, filas=16384, cols=1024, BL=8)
# Micron MT40A512M16 -083E (DDR4-2400, 16-16-16), tabla 1 y tabla 51 (8Gb)
DDR4 = dict(mts=2400, CL=13.32, tRCD=13.32, tRP=13.32, tRFC=350, tRFC16=550, tREFI=7800)
# Cypress S27KL0642: 200 MHz, DDR de 8 bits, latencia inicial por defecto 7 relojes, tCSM 4 µs (85 °C)
HYPER = dict(f=200, lat=7, tcsm_us=4.0, tacc=35, ca=3, mbps=400)
KRIA = dict(ancho=64, mts=2400)        # DDR4 del K26 (AMD DS987, como en el capítulo 52)


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, int):
        s = f"{abs(v):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(v))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def pct(v, dec=1):
    return coma(100 * v, dec) + " %"


def mbs(v, dec=0):
    return coma(v / 1e6, dec) + " MB/s"


def gbs(v, dec=1):
    return coma(v / 1e9, dec) + " GB/s"


def evidencia(nombre):
    f = EVI / f"{nombre}.json"
    return json.loads(f.read_text(encoding="utf-8")) if f.exists() else {}


# ---------------------------------------------------------------- teoría
def retencion(tau, vdd=1.0, dv_min=0.02, cb_cs=5.0):
    """t_ret = τ ln(V_DD / (V_DD/2 + ΔV_min (1 + C_b/C_s))): el «1» se lee mientras la señal de la línea de
    bit supera ΔV_min. Devuelve inf si ni la celda recién escrita da señal suficiente."""
    umbral = vdd / 2 + dv_min * (1 + cb_cs)
    return tau * math.log(vdd / umbral) if umbral < vdd else 0.0


def senal(v_celda, vdd=1.0, cb_cs=5.0):
    """ΔV de la línea de bit precargada a V_DD/2 al conectar la celda: reparto de carga."""
    return (v_celda - vdd / 2) / (1 + cb_cs)


def frac_refresco(trfc, trefi):
    return trfc / trefi


def pico(f_hz, ancho_bits, flancos=1):
    return f_hz * flancos * ancho_bits / 8


def eta_rafaga(L, tm):
    return L / (L + tm)


def eta_aciertos(h, tm):
    return 1 / (1 + (1 - h) * tm)


def eta_entrelazado(B, tBL, tRC, tRRD, tFAW=None):
    """Máximo de palabras útiles por ciclo con accesos al azar y órdenes solapadas en B bancos."""
    lim = [1.0, B * tBL / tRC, tBL / tRRD]
    if tFAW:
        lim.append(4 * tBL / tFAW)
    return min(lim)


def eta_giro(k, L, t_rw, t_wr):
    """k ráfagas de L palabras de lectura y k de escritura, alternadas: se pierden t_rw y t_wr ciclos."""
    return 2 * k * L / (2 * k * L + t_rw + t_wr)


def eta_hyper(n_bytes, k=2, lat=HYPER["lat"], ca=HYPER["ca"]):
    """Fracción de relojes con datos en una transacción HyperBus de n bytes (2 bytes por reloj)."""
    return (n_bytes / 2) / (ca + k * lat + n_bytes / 2)


def hyper_n_max(k=2, f=HYPER["f"], tcsm=HYPER["tcsm_us"], lat=HYPER["lat"], ca=HYPER["ca"]):
    return int(2 * (tcsm * f - ca - k * lat))


def video(w, h, fps, bytes_px):
    return w * h * fps * bytes_px


def coste_refresco_ciclos(p=P):
    return M.ciclos_refresco(p)


def prediccion_secuencial(n=4096, p=P, abierta=True):
    """Ciclos por palabra previstos en lecturas consecutivas, con el refresco: η_patrón · (1 − c_ref/tREFI),
    y tras cada refresco hay que volver a abrir la fila (tRCD más)."""
    e = M.eficiencia_secuencial(p, abierta, n)
    perd = (coste_refresco_ciclos(p) + (p["tRCD"] if abierta else 0)) / p["tREFI"]
    return e * (1 - perd)


def prediccion_aleatoria(p=P, abierta=True):
    t = M.ciclos_aleatorio(p, abierta)
    return (1 / t) * (1 - coste_refresco_ciclos(p) / p["tREFI"])


def medidas():
    r = {}
    for k, nom in (("seq", "24-caudal-secuencial"), ("al", "24-caudal-aleatorio"),
                   ("seq_ap", "24-caudal-secuencial-ap"), ("al_ap", "24-caudal-aleatorio-ap")):
        e = evidencia(nom)
        if e:
            r[k] = e
    return r


def ejercicios():
    r = {}
    # 1: reparto de carga con Cs = 20 fF, Cb = 120 fF, VDD = 1,2 V
    for k, vc in (("", 1.2), ("30", 0.7 * 1.2), ("0", 0.0)):
        r[f"ej1_dv{k}"] = coma(1000 * C_senal(vc, 1.2, 120 / 20), 1) + " mV"
    # 2: τ se divide por dos cada 10 °C
    r["ej2_factor"] = str(2 ** ((85 - 45) // 10))
    # 3: refresco
    trefi = 64e6 / 8192
    r["ej3_trefi"] = coma(trefi / 1e3, 4) + " µs"
    for t in (160, 350, 550):
        r[f"ej3_f{t}"] = pct(t / trefi, 2)
    p166 = M.ciclos(166)
    for f, p in ((100, P), (166, p166)):
        c = M.ciclos_refresco(p)
        r[f"ej3_c{f}"] = str(c)
        r[f"ej3_trefi{f}"] = coma(p["tREFI"])
        r[f"ej3_frac{f}"] = pct(c / p["tREFI"], 2)
    r["ej3_trp166"], r["ej3_trfc166"] = str(p166["tRP"]), str(p166["tRFC"])
    # 5: entrelazado en la DDR3L-1600 x16
    tc = DDR3["tCK"]
    trc, trrd, tfaw = math.ceil(DDR3["tRC"] / tc), max(4, math.ceil(DDR3["tRRD"] / tc)), math.ceil(DDR3["tFAW"] / tc)
    b = 1
    while 4 * b / trc < 4 * 4 / tfaw:
        b += 1
    r["ej5_b"] = str(b)
    r["ej5_faw"] = coma(4 * 4 / tfaw, 2)
    r["ej5_rrd"] = coma(4 / trrd, 2)
    tbl = 1
    while min(8 * tbl / trc, tbl / trrd, 4 * tbl / tfaw) < 1:
        tbl += 1
    r["ej5_tbl"] = str(tbl)
    r["ej5_bl"] = str(2 * tbl)
    # 6: la EM638325-6 a 133 MHz
    p133 = M.ciclos(133)
    tck = 1e3 / 133
    for k in ("tRCD", "tRP", "tRAS", "tRC", "tRFC", "CL"):
        r[f"ej6_{k}"] = str(p133[k])
    lat = [p133["CL"], p133["tRCD"] + p133["CL"], p133["tRP"] + p133["tRCD"] + p133["CL"]]
    for n, v in zip(("hit", "cerr", "conf"), lat):
        r[f"ej6_{n}"] = str(v)
        r[f"ej6_{n}_ns"] = coma(v * tck, 1) + " ns"
    t = M.ciclos_aleatorio(p133, True)
    r["ej6_t"] = coma(t, 2)
    r["ej6_tck"] = coma(tck, 2) + " ns"
    r["ej6_bw"] = mbs(pico(133e6, 32) / t, 1)
    # 7: framebuffer 800 × 600 y cámara 640 × 480
    v1, v2 = video(800, 600, 60, 2), video(640, 480, 30, 2)
    r["ej7_vid"], r["ej7_cam"], r["ej7_tot"] = mbs(v1, 1), mbs(v2, 1), mbs(v1 + v2, 1)
    tm = P["tRP"] + P["tRCD"]
    e_r = eta_rafaga(256, tm)
    e_g = eta_giro(1, 256, P["CL"], 0)
    ef = pico(100e6, 32) * e_r * e_g * (1 - coste_refresco_ciclos() / P["tREFI"])
    r["ej7_er"], r["ej7_eg"], r["ej7_ef"] = pct(e_r), pct(e_g), mbs(ef)
    r["ej7_uso"] = pct((v1 + v2) / ef, 0)
    r["ej7_libre"] = pct(1 - (v1 + v2) / ef, 0)
    # 8: HyperRAM
    for n in (32, 64, 512):
        for k in (1, 2):
            e = eta_hyper(n, k)
            r[f"ej8_{n}_k{k}"] = pct(e, 1)
            r[f"ej8_{n}_k{k}_bw"] = mbs(pico(200e6, 8, 2) * e)
    r["ej8_nmax1us"] = coma(hyper_n_max(2, tcsm=1.0))
    obj = pico(100e6, 32) * prediccion_secuencial() / pico(200e6, 8, 2)
    n = 2
    while eta_hyper(n, 2) < obj:
        n += 2
    r["ej8_n_igual"] = coma(n)
    r["ej8_obj"] = pct(obj, 1)
    r["ej1_vc30"] = coma(0.7 * 1.2, 2) + " V"
    r["ej4_rp_ras"] = str(P["tRP"] + P["tRAS"])
    # 9 y 10: soluciones HDL
    e9 = evidencia("24-e9-caudal")
    if e9:
        s, a = e9["secuencial"], e9["aleatoria"]
        r["ej9_seq_ciclos"], r["ej9_act"] = coma(s["ciclos"]), str(s["act"])
        r["ej9_al_t"] = coma(a["ciclos"] / a["palabras"], 2)
    e10 = evidencia("24-e10-medidas")
    if e10:
        s, a = e10["secuencial"], e10["aleatoria"]
        r["ej10_seq_h"] = coma(s["h"], 4)
        r["ej10_seq_ac"], r["ej10_seq_ce"], r["ej10_seq_co"] = (coma(s[k]) for k in
                                                                ("n_acierto", "n_cerrado", "n_conflicto"))
        r["ej10_seq_eta"] = pct(eta_aciertos(s["h"], tm))
        r["ej10_al_h"] = coma(a["h"], 3)
        r["ej10_al_co"] = coma(a["n_conflicto"])
        r["ej10_mezcla_h"] = coma(e10["mezcla"]["h"], 3)
    return r


def C_senal(vc, vdd, cb_cs):
    return senal(vc, vdd, cb_cs)


# ---------------------------------------------------------------- todo
def cifras():
    r = {}
    tck = 1e3 / F_MHZ
    # la memoria y sus tiempos
    r["f"] = f"{F_MHZ} MHz"
    r["tck"] = coma(tck, 0) + " ns"
    for k, v in M.TIEMPOS_NS.items():
        r[f"em_{k}"] = coma(v) + " ns"
        r[f"c_{k}"] = str(P[k])
    r["c_tWR"], r["c_tMRD"], r["c_CL"] = str(P["tWR"]), str(P["tMRD"]), str(P["CL"])
    r["c_tREFI"] = coma(P["tREFI"])
    r["c_tINIT"] = coma(P["tINIT"])
    r["em_tREFI"] = coma(M.TREFI_US, 1) + " µs"
    r["em_mbit"] = coma(M.BANCOS * M.FILAS * M.COLUMNAS * M.ANCHO // (1 << 20)) + " Mbit"
    r["em_fila_bytes"] = coma(M.COLUMNAS * M.ANCHO // 8) + " bytes"
    r["em_bits_dir"] = str(int(math.log2(M.BANCOS * M.FILAS * M.COLUMNAS)))
    r["mrs_hex"] = f"0x{P['CL'] << 4:x}"
    r["em_fmax"] = f"{EM['f_max']} MHz"
    r["em_mts"] = f"{EM['f_max']} MT/s"
    for pre, d in (("d3", DDR3), ("d4", DDR4)):
        r[f"{pre}_mts"] = coma(d["mts"]) + " MT/s"
        for k in ("CL", "tRCD", "tRP", "tRFC"):
            r[f"{pre}_{k}"] = coma(d[k], 2 if d[k] % 1 else 0) + " ns"
        r[f"{pre}_tREFI"] = coma(d["tREFI"] / 1e3, 1) + " µs"
    for k in ("tRAS", "tRC", "tWR", "tFAW"):
        r[f"d3_{k}"] = coma(DDR3[k], 2 if DDR3[k] % 1 else 0) + " ns"
    r["d3_cl_ck"] = str(round(DDR3["CL"] / DDR3["tCK"]))
    r["d4_cl_ck"] = "16"
    r["d4_trfc16"] = coma(DDR4["tRFC16"]) + " ns"
    r["h_f"] = f"{HYPER['f']} MHz"
    r["h_tacc"] = f"{HYPER['tacc']} ns"
    # redondeos a 100 MHz: lo que se pierde por cuantificar el tiempo en ciclos
    r["redondeo_trcd"] = coma(P["tRCD"] * tck - M.TIEMPOS_NS["tRCD"], 0) + " ns"
    p166 = M.ciclos(166)
    r["c166_trcd"], r["c166_cl"], r["c166_trc"] = str(p166["tRCD"]), str(p166["CL"]), str(p166["tRC"])
    # celda
    tau = 1.0
    r["ret_frac"] = coma(retencion(tau), 2)
    r["senal_mv"] = coma(1000 * senal(1.0), 0) + " mV"
    r["senal_mv_10"] = coma(1000 * senal(1.0, cb_cs=10), 0) + " mV"
    # refresco
    r["fref_em"] = pct(frac_refresco(EM["tRFC"], EM["tREFI"]), 2)
    r["fref_ddr3"] = pct(frac_refresco(DDR3["tRFC"], DDR3["tREFI"]), 2)
    r["fref_ddr4"] = pct(frac_refresco(DDR4["tRFC"], DDR4["tREFI"]), 2)
    r["fref_ddr4_16"] = pct(frac_refresco(DDR4["tRFC16"], DDR4["tREFI"]), 2)
    r["fref_ddr4_caliente"] = pct(frac_refresco(DDR4["tRFC"], DDR4["tREFI"] / 2), 1)
    r["ref_n"] = "4096"
    r["ref_ctrl_ciclos"] = str(coste_refresco_ciclos())
    r["fref_ctrl"] = pct(coste_refresco_ciclos() / P["tREFI"], 2)
    # caudal de pico
    b100 = pico(100e6, 32)
    b166 = pico(166e6, 32)
    r["pico_100"] = mbs(b100)
    r["pico_166"] = mbs(b166)
    r["pico_ddr3"] = gbs(pico(DDR3["mts"] * 1e6, 16), 1)
    r["pico_arty_litedram"] = gbs(pico(800e6, 16), 1)
    r["pico_kria"] = gbs(pico(KRIA["mts"] * 1e6, 64), 1)
    r["pico_hyper"] = mbs(pico(HYPER["f"] * 1e6, 8, 2))
    r["pico_tn20k_48"] = mbs(pico(48e6, 32))
    # latencias de un acceso (ns)
    r["lat_hit_em"] = coma(P["CL"] * tck, 0) + " ns"
    r["lat_cerrada_em"] = coma((P["tRCD"] + P["CL"]) * tck, 0) + " ns"
    r["lat_conflicto_em"] = coma((P["tRP"] + P["tRCD"] + P["CL"]) * tck, 0) + " ns"
    r["lat_hit_ddr3"] = coma(DDR3["CL"], 2) + " ns"
    r["lat_conflicto_ddr3"] = coma(DDR3["tRP"] + DDR3["tRCD"] + DDR3["CL"], 2) + " ns"
    r["lat_conflicto_ddr4"] = coma(DDR4["tRP"] + DDR4["tRCD"] + DDR4["CL"], 2) + " ns"
    r["ddr4_ns"] = coma(DDR4["CL"], 2) + " ns"
    # eficiencia frente a la ráfaga y a los aciertos
    tm = P["tRP"] + P["tRCD"]
    r["tm"] = str(tm)
    r["tm_ddr3"] = str(round((DDR3["tRP"] + DDR3["tRCD"]) / DDR3["tCK"]))
    for L in (1, 8, 64, 256):
        r[f"eta_L{L}"] = pct(eta_rafaga(L, tm))
    r["L_90"] = str(math.ceil(9 * tm))
    r["eta_h0"] = pct(eta_aciertos(0, tm))
    r["eta_h90"] = pct(eta_aciertos(0.9, tm))
    r["eta_h_seq"] = pct(eta_aciertos(1 - 1 / M.COLUMNAS, tm))
    # acceso aleatorio
    r["t_al"] = coma(M.ciclos_aleatorio(P, True), 2)
    r["t_al_otro"] = str(P["tRP"] + P["tRCD"] + 1)
    r["t_al_mismo"] = str(P["tRP"] + max(P["tRCD"] + 1, P["tRAS"], P["tRC"] - P["tRP"]))
    r["t_al_b1"] = coma(M.ciclos_aleatorio(P, True, b=1), 2)
    r["t_al_b16"] = coma(M.ciclos_aleatorio(P, True, b=16), 2)
    r["eta_al"] = pct(1 / M.ciclos_aleatorio(P, True))
    r["t_al_ap"] = coma(M.ciclos_aleatorio(P, False), 2)
    r["eta_seq_ap"] = pct(M.eficiencia_secuencial(P, False))
    r["t_seq_ap"] = str(round(1 / M.eficiencia_secuencial(P, False)))
    r["eta_seq"] = pct(M.eficiencia_secuencial(P, True))
    # entrelazado
    r["ent_em_b4"] = pct(eta_entrelazado(4, 1, P["tRC"], P["tRRD"]), 0)
    tc = DDR3["tCK"]
    d3 = dict(tBL=DDR3["BL"] / 2, tRC=math.ceil(DDR3["tRC"] / tc), tRRD=max(4, math.ceil(DDR3["tRRD"] / tc)),
              tFAW=math.ceil(DDR3["tFAW"] / tc))
    r["d3_trc_ck"], r["d3_trrd_ck"], r["d3_tfaw_ck"] = str(d3["tRC"]), str(d3["tRRD"]), str(d3["tFAW"])
    r["ent_ddr3_b8"] = pct(eta_entrelazado(8, **d3), 0)
    r["ent_ddr3_b8_sinfaw"] = pct(eta_entrelazado(8, d3["tBL"], d3["tRC"], d3["tRRD"]), 0)
    r["ent_ddr3_b1"] = pct(eta_entrelazado(1, **d3), 0)
    r["ganancia_ent_em"] = coma(eta_entrelazado(4, 1, P["tRC"], P["tRRD"]) * M.ciclos_aleatorio(P, True), 1)
    # giro del bus
    r["giro_rw"] = str(P["CL"])
    r["eta_giro_k1"] = pct(eta_giro(1, 1, P["CL"], 0))
    r["eta_giro_k16"] = pct(eta_giro(16, 1, P["CL"], 0))
    r["d3_twtr_ck"] = str(max(4, math.ceil(DDR3["tWTR"] / tc)))
    r["vga16_kib"] = coma(640 * 480 * 2 // 1024) + " KiB"
    r["ecp5_bram_kib"] = coma(56 * 18 // 8) + " KiB"          # 56 bloques EBR de 18 kbit (capítulo 53)
    r["red_kib"] = coma(1_000_000 / 2 ** 20, 2) + " MiB"
    r["sd_senales"] = str(32 + 11 + 2 + 4 + 6)                 # DQ, A, BA, DQM, CS#, RAS#, CAS#, WE#, CKE y CLK
    r["h_senales"] = "12"
    r["d3_tm_ns"] = coma(DDR3["tRP"] + DDR3["tRCD"], 1) + " ns"
    r["d3_tck"] = coma(DDR3["tCK"], 2) + " ns"
    r["L_90_ddr3"] = str(math.ceil(9 * round((DDR3["tRP"] + DDR3["tRCD"]) / DDR3["tCK"])))
    # aplicación: vídeo y pesos
    v1 = video(640, 480, 60, 2)
    v2 = video(1280, 720, 60, 4)
    r["vid_vga16"] = mbs(v1, 1)
    r["vid_720p32"] = mbs(v2, 0)
    r["vid_720p32_rw"] = mbs(2 * v2, 0)
    pesos = 1_000_000
    r["red_pesos"] = "1 000 000"
    r["red_inf"] = "100"
    r["red_bw"] = mbs(pesos * 100, 0)
    r["red_bw_al"] = mbs(pesos * 100 * M.ciclos_aleatorio(P, True), 0)
    ef_seq = b100 * prediccion_secuencial()
    ef_al = b100 * prediccion_aleatoria()
    r["ef_seq"] = mbs(ef_seq)
    r["ef_al"] = mbs(ef_al)
    r["vid_720p_frac"] = pct(2 * v2 / ef_seq, 0)
    r["vga_frac"] = pct(v1 / ef_seq, 0)
    r["red_inf_max"] = coma(int(ef_seq / pesos))
    # HyperRAM
    r["h_lat"] = str(HYPER["lat"])
    r["h_tcsm"] = coma(HYPER["tcsm_us"], 0) + " µs"
    for n in (16, 128, 1024):
        r[f"h_eta{n}_k2"] = pct(eta_hyper(n, 2), 0)
        r[f"h_eta{n}_k1"] = pct(eta_hyper(n, 1), 0)
    r["h_nmax"] = coma(hyper_n_max())
    r["h_ef128"] = mbs(pico(HYPER["f"] * 1e6, 8, 2) * eta_hyper(128, 2))
    r["h_tacc_ck"] = str(math.ceil(HYPER["tacc"] * HYPER["f"] / 1e3))
    # medidas del banco
    med = medidas()
    if "seq" in med:
        s = med["seq"]
        r["m_seq_n"] = coma(s["palabras"])
        r["m_seq_ciclos"] = coma(s["ciclos"])
        r["m_seq_ref"] = str(s["refrescos"])
        r["m_seq_eta"] = pct(s["palabras"] / s["ciclos"])
        r["m_seq_t"] = coma(s["ciclos"] / s["palabras"], 2)
        r["p_seq_eta"] = pct(prediccion_secuencial(s["palabras"]))
        r["m_seq_mbs"] = mbs(b100 * s["palabras"] / s["ciclos"])
        r["m_seq_err"] = pct(abs(s["palabras"] / s["ciclos"] / prediccion_secuencial(s["palabras"]) - 1), 2)
    if "al" in med:
        a = med["al"]
        r["m_al_n"] = coma(a["palabras"])
        r["m_al_ciclos"] = coma(a["ciclos"])
        r["m_al_t"] = coma(a["ciclos"] / a["palabras"], 2)
        r["m_al_eta"] = pct(a["palabras"] / a["ciclos"])
        r["p_al_eta"] = pct(prediccion_aleatoria())
        r["m_al_mbs"] = mbs(b100 * a["palabras"] / a["ciclos"])
        r["m_al_err"] = pct(abs(a["palabras"] / a["ciclos"] / prediccion_aleatoria() - 1), 1)
        o = a["ordenes"]
        r["m_act"], r["m_pre"], r["m_rd"], r["m_wr"], r["m_ref"] = (coma(o[k]) for k in
                                                                     ("ACT", "PRE", "READ", "WRITE", "REF"))
    if "seq_ap" in med:
        s = med["seq_ap"]
        r["m_seq_ap_eta"] = pct(s["palabras"] / s["ciclos"])
        r["m_seq_ap_t"] = coma(s["ciclos"] / s["palabras"], 2)
        r["p_seq_ap_eta"] = pct(prediccion_secuencial(s["palabras"], abierta=False))
    if "al_ap" in med:
        a = med["al_ap"]
        r["m_al_ap_t"] = coma(a["ciclos"] / a["palabras"], 2)
        r["m_al_ap_eta"] = pct(a["palabras"] / a["ciclos"])
        r["m_ap_pre"] = coma(a["ordenes"]["PRE"])
    if "seq" in med and "seq_ap" in med:
        r["seq_ap_veces"] = coma((med["seq_ap"]["ciclos"] / med["seq_ap"]["palabras"])
                                 / (med["seq"]["ciclos"] / med["seq"]["palabras"]), 1)
    mut = evidencia("24-mutantes")
    for k, v in mut.items():
        r[f"mut_{k}_valor"] = str(v["valor"])
        r[f"mut_{k}_dir"] = "falla" if v["dirigida"]["falla"] else "pasa"
        r[f"mut_{k}_al"] = "falla" if v["aleatoria"]["falla"] else "pasa"
        if v["aleatoria"]["mensaje"]:
            r[f"mut_{k}_msg"] = "«" + v["aleatoria"]["mensaje"] + "»"
    if mut:
        r["mut_n"] = str(len(mut))
        r["mut_dir_pasan"] = " y ".join(k for k, v in mut.items() if not v["dirigida"]["falla"]) or "ninguno"
    r.update(ejercicios())
    # síntesis (la lanza el Orquestador; hasta entonces «a sintetizar»)
    es = evidencia("24a-sdram").get("sintesis", {})
    for fam in ("ice40", "ecp5", "gowin", "xilinx", "intel", "efinix", "gatemate", "nexus"):
        s = es.get(fam, {})
        rec = s.get("recursos", {})
        for k in ("lut", "ff", "bram", "dsp"):
            r[f"{k}_{fam}"] = coma(rec[k]) if k in rec else PENDIENTE
        r[f"fmax_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz" if s.get("fmax_mhz") else PENDIENTE
    f_ecp5 = es.get("ecp5", {}).get("fmax_mhz")
    r["cumple_166_ecp5"] = PENDIENTE if not f_ecp5 else ("sí" if f_ecp5 >= 166 else "no")
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
