"""Cifras del capítulo 32 (Vídeo: VGA, DVI y HDMI): {=cap32.clave}.

Salen de los modelos de hdl/32a-vga-timing, hdl/32b-tmds y hdl/32c-dvi-patron, de la evidencia del banco
(evidencia/27*.json, con la construcción en placa de hdl/32c-dvi-patron/placas/construir.py) o de NumPy.
Las funciones de este módulo las usan también figuras/32_graficas.py y figuras/32_figuras.py.

Uso: python calculos/cap32.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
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


VGA = _modelo("32a-vga-timing")
TMDS = _modelo("32b-tmds")
DVI = _modelo("32c-dvi-patron")


def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


# ---------------------------------------------------------------- modos de vídeo (VESA DMT, rev. 13)
def modo(nombre):
    m = VGA.MODOS[nombre]
    ht, vt = sum(m["H"]), sum(m["V"])
    return dict(ht=ht, vt=vt, ha=m["H"][0], va=m["V"][0], mhz=m["mhz"],
                fv=m["mhz"] * 1e6 / (ht * vt), fh=m["mhz"] * 1e6 / ht,
                eta=m["H"][0] * m["V"][0] / (ht * vt), hblank=ht - m["H"][0])


# ---------------------------------------------------------------- TMDS
def transiciones(bits_):
    return sum(a != b for a, b in zip(bits_, bits_[1:]))


def estadistica_transiciones():
    crudo = [transiciones(TMDS.bits(d, 8)) for d in range(256)]
    qm = [transiciones(TMDS.etapa1(d)[:8]) for d in range(256)]
    datos = set()
    for cnt in range(-8, 9, 2):
        for d in range(256):
            datos.add(TMDS.codifica(1, 0, d, cnt)[0])
    t10 = [transiciones(TMDS.bits(q, 10)) for q in sorted(datos)]
    tc = [transiciones(TMDS.bits(TMDS.control(c), 10)) for c in range(4)]
    return crudo, qm, t10, tc, len(datos)


def mapa_disparidad():
    """Pares (cnt anterior, cnt nuevo) alcanzables y el conjunto de estados."""
    estados, pend, pares = {0}, [0], set()
    while pend:
        c0 = pend.pop()
        for d in range(256):
            _, c1 = TMDS.codifica(1, 0, d, c0)
            pares.add((c0, c1))
            if c1 not in estados:
                estados.add(c1)
                pend.append(c1)
    return sorted(estados), sorted(pares)


def linea_aleatoria(n=640, semilla=27):
    """Bytes aleatorios: disparidad acumulada sin codificar y con TMDS."""
    rng = np.random.default_rng(semilla)
    d = rng.integers(0, 256, n)
    crudo = np.cumsum([2 * bin(int(x)).count("1") - 8 for x in d])
    _, cnts = TMDS.secuencia([(1, 0, int(x)) for x in d])
    return crudo, np.array(cnts)


def flujo_bits(datos, tmds=True):
    """Bits NRZ (±1) en el orden de la línea: q[0] primero."""
    if tmds:
        qs, _ = TMDS.secuencia([(1, 0, int(x)) for x in datos])
        b = [bit for q in qs for bit in TMDS.bits(q, 10)]
    else:
        b = [bit for x in datos for bit in TMDS.bits(int(x), 8)]
    return 2 * np.array(b, dtype=float) - 1


def psd(x, nseg=256):
    """Espectro de la secuencia de bits S_d(f) por promedio de periodogramas (ventana de Hann), de f = 0 a
    la tasa de bit (f·T_b de 0 a 1). La señal NRZ tiene S(f) = T_b·sinc²(f·T_b)·S_d(f)."""
    n = len(x) // nseg * nseg
    seg = x[:n].reshape(-1, nseg)
    w = np.hanning(nseg)
    p = np.mean(np.abs(np.fft.fft(seg * w, axis=1)) ** 2, axis=0) / np.sum(w ** 2)
    return np.arange(nseg) / nseg, p


def datos_imagen(cual, n=200000, semilla=27):
    rng = np.random.default_rng(semilla)
    if cual == "aleatoria":
        return rng.integers(0, 256, n)
    if cual == "rampa":
        return np.arange(n) % 256
    if cual == "plana":                    # un gris medio constante: el peor caso sin codificar
        return np.full(n, 0x40)
    raise ValueError(cual)


def potencia_baja(cual, tmds, fmax=0.01):
    f, p = psd(flujo_bits(datos_imagen(cual), tmds), nseg=1024)
    p = p * np.sinc(f) ** 2                     # la señal NRZ, no solo la secuencia
    return float(np.sum(p[(f > 0) & (f <= fmax)]) / np.sum(p[(f > 0) & (f < 1)]))


# ---------------------------------------------------------------- PLL de Gowin (rangos de gowin_pll de Apicula)
def mejor_pll(f_obj, f_in=27.0):
    """rPLL: CLKOUT = f_in·(FBDIV+1)/(IDIV+1), VCO = CLKOUT·ODIV, con los rangos que imprime gowin_pll
    para GW2AR-18 C8/I7: PFD 3–500 MHz, VCO 500–1250 MHz, CLKOUT 3,90625–625 MHz."""
    mejor = None
    for idiv in range(1, 65):
        pfd = f_in / idiv
        if not 3 <= pfd <= 500:
            continue
        for fb in range(1, 65):
            f = pfd * fb
            if not 3.90625 <= f <= 625:
                continue
            for od in (2, 4, 8, 16, 32, 48, 64, 80, 96, 112, 128):
                if 500 <= f * od <= 1250:
                    err = f / f_obj - 1
                    if mejor is None or abs(err) < abs(mejor[0]):
                        mejor = (err, idiv, fb, od, f)
                    break
    return mejor


# ---------------------------------------------------------------- DAC de resistencias para VGA
def dac_vga(n=4, vdd=3.3, vfs=0.7, rl=75.0):
    """Resistencias ponderadas en binario que dan vfs a fondo de escala sobre rl."""
    rpar = rl * (vdd - vfs) / vfs
    g0 = 1 / (rpar * (2 ** n - 1))            # conductancia del bit menos significativo
    return rpar, [1 / (g0 * 2 ** i) for i in range(n)]


def v_dac(codigos, resist, vdd=3.3, rl=75.0):
    g = np.array([1 / r for r in resist])
    bits_ = np.array([[(c >> i) & 1 for i in range(len(resist))] for c in codigos])
    return vdd * (bits_ @ g) / (g.sum() + 1 / rl)


# ---------------------------------------------------------------- evidencia
def evidencia(nombre):
    p = REPO / "evidencia" / f"{nombre}.json"
    return json.loads(p.read_text()) if p.exists() else {}


def cifras():
    c = {}
    for nombre, clave in (("640x480@60", "vga"), ("800x600@60", "svga"), ("1280x720@60", "hd"),
                          ("1920x1080@60", "fhd")):
        m = modo(nombre)
        c[f"{clave}_ht"], c[f"{clave}_vt"] = coma(m["ht"]), coma(m["vt"])
        c[f"{clave}_mhz"] = coma(m["mhz"], 3) + " MHz"
        c[f"{clave}_fv"] = coma(m["fv"], 3) + " Hz"
        c[f"{clave}_fh"] = coma(m["fh"] / 1e3, 3) + " kHz"
        c[f"{clave}_eta"] = coma(100 * m["eta"], 1) + " %"
        c[f"{clave}_hblank"] = coma(m["hblank"])
        c[f"{clave}_mbps"] = coma(10 * m["mhz"], 1) + " Mb/s"
        c[f"{clave}_gbps_total"] = coma(30 * m["mhz"] / 1000, 3) + " Gb/s"
        c[f"{clave}_tbit"] = coma(1e3 / (10 * m["mhz"]), 2) + " ns"
        c[f"{clave}_fclk"] = coma(5 * m["mhz"], 2) + " MHz"
        c[f"{clave}_mem24"] = coma(m["ha"] * m["va"] * 24 / 1e6, 2) + " Mbit"
        c[f"{clave}_bw24"] = coma(m["ha"] * m["va"] * 24 * m["fv"] / 1e9, 2) + " Gb/s"
        c[f"{clave}_bwpico24"] = coma(24 * m["mhz"] / 1e3, 2) + " Gb/s"
    vga = modo("640x480@60")
    c["vga_mem8"] = coma(vga["ha"] * vga["va"] * 8 / 1e6, 2) + " Mbit"
    c["vga_mem24_bsram"] = coma(vga["ha"] * vga["va"] * 24 / 828e3, 1)
    c["vga_ciclos_cuadro"] = coma(vga["ht"] * vga["vt"])
    c["vga_ciclos_banco"] = coma(2 * vga["ht"] * vga["vt"])
    c["vga_activos"] = coma(vga["ha"] * vga["va"])
    c["casos_exhaustiva"] = coma(9 * 256)
    # 640 x 480 en la Tang Nano 20K: 27·14/3 = 126 MHz, entre 5
    vga = modo("640x480@60")
    fpix = 27 * 14 / 3 / 5
    c["tn_fpix"] = coma(fpix, 1) + " MHz"
    c["tn_err"] = "+" + coma(100 * (fpix / vga["mhz"] - 1), 3) + " %"
    c["tn_fv"] = coma(fpix * 1e6 / (vga["ht"] * vga["vt"]), 2) + " Hz"
    c["tn_fh"] = coma(fpix * 1e3 / vga["ht"], 2) + " kHz"
    for nombre, clave in (("640x480@60", "vga"), ("1280x720@60", "hd"), ("1920x1080@60", "fhd")):
        m = mejor_pll(5 * modo(nombre)["mhz"])
        c[f"pll_{clave}"] = f"27·{m[2]}/{m[1]} = {coma(m[4], 2)} MHz"
        c[f"pll_{clave}_err"] = coma(100 * m[0], 2) + " %"
    c["clkout_max"] = "625 MHz"
    # TMDS
    crudo, qm, t10, tc, n_datos = estadistica_transiciones()
    c["trans_crudo_max"], c["trans_qm_max"] = coma(max(crudo)), coma(max(qm))
    c["trans_crudo_media"], c["trans_qm_media"] = coma(np.mean(crudo), 2), coma(np.mean(qm), 2)
    c["trans_datos_max"], c["trans_control_min"] = coma(max(t10)), coma(min(tc))
    c["n_caracteres"] = coma(n_datos)
    estados, _ = mapa_disparidad()
    c["cnt_min"], c["cnt_max"] = coma(min(estados)), coma(max(estados))
    c["cnt_estados"] = coma(len(estados))
    cr, tm = linea_aleatoria()
    c["deriva_crudo_max"] = coma(int(np.max(np.abs(cr))))
    c["deriva_crudo_rms_teo"] = coma(math.sqrt(8 * 640), 1)
    c["deriva_tmds_max"] = coma(int(np.max(np.abs(tm))))
    for cual in ("aleatoria", "plana"):
        pc, pt = potencia_baja(cual, False), potencia_baja(cual, True)
        c[f"baja_{cual}_crudo"] = coma(100 * pc, 2) + " %"
        c[f"baja_{cual}_tmds"] = "menos de 0,001 %" if pt < 1e-5 else coma(100 * pt, 2) + " %"
    # DAC de VGA (nivel de 0,7 V a verificar en VESA VSIS)
    rpar, rs = dac_vga(1)
    c["dac1_r"] = coma(rpar, 0) + " Ω"
    _, rs4 = dac_vga(4)
    c["dac4_rs"] = ", ".join(coma(r, 0) for r in reversed(rs4)) + " Ω"
    c["dac4_lsb"] = coma(1000 * 0.7 / 15, 1) + " mV"
    rng = np.random.default_rng(27)
    peor = 0
    for _ in range(1000):
        r = [x * (1 + rng.uniform(-0.05, 0.05)) for x in rs4]
        v = v_dac(range(16), r)
        peor = max(peor, np.max(np.abs(np.diff(v) / (0.7 / 15) - 1)))
    c["dac4_dnl5"] = coma(peor, 2) + " LSB"
    # ejercicios
    v = v_dac([7, 8], [rs4[0], rs4[1], rs4[2], rs4[3] * 1.05])
    c["ej4_escalon_mv"] = coma(1000 * (v[1] - v[0]), 1) + " mV"
    c["ej4_escalon_lsb"] = coma((v[1] - v[0]) / (0.7 / 15), 2) + " LSB"
    c["ej4_dnl"] = coma((v[1] - v[0]) / (0.7 / 15) - 1, 2) + " LSB"
    c["ej6_px"] = coma(int(round((fpix - vga["mhz"]) * 1e6)))
    fhd = modo("1920x1080@60")
    c["ej7_falta"] = coma(5 * fhd["mhz"] - 625, 1) + " MHz"
    c["ej7_fpix_max"] = coma(625 / 5, 0) + " MHz"
    c["ej7_fv"] = coma(625 / 5 * 1e6 / (fhd["ht"] * fhd["vt"]), 1) + " Hz"
    m16 = vga["ha"] * vga["va"] * 16
    c["ej8_mem"] = coma(m16 / 1e6, 2) + " Mbit"
    c["ej8_bmed"] = coma(m16 * vga["fv"] / 1e9, 3) + " Gb/s"
    c["ej8_bpico"] = coma(16 * vga["mhz"] / 1e3, 3) + " Gb/s"
    c["ej8_sdram"] = coma(32 * 100e6 * 0.8 / 1e9, 2) + " Gb/s"
    c["ej8_frac"] = coma(100 * m16 * vga["fv"] / (32 * 100e6 * 0.8), 1) + " %"
    c["ej8_bits"] = coma(16 * vga["mhz"] * 1e6 * 1e-6, 0)
    c["ej8_palabras"] = coma(math.ceil(16 * vga["mhz"] / 32))
    c["ej5_hblank_ok"] = "sí" if modo("800x600@60")["hblank"] >= 128 else "no"
    for dis, cl in (("32-e10-svga", "e10"), ("32-e11-cnt4", "e11")):
        s_ = evidencia(dis).get("sintesis", {})
        if "ecp5" in s_ and "recursos" in s_["ecp5"]:
            c[f"lut_{cl}_ecp5"] = coma(int(s_["ecp5"]["recursos"]["lut"]))
            c[f"ff_{cl}_ecp5"] = coma(int(s_["ecp5"]["recursos"]["ff"]))
            c[f"fmax_{cl}_ecp5"] = coma(s_["ecp5"]["fmax_mhz"], 0) + " MHz"
    # síntesis
    for dis, cl in (("32a-vga-timing", "a"), ("32b-tmds", "b"), ("32c-dvi-patron", "c")):
        s = evidencia(dis).get("sintesis", {})
        for fam in ("ecp5", "ice40", "gowin", "kria", "xilinx"):
            if fam in s and "recursos" in s[fam]:
                r = s[fam]["recursos"]
                c[f"lut_{cl}_{fam}"], c[f"ff_{cl}_{fam}"] = coma(int(r["lut"])), coma(int(r["ff"]))
                if fam in ("ecp5", "ice40") and s[fam].get("fmax_mhz"):
                    c[f"fmax_{cl}_{fam}"] = coma(s[fam]["fmax_mhz"], 0) + " MHz"
                if fam == "kria":
                    c[f"objetivo_{cl}_kria"] = coma(s[fam].get("objetivo_mhz", 0)) + " MHz"
                    c[f"wns_{cl}_kria"] = coma(s[fam].get("wns_ns", 0), 3) + " ns"
                    if s[fam].get("fmax_mhz"):
                        c[f"fmax_{cl}_kria"] = coma(s[fam]["fmax_mhz"], 0) + " MHz"
    pl = evidencia("32c-placas")
    for modo_, cl in (("640x480", "vga"), ("1280x720", "hd")):
        if modo_ in pl:
            u = pl[modo_]["uso"]
            c[f"placa_{cl}_lut"] = coma(u.get("LUT4", 0))
            c[f"placa_{cl}_ff"] = coma(u.get("DFF", 0))
            c[f"placa_{cl}_oser"] = coma(u.get("IOLOGICO", 0))
            c[f"placa_{cl}_alu"] = coma(u.get("ALU", 0))
            c[f"placa_{cl}_iob"] = coma(u.get("IOB", 0))
            c[f"placa_{cl}_seg"] = coma(sum(pl[modo_]["segundos"].values()), 0) + " s"
            c[f"placa_{cl}_bits"] = coma(pl[modo_]["bits_configuracion"])
    return c


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=0))
