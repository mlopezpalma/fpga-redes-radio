"""Cifras del capítulo 35 (Ethernet en la FPGA): {=cap35.clave}.

Todo sale de aquí: del modelo de hdl/35a-udp, de la evidencia del banco (evidencia/35a-udp.json,
evidencia/35b-rgmii-tx.json, evidencia/35b-placa.json y las trazas), de la especificación RGMII 2.0 (tabla 2,
tiempos copiados abajo con su fuente) o de NumPy. Las funciones las usan también figuras/35_graficas.py y
figuras/35_figuras.py.

Uso: python calculos/cap35.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import random
import sys
import zlib
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]
EVID = REPO / "evidencia"


def _modelo(ruta):
    spec = importlib.util.spec_from_file_location("modelo_" + ruta.replace("-", "_").replace("/", "_"),
                                                  REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


U = _modelo("hdl/35a-udp")

# ---------------------------------------------------------------- constantes de las normas
PREAMBULO = 8            # 7 bytes 0x55 y el SFD 0xD5 (IEEE 802.3, cláusula 3)
ETH = 14                 # destino, origen y EtherType
FCS = 4
HUECO = 12               # 96 tiempos de bit
IP, UDP_CAB = 20, 8
SOBRE = PREAMBULO + ETH + IP + UDP_CAB + FCS + HUECO     # 66 bytes por trama
CARGA_MIN = 46 - IP - UDP_CAB                           # 18: por debajo hay relleno
CARGA_MAX = 1500 - IP - UDP_CAB                         # 1472 con MTU de 1500
# RGMII 2.0 (HP, 1 de abril de 2002), tabla 2
T_CICLO = 8.0            # ns a 1 Gb/s
T_SKEW_T = 0.5           # ns, desfase datos-reloj en el emisor (±)
T_SU_R, T_H_R = 1.0, 1.0 # ns, preparación y mantenimiento en el receptor
DELAYG_PS = 25           # ps por paso del DELAYG de ECP5, según el código de LiteEth (rgmii/ecp5.py)


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def h16(v):
    return f"0x{v:04X}"


def h32(v):
    return f"0x{v:08X}"


# ---------------------------------------------------------------- teoría
def eficiencia(L):
    """Fracción de la línea que es carga útil UDP, con relleno por debajo de 18 bytes."""
    L = np.asarray(L, dtype=float)
    return L / (np.maximum(L, CARGA_MIN) + SOBRE)


def muestras_max(L, R, b):
    """Muestras por segundo de b bits que caben en una línea de R bit/s con cargas de L bytes."""
    return eficiencia(L) * R / b


def margenes(tau, T=T_CICLO, sk=T_SKEW_T, su=T_SU_R, h=T_H_R):
    """Margen de preparación y de mantenimiento en el receptor RGMII con el reloj retrasado tau ns."""
    tau = np.asarray(tau, dtype=float)
    return tau - sk - su, T / 2 - tau - sk - h


def suma_corrida(palabras):
    """Suma de las palabras paso a paso: entera y plegada (complemento a uno)."""
    entera, plegada, s, p = [], [], 0, 0
    for w in palabras:
        s += w
        p = U.pliega(p + w)
        entera.append(s)
        plegada.append(p)
    return entera, plegada


def incremental(hc, m, m2):
    """RFC 1624, ecuación 3: HC' = ~(~HC + ~m + m')."""
    return ~U.pliega((~hc & 0xFFFF) + (~m & 0xFFFF) + m2) & 0xFFFF


def crc_corrido(datos, c=0xFFFF_FFFF):
    """Registro del CRC tras cada byte (sin complementar)."""
    r = []
    for b in datos:
        c = U.crc32(bytes([b]), c)
        r.append(c)
    return r


def deteccion(nbits_max=8, n=20000, semilla=30):
    """Fracción de errores de k bits al azar en la cabecera IPv4 que no detectan la suma y el CRC-32."""
    rng = random.Random(semilla)
    cab = U.cabecera(0)[14:34]
    trama = U.cabecera(0) + bytes(range(64))
    fcs = zlib.crc32(trama)
    res = {}
    for k in range(1, nbits_max + 1):
        nd_suma = nd_crc = 0
        for _ in range(n):
            pos = rng.sample(range(160), k)
            c = bytearray(cab)
            for p in pos:
                c[p // 8] ^= 1 << (p % 8)
            # la suma de una cabecera correcta, incluido su campo, da 0xFFFF
            nd_suma += U.pliega(sum((c[i] << 8) | c[i + 1] for i in range(0, 20, 2))) == 0xFFFF
            t = bytearray(trama)
            t[14:34] = c
            nd_crc += zlib.crc32(bytes(t)) == fcs
        res[k] = (nd_suma / n, nd_crc / n)
    return res


def deteccion_par(n=200000, semilla=31):
    """Errores de 2 bits en la misma columna de dos palabras distintas: la suma falla si se compensan."""
    rng = random.Random(semilla)
    cab = U.cabecera(0)[14:34]
    nd = 0
    for _ in range(n):
        c = bytearray(cab)
        w1, w2 = rng.sample(range(10), 2)
        bit = rng.randrange(16)
        for w in (w1, w2):
            c[2 * w + (0 if bit >= 8 else 1)] ^= 1 << (bit % 8)
        nd += U.pliega(sum((c[i] << 8) | c[i + 1] for i in range(0, 20, 2))) == 0xFFFF
    return nd / n


def tasa(n, k, f):
    return n * k * f


# ---------------------------------------------------------------- evidencia
def _ev(nombre):
    p = EVID / f"{nombre}.json"
    return json.loads(p.read_text()) if p.exists() else {}


def _traza(nombre):
    return json.loads((EVID / "trazas" / f"{nombre}.json").read_text())


def latencia_traza():
    d = _traza("35a-udp-trama")["datos"]
    k0 = d["envia"].index(1)
    k1 = d["tx_en"].index(1)
    return k1 - k0


def claves():
    c = {}
    # eficiencia y caudal
    c["sobre"] = coma(SOBRE)
    c["carga_min"] = coma(CARGA_MIN)
    c["carga_max"] = coma(CARGA_MAX)
    for L in (18, 64, 1024, 1472):
        c[f"eta_{L}"] = coma(100 * float(eficiencia(L)), 1) + " %"
    c["eta_8"] = coma(100 * float(eficiencia(8)), 1) + " %"
    for L, R, b, nom in ((1472, 1e9, 16, "g16"), (1472, 1e8, 16, "m16"), (1024, 1e9, 16, "g16_1024"),
                         (64, 1e9, 16, "g16_64"), (1472, 1e9, 12, "g12")):
        c[f"fs_{nom}"] = coma(float(muestras_max(L, R, b)) / 1e6, 1) + " MS/s"
    c["util_g_1472"] = coma(float(eficiencia(1472)) * 1000, 0) + " Mb/s"
    c["util_m_1472"] = coma(float(eficiencia(1472)) * 100, 1) + " Mb/s"
    c["t_trama_1024"] = coma(8 * (1024 + SOBRE) / 1e9 * 1e6, 2) + " µs"
    c["tramas_s_1024"] = coma(int(round(1e9 / (8 * (1024 + SOBRE)))))
    c["placa_tramas"] = coma(1000)
    c["placa_muestras"] = coma(1000 * 512 / 1e3, 0) + " kS/s"
    c["placa_uso"] = coma(100 * 1000 * 8 * (1024 + SOBRE) / 1e9, 1) + " %"
    # interfaces
    c["r_mii"] = coma(tasa(4, 1, 25e6) / 1e6, 0) + " Mb/s"
    c["r_rmii"] = coma(tasa(2, 1, 50e6) / 1e6, 0) + " Mb/s"
    c["r_gmii"] = coma(tasa(8, 1, 125e6) / 1e6, 0) + " Mb/s"
    c["f_byte_100"] = coma(100e6 / 8 / 1e6, 1) + " MHz"
    c["t_byte_100"] = coma(int(8 / 100e6 * 1e9)) + " ns"
    c["r_rgmii"] = coma(tasa(4, 2, 125e6) / 1e6, 0) + " Mb/s"
    # RGMII
    su0, h0 = margenes(0.0)
    su2, h2 = margenes(2.0)
    c["m_su_0"] = coma(float(su0), 1) + " ns"
    c["m_h_0"] = coma(float(h0), 1) + " ns"
    c["m_2"] = coma(float(su2), 1) + " ns"
    c["tau_min"] = coma(T_SKEW_T + T_SU_R, 1) + " ns"
    c["tau_max"] = coma(T_CICLO / 2 - T_SKEW_T - T_H_R, 1) + " ns"
    c["tau_opt"] = coma(T_CICLO / 4, 1) + " ns"
    c["taps_2ns"] = coma(int(2000 / DELAYG_PS))
    # suma de comprobación
    pal = U.palabras_ip(0)
    ent, pleg = suma_corrida(pal)
    c["suma_entera"] = h32(ent[-1])
    c["suma_plegada"] = h16(pleg[-1])
    c["suma_ip_0"] = h16(U.suma_ip(b"".join(w.to_bytes(2, "big") for w in pal)))
    c["c_ip"] = h16(U.constante_ip())
    c["suma_ip_1"] = h16(U.suma_ip(b"".join(w.to_bytes(2, "big") for w in U.palabras_ip(1))))
    c["incr_1"] = h16(incremental(int(c["suma_ip_0"], 16), 0, 1))
    c["mod_ffff"] = h16(ent[-1] % 0xFFFF)
    c["mod_ffff_dec"] = coma(ent[-1] % 0xFFFF)
    c["suma_entera_dec"] = coma(ent[-1])
    # CRC
    t = U.trama(bytes(range(U.LONG)), 0)
    c["fcs_ej"] = " ".join(f"{b:02X}" for b in t[-4:])
    c["crc_ej"] = h32(U.crc32(t[8:-4]))
    c["residuo"] = h32(U.RESIDUO)
    c["residuo_neg"] = h32(U.RESIDUO ^ 0xFFFF_FFFF)
    c["bytes_trama"] = coma(len(t))
    c["bytes_cuerpo"] = coma(len(t) - 8)
    det = deteccion()
    c["nd_suma_2"] = coma(100 * det[2][0], 2) + " %"
    c["nd_suma_4"] = coma(100 * det[4][0], 3) + " %"
    c["nd_crc_max"] = coma(max(v[1] for v in det.values()), 0)
    p_op = deteccion_par()
    c["nd_par"] = coma(100 * p_op, 1) + " %"
    c["p_col"] = coma(100 * 9 / 159, 2) + " %"
    c["p_pred"] = coma(100 * 9 / 159 * p_op, 2) + " %"
    c["n_det"] = coma(20000)
    # trazas
    try:
        d = _traza("35a-udp-trama")["datos"]
        c["latencia"] = coma(latencia_traza())
        c["k_envia"] = coma(d["envia"].index(1))
        c["k_ocupado"] = coma(d["ocupado"].index(1))
        c["k_tx"] = coma(d["tx_en"].index(1))
        kf = len(d["tx_en"]) - d["tx_en"][::-1].index(1)          # primer ciclo con tx_en a 0
        ko = len(d["ocupado"]) - d["ocupado"][::-1].index(1)
        c["ocupado_extra"] = coma(ko - kf)
        c["ocupado_ciclos"] = coma(sum(d["ocupado"]))
        c["tot_64"] = coma(8 + 42 + 64 + 4 + 11)
    except FileNotFoundError:
        pass
    c["hueco"] = coma(U.HUECO)
    # ejercicios
    for tau in (2.25, 2.75):
        su, h = margenes(tau)
        c[f"ej4_su_{int(tau * 100)}"] = coma(float(su), 2) + " ns"
        c[f"ej4_h_{int(tau * 100)}"] = coma(float(h), 2) + " ns"
    c["ej4_tsk"] = coma(min(2.0 - T_SU_R, T_CICLO / 2 - 2.0 - T_H_R), 1) + " ns"
    r5 = 2 * 16 * 1e6
    c["ej5_r"] = coma(r5 / 1e6, 0) + " Mb/s"
    c["ej5_cap"] = coma(float(eficiencia(1024)) * 100, 1) + " Mb/s"
    c["ej5_tramas"] = coma(r5 / (8 * 1024), 1)
    c["ej5_t"] = coma(8 * (1024 + SOBRE) / 1e8 * 1e6, 1) + " µs"
    pal6 = [0x4500, 0x005C, 0x0007, 0x4000, 0x4011, 0x0000, 0xC0A8, 0x0A1E, 0xC0A8, 0x0A01]
    c["ej6_suma"] = h32(sum(pal6))
    c["ej6_pleg"] = h16(U.pliega(sum(pal6)))
    c["ej6_hc"] = h16(~U.pliega(sum(pal6)) & 0xFFFF)
    c["ej7_bytes"] = coma(1472 + SOBRE)
    c["ej7_t"] = coma(8 * (1472 + SOBRE) / 1e9 * 1e6, 2) + " µs"
    tot = 8 + 42 + 1472 + 4 + 11
    c["ej7_ciclos"] = coma(tot)
    c["ej7_bits"] = coma(int(np.ceil(np.log2(tot))))
    c["ej7_ns"] = coma(tot * 8 / 1e3, 2) + " µs"
    t8 = (8 + 42 + 1024 + 4 + 11) * 8e-9
    c["ej8_t"] = coma(t8 * 1e6, 2) + " µs"
    c["ej8_perdidas"] = coma(int(round(10e6 * t8)))
    c["ej8_fsmax"] = coma(float(muestras_max(1024, 1e9, 16)) / 1e6, 1) + " MS/s"
    # recursos (banco)
    for dis, pre in (("35a-udp", "a"), ("35b-rgmii-tx", "b")):
        s = _ev(dis).get("sintesis", {})
        for fam in ("ice40", "ecp5", "gowin", "xilinx", "intel", "kria"):
            r = s.get(fam, {}).get("recursos", {})
            for k in ("lut", "ff", "bram", "acarreo"):
                if k in r:
                    v = r[k]
                    c[f"{k}_{pre}_{fam}"] = coma(v, 1) if isinstance(v, float) and v != int(v) else coma(int(v))
            f = s.get(fam, {}).get("fmax_mhz")
            if f and fam in ("ice40", "ecp5", "kria"):
                c[f"fmax_{pre}_{fam}"] = coma(float(f), 1) + " MHz"
        k = s.get("kria", {})
        if "wns_ns" in k:
            c[f"wns_{pre}_kria"] = coma(float(k["wns_ns"]), 2) + " ns"
            c[f"objetivo_{pre}_kria"] = coma(int(k["objetivo_mhz"])) + " MHz"
    # placa
    p = _ev("35b-placa")
    if p:
        con, sin = p["con_registro"], p["sin_registro"]
        c["placa_fmax"] = coma(con["fmax_mhz"], 1) + " MHz"
        c["placa_fmax_sin"] = coma(sin["fmax_mhz"], 1) + " MHz"
        c["placa_cq_bram"] = coma(con["camino"][0][1], 2) + " ns"
        c["placa_total_sin"] = coma(sum(x for _, x in sin["camino"]), 2) + " ns"
        c["placa_lut"] = coma(con["uso"]["TRELLIS_COMB"]["used"])
        c["placa_ff"] = coma(con["uso"]["TRELLIS_FF"]["used"])
        c["placa_iologic"] = coma(con["uso"]["IOLOGIC"]["used"])
        c["placa_bits"] = coma(con["bitstream_bytes"])
        c["placa_seg"] = coma(sum(con["segundos"].values()), 1) + " s"
        c["placa_holgura"] = coma(1000 / 125 - sum(x for _, x in con["camino"]), 2) + " ns"
    return c


if __name__ == "__main__":
    print(json.dumps(claves(), ensure_ascii=False, indent=0))
