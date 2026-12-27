"""Cifras del capítulo 33 (Cámaras y procesado de imagen): {=cap33.clave}.

Salen de los modelos de hdl/33a-sobel … 33g-ecualizacion, de la evidencia del banco (evidencia/33*.json), de las
imágenes que deja el banco con la salida del RTL (evidencia/imagenes/33e-*, 33f-*, 33g-*.pgm) y de las hojas de datos
citadas en el capítulo (OV7670 v1.01 de 2005, OV5640 v2.03 de 2011).
Las funciones las usan también figuras/33_graficas.py y figuras/33_figuras.py.

Uso: python calculos/cap33.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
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


SOBEL = _modelo("33a-sobel")
MEDIANA = _modelo("33b-mediana")
CAPTURA = _modelo("33c-captura-dvp")
CENTRO = _modelo("33d-centroide")
CONV = _modelo("33e-convolucion")
MORF = _modelo("33f-morfologia")
ECU = _modelo("33g-ecualizacion")
IMAGENES = REPO / "evidencia" / "imagenes"

# OV7670 (hoja de datos v1.01, figura 6): línea de 784 tP, imagen de 510 líneas, tP = 2 tPCLK en YUV
OV7670 = {"linea": 784, "lineas": 510, "ancho": 640, "alto": 480, "bytes": 2, "fps": 30}
BRAM_BITS = 18 * 1024   # bloque de 18 kbit (ECP5 DP16KD, Gowin BSRAM, AMD RAMB18)
FORMATOS = [("QQVGA", 160, 120), ("VGA", 640, 480), ("720p", 1280, 720), ("1080p", 1920, 1080),
            ("4K", 3840, 2160)]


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


# ---------------------------------------------------------------- teoría
def respuesta_sobel(u, v):
    """|H_x(u, v)| del núcleo de Sobel: derivada central en x por suavizado [1 2 1] en y."""
    return np.abs(2 * np.sin(u)) * (2 + 2 * np.cos(v))


def p_mediana(p, k=9):
    """Probabilidad de que la mediana de k píxeles con sal y pimienta de densidad p sea un impulso: hacen
    falta (k + 1)/2 impulsos del mismo signo, cada signo con probabilidad p/2."""
    m, q = k // 2 + 1, p / 2
    return 2 * sum(math.comb(k, j) * q ** j * (1 - q) ** (k - j) for j in range(m, k + 1))


def p_mediana_mal(p, k=9):
    """La cuenta ingenua: basta con (k + 1)/2 impulsos, sean del signo que sean."""
    m = k // 2 + 1
    return sum(math.comb(k, j) * p ** j * (1 - p) ** (k - j) for j in range(m, k + 1))


def bits_suma(ancho, alto):
    """Bits de N, Sx y Sy para una imagen de ancho × alto."""
    return ((ancho * alto).bit_length(), (ancho * alto * (ancho - 1)).bit_length(),
            (ancho * alto * (alto - 1)).bit_length())


def error_mediana_medido(p, img=None, semilla=28):
    """Fracción de píxeles de salida de la mediana que son un impulso (0 o 255) sin serlo la mediana limpia."""
    img = img or SOBEL.lee_pgm()
    sucia = MEDIANA.sal_y_pimienta(img, p, semilla)
    limpia = MEDIANA.mediana(img)
    out = MEDIANA.mediana(sucia)
    d = [w for w, _ in SOBEL.ventanas(img)]
    malos = sum(1 for o, c, v in zip(out, limpia, d) if v and o in (0, 255) and o != c)
    return malos / sum(d)


def seguimiento():
    """Por imagen: centro verdadero del disco y el centroide de los momentos del modelo de 33d."""
    out = []
    for k in range(8):
        cx, cy = CENTRO.trayectoria(k)
        n, sx, sy, *caja = CENTRO.momentos(CENTRO.escena(cx, cy, semilla=k), 128)
        out.append(((cx, cy), (sx / n, sy / n), caja, n))
    return out


def respuesta(nombre, u, v):
    """|H(u, v)| de un núcleo de 33e (con su escala 2^-desp): H = Σ h[r, c] e^{-j(u(c-1) + v(r-1))}."""
    k, d, _ = CONV.NUCLEOS[nombre]
    h = 0
    for r in range(3):
        for c in range(3):
            h = h + k[3 * r + c] / 2 ** d * np.exp(-1j * (u * (c - 1) + v * (r - 1)))
    return np.abs(h)


def ruido_nucleo(nombre):
    k, d, _ = CONV.NUCLEOS[nombre]
    return sum(x * x for x in k) / 4 ** d


def error_redondeo(d, redondea=True):
    """Error medio (en unidades del bit menos significativo de la salida) de desplazar d bits una suma entera
    uniforme: con el medio bit de 33e, +2^-(d+1); truncando, −(1 − 2^-d)/2."""
    q = 2 ** d
    return sum(((r + (q // 2 if redondea else 0)) // q) - r / q for r in range(q)) / q


def lee_pgm(nombre):
    return SOBEL.lee_pgm(IMAGENES / f"{nombre}.pgm")


def a_filas(v, ancho=160):
    return [v[k:k + ancho] for k in range(0, len(v), ancho)]


def p_erosion(q):
    return q ** 9


def p_dilatacion(q):
    return 1 - (1 - q) ** 9


def morf_medida(q, semilla=33, ancho=320, alto=240):
    """Fracción de unos tras la erosión, la dilatación y la apertura de 33f en una imagen binaria al azar de densidad
    q (modelo de 33f, que el banco compara bit a bit con el RTL), solo donde la ventana cae entera."""
    import random
    rng = random.Random(semilla)
    img = [[255 if rng.random() < q else 0 for _ in range(ancho)] for _ in range(alto)]
    dentro = [d for d, _ in SOBEL.ventanas(img)]
    n = sum(dentro)
    ero = MORF.morfologia(img, 127, MORF.EROSION)
    dil = MORF.morfologia(img, 127, MORF.DILATACION)
    ab = MORF.apertura(img, 127)
    # la apertura solo vale donde caben las dos ventanas (fila y columna ≥ 4)
    d2 = [int(y >= 4 and x >= 4) for y in range(alto) for x in range(ancho)]
    return (sum(1 for v, d in zip(ero, dentro) if d and v) / n, sum(1 for v, d in zip(dil, dentro) if d and v) / n,
            sum(1 for v, d in zip(ab, d2) if d and v) / sum(d2))


def morf_foto():
    """Falsos blancos y falsos negros de las salidas del RTL de 33f (foto con motas) frente a las mismas operaciones
    sobre la foto limpia (modelo): lo que deja el ruido en cada una."""
    limpia = SOBEL.lee_pgm()
    ancho = len(limpia[0])
    ref = {"umbral": MORF.morfologia(limpia, 100, MORF.UMBRAL), "apertura": MORF.apertura(limpia, 100),
           "cierre": MORF.cierre(limpia, 100)}
    out = {}
    for nom, r in ref.items():
        v = [p for f in lee_pgm(f"33f-{nom}") for p in f]
        k0 = 1 if nom == "umbral" else 2   # solo donde caben las ventanas
        sel = [i for i in range(len(v)) if i // ancho >= 2 * k0 and i % ancho >= 2 * k0]
        out[nom] = (sum(1 for i in sel if v[i] and not r[i]) / len(sel), sum(1 for i in sel if r[i] and not v[i]) / len(sel))
    return out


def cdf_desviacion(pix):
    """Máxima distancia entre la CDF de unos píxeles y la recta de la distribución uniforme en 0 … 255."""
    n, h = len(pix), [0] * 256
    for v in pix:
        h[v] += 1
    c, m = 0, 0.0
    for k in range(256):
        c += h[k]
        m = max(m, abs(c / n - (k + 1) / 256))
    return m


def ecu_foto():
    """Las salidas del RTL de 33g: la foto con poco contraste (la primera imagen sale por la identidad), ecualizada y
    con gamma 0,5."""
    return {n: [p for f in lee_pgm(f"33g-{n}") for p in f] for n in ("entrada", "ecualizada", "gamma")}


# ---------------------------------------------------------------- evidencia
def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def cifras():
    r = {}
    o = OV7670
    f_pclk = o["bytes"] * o["linea"] * o["lineas"] * o["fps"]
    r["pclk_vga"] = coma(f_pclk / 1e6) + " MHz"
    r["fpix_vga"] = coma(f_pclk / 2 / 1e6) + " MHz"
    r["fpix_vga_activo"] = coma(o["ancho"] * o["alto"] * o["fps"] / 1e6) + " MHz"
    r["util_vga"] = pct(o["ancho"] * o["alto"] / (o["linea"] * o["lineas"]), 0)
    r["ov5640_vga90"] = coma(640 * 480 * 90 / 1e6, 1) + " MHz"
    r["ov5640_1080"] = coma(1920 * 1080 * 30 / 1e6, 1) + " MHz"
    r["ov5640_full"] = coma(2592 * 1944 * 15 / 1e6, 1) + " MHz"
    r["mac_vga"] = coma(9 * f_pclk / 2 / 1e6, 0) + " millones"
    # line buffers
    for w in (160, 640, 1920):
        m = 2 * w * 8
        r[f"mem_{w}"] = coma(m) + " bits"
        r[f"bram_{w}"] = coma(math.ceil(m / BRAM_BITS))
        r[f"lat_{w}"] = coma(w + 1)
    r["lat_640_us"] = coma((640 + 1) / (f_pclk / 2) * 1e6, 1) + " µs"
    r["lat_640_ms_frac"] = pct((640 + 1) / (o["linea"] * o["lineas"]), 2)
    r["imagen_vga"] = coma(640 * 480 * 8 / 1e6, 1) + " Mbit"
    r["ahorro_vga"] = coma(640 * 480 * 8 // (2 * 640 * 8))
    r["t_imagen"] = coma(1000 / 30, 1) + " ms"
    r["casos_9"] = coma(256 ** 9 / 10 ** 21, 1) + " · 10²¹"
    r["mem_5x5_1920"] = coma(4 * 1920 * 8) + " bits"
    r["ice40_bloques_640"] = coma(math.ceil(640 / 256))
    # Sobel
    r["sobel_ganancia"] = "8"
    r["sobel_ruido"] = coma(math.sqrt(12), 2)
    r["sobel_mejora"] = coma((4 / math.sqrt(12)) / (1 / math.sqrt(2)), 2)
    r["modulo_max"] = pct(math.sqrt(2) - 1, 0)
    r["modulo_medio"] = coma(4 / math.pi, 2)
    r["modulo_alfa"] = pct(max(abs(max(abs(math.cos(t)), abs(math.sin(t)))
                                   + min(abs(math.cos(t)), abs(math.sin(t))) / 2 - 1)
                               for t in np.linspace(0, math.pi / 2, 2001)), 1)
    img = SOBEL.lee_pgm()
    s = SOBEL.sobel(img)
    dentro = sum(1 for d, _ in SOBEL.ventanas(img) if d)
    r["pix_foto"] = coma(len(s))
    r["pix_dentro"] = coma(dentro)
    r["sobel_sat"] = pct(sum(1 for v in s if v == 255) / dentro, 1)
    g = SOBEL.gradientes(img)
    r["sobel_max"] = coma(max(abs(a) + abs(b) for a, b in g))
    # ruido medido en el modelo: Gx sobre ruido uniforme
    rng = np.random.default_rng(28)
    ruido = rng.integers(0, 256, (120, 160)).tolist()
    gx = np.array([a for a, _ in SOBEL.gradientes(ruido)], float)
    sig = np.std(np.array(ruido, float))
    r["ruido_medido"] = coma(np.std(gx) / sig, 2)
    # mediana
    for p in (0.05, 0.1, 0.2, 0.3, 0.4):
        k = f"{round(100 * p)}"
        r[f"pmed_teo_{k}"] = pct(p_mediana(p), 2)
        r[f"pmed_med_{k}"] = pct(error_mediana_medido(p), 2)
        r[f"pmed_mal_{k}"] = pct(p_mediana_mal(p), 2)
    r["red_comparadores"] = str(sum(len(c) for c in MEDIANA.CAPAS))
    r["red_capas"] = str(len(MEDIANA.CAPAS))
    ok = all(MEDIANA.red([(k >> b) & 1 for b in range(9)]) == sorted((k >> b) & 1 for b in range(9))[4]
             for k in range(512))
    r["cero_uno"] = "las 512" if ok else "NO"
    # centroide
    for w, h, nom in ((160, 120, "qqvga"), (640, 480, "vga"), (1920, 1080, "1080")):
        bn, bx, by = bits_suma(w, h)
        r[f"bits_n_{nom}"], r[f"bits_sx_{nom}"], r[f"bits_sy_{nom}"] = str(bn), str(bx), str(by)
    seg = seguimiento()
    err = max(math.hypot(c[0] - v[0], c[1] - v[1]) for v, c, _, _ in seg)
    r["seg_err"] = coma(err, 2) + " píxeles"
    r["seg_n"] = coma(seg[0][3])
    # MIPI CSI-2: carga por carril de la parte activa (RAW10)
    r["mipi_1080"] = coma(1920 * 1080 * 30 * 10 / 4 / 1e6, 0) + " Mb/s"
    r["mipi_4k"] = coma(3840 * 2160 * 30 * 10 / 4 / 1e6, 0) + " Mb/s"
    # ejercicios
    for k in (3, 7):
        r[f"ej1_sumas_{k}"] = str(k * k - 1)
        r[f"ej1_sumas_sep_{k}"] = str(2 * (k - 1))
        r[f"ej1_ahorro_{k}"] = str(k * k - 1 - 2 * (k - 1))
    r["ej2_var"] = "24"
    r["ej3_k5"] = str(2 * math.comb(9, 5))
    r["ej4_casos"] = coma(2 ** 25)
    r["ej5_fps"] = coma(12e6 / (2 * 784 * 510), 1)
    r["ej6_bloques_3"] = str(math.ceil(1920 / 1024) * math.ceil(16 / 18))
    r["ej6_bloques_5"] = str(math.ceil(1920 / 1024) * math.ceil(32 / 18))
    r["ej6_d3"] = coma(1920 + 1)
    r["ej6_d5"] = coma(2 * 1920 + 2)
    r["ej6_d3_us"] = coma((1920 + 1) / 148.5, 2) + " µs"
    r["ej6_d5_us"] = coma((2 * 1920 + 2) / 148.5, 2) + " µs"
    bn, bx, by = bits_suma(1280, 720)
    r["ej7_n"], r["ej7_sx"], r["ej7_sy"] = str(bn), str(bx), str(by)
    r["ej7_wmax"] = coma(max(w for w in range(1, 4000) if w * w * (w - 1) + 1 <= 2 ** 32))
    err = max(math.hypot(c[0] - v[0], c[1] - v[1]) for v, c, _, _ in seguimiento())
    r["ej7_frac"] = str(next(b for b in range(1, 16) if 2.0 ** -b <= err))
    r["ej8_ang"] = coma(math.degrees(math.atan(0.5)), 1) + "°"
    g5 = (1, 4, 6, 4, 1)
    r["ej9_var"] = coma(sum(w * w for w in g5) ** 2 / 256 ** 2, 4)
    r["ej9_var_frac"] = f"{sum(w * w for w in g5) ** 2}/{256 ** 2}"
    r["ej9_mem"] = coma(4 * 640 * 8) + " bits"
    r["ej9_mult_directo"], r["ej9_mult_sep"] = "25", "10"
    r["ej9_sumas_directo"], r["ej9_sumas_sep"] = "24", "8"
    # ejercicio 14: ecualización de una imagen de 3 bits (L = 8) con 64 píxeles
    h14 = EJ14_H
    c14 = [sum(h14[:k + 1]) for k in range(8)]
    t14 = [round(7 * c / 64) for c in c14]
    r["ej14_c"] = ", ".join(str(c) for c in c14)
    r["ej14_t"] = ", ".join(str(t) for t in t14)
    h_sal = [sum(h for h, t in zip(h14, t14) if t == j) for j in range(8)]
    r["ej14_hsal"] = ", ".join(str(x) for x in h_sal)
    r["ej14_media_e"] = coma(sum(k * h for k, h in enumerate(h14)) / 64, 2)
    r["ej14_media_s"] = coma(sum(t * h for t, h in zip(t14, h14)) / 64, 2)
    r["ej14_vacios"] = str(sum(1 for x in h_sal if x == 0))
    r["ej10_borrado"] = coma(2 * 784 * (510 - 480))
    r["ej11_palabra"] = str(4 * 8)
    r["ej11_regs"] = str(25 * 8)
    r["ej11_mem"] = coma(4 * 640 * 8) + " bits"
    r["ej11_lat"] = coma(2 * 640 + 2)
    r.update(cifras_33efg())
    # síntesis
    for d, nom in (("33a-sobel", "a"), ("33b-mediana", "b"), ("33c-captura-dvp", "c"), ("33d-centroide", "d"),
                   ("33e-convolucion", "e"), ("33f-morfologia", "f"), ("33g-ecualizacion", "g")):
        try:
            ev = evidencia(d).get("sintesis", {})
        except FileNotFoundError:
            continue
        for fam, s_ in ev.items():
            if "recursos" in s_:
                for rec, v in s_["recursos"].items():
                    r[f"{rec}_{nom}_{fam}"] = coma(v) if isinstance(v, int) or float(v).is_integer() \
                        else coma(v, 1)
            if fam in ("ice40", "ecp5") and s_.get("fmax_mhz"):
                r[f"fmax_{nom}_{fam}"] = coma(s_["fmax_mhz"], 0) + " MHz"
            if fam == "kria" and "wns_ns" in s_:
                r[f"wns_{nom}_kria"] = coma(s_["wns_ns"], 2) + " ns"
                r[f"objetivo_{nom}_kria"] = coma(s_["objetivo_mhz"]) + " MHz"
    return r


EJ14_H = (20, 16, 12, 8, 4, 2, 1, 1)   # histograma del ejercicio 14 (8 niveles, 64 píxeles)


def ia_nucleo(id_):
    """«Lo que suele hacer mal» de un prompt de núcleo, del recuento de ia/experimento.py (registro.json de cada
    modelo y semilla en ia/generado/): ejecuciones, cuántas pasaron y los tipos de fallo más frecuentes."""
    import collections
    regs = []
    for f in sorted((REPO / "ia" / "generado").glob(f"*/{id_}/semilla-*/registro.json")):
        r = json.loads(f.read_text(encoding="utf-8"))
        if r.get("fin"):
            regs.append(r)
    if not regs:
        return "(pendiente del experimento con los modelos locales)"
    modelos = sorted({r["modelo"] for r in regs})
    semillas = sorted({r["semilla"] for r in regs})
    n = len(regs)
    pasan = sum(1 for r in regs if any(str(i.get("pasa")) == "True" for i in r["intentos"]))
    cab = (f"En {n} ejecuciones ({len(modelos)} modelos × {len(semillas)} semillas)" if n == len(modelos) * len(semillas)
           else f"En {n} ejecuciones ({len(modelos)} modelos, semillas {', '.join(map(str, semillas))})")
    cab += ", no pasó ninguna." if not pasan else ", pasó 1." if pasan == 1 else f", pasaron {pasan}."
    tipos = collections.Counter(i.get("tipo_fallo") for r in regs for i in r["intentos"] if i.get("tipo_fallo"))
    if not tipos:
        return cab
    return cab + " Fallos más frecuentes: " + ", ".join(f"{t} ({c})" for t, c in tipos.most_common(3)) + "."


def cifras_33efg():
    """Cifras de 33e (convolución), 33f (morfología) y 33g (ecualización)."""
    r = {f"ia_{i.replace('-', '_')}": ia_nucleo(i) for i in ("33e-convolucion", "33f-morfologia", "33g-ecualizacion")}
    # 33e: respuesta en frecuencia, ruido y redondeo de los cuatro núcleos
    for nom in CONV.NUCLEOS:
        k, d, b = CONV.NUCLEOS[nom]
        r[f"conv_dc_{nom}"] = coma(sum(k) / 2 ** d, 3)
        r[f"conv_nyq_{nom}"] = coma(float(respuesta(nom, np.pi, 0)), 2)
        r[f"conv_nyq2_{nom}"] = coma(float(respuesta(nom, np.pi, np.pi)), 2)
        r[f"conv_ruido_{nom}"] = coma(ruido_nucleo(nom), 3)
    r["conv_media_peso"] = "57/512"
    r["conv_bits_suma"] = str(8 + 9 + 4)
    r["conv_suma_max"] = coma(9 * 128 * 255)
    r["red_sesgo_trunc"] = coma(error_redondeo(4, False), 3)
    r["red_sesgo_red"] = coma(error_redondeo(4, True), 3)
    img = SOBEL.lee_pgm()
    w = [x for d_, x in SOBEL.ventanas(img) if d_]
    exacto = [sum(a * b for a, b in zip(CONV.NUCLEOS["gauss"][0], x)) / 16 for x in w]
    hw = [p for f in lee_pgm("33e-gauss") for p in f]
    hw = [v for (d_, _), v in zip(SOBEL.ventanas(img), hw) if d_]
    r["red_medido"] = coma(float(np.mean(np.array(hw) - np.array(exacto))), 3)
    trunc = [int(e * 16) // 16 for e in exacto]
    r["red_medido_trunc"] = coma(float(np.mean(np.array(trunc) - np.array(exacto))), 3)
    re_ = [p for f in lee_pgm("33e-realce") for p in f]
    dentro = [d_ for d_, _ in SOBEL.ventanas(img)]
    nd = sum(dentro)
    r["realce_sat_alto"] = pct(sum(1 for v, d_ in zip(re_, dentro) if d_ and v == 255) / nd, 1)
    r["realce_sat_bajo"] = pct(sum(1 for v, d_ in zip(re_, dentro) if d_ and v == 0) / nd, 1)
    # 33f: probabilidades de la erosión, la dilatación y la apertura
    for q in (0.3, 0.5, 0.7):
        e_, d_, a_ = morf_medida(q)
        t = round(100 * q)
        r[f"morf_ero_teo_{t}"] = pct(p_erosion(q), 2)
        r[f"morf_ero_med_{t}"] = pct(e_, 2)
        r[f"morf_dil_teo_{t}"] = pct(p_dilatacion(q), 2)
        r[f"morf_dil_med_{t}"] = pct(d_, 2)
        r[f"morf_ab_med_{t}"] = pct(a_, 2)
        r[f"morf_ab_cota_{t}"] = pct(min(1, 9 * p_erosion(q)), 2)
    mf = morf_foto()
    for nom, (fb, fn) in mf.items():
        r[f"morf_{nom}_blancos"] = pct(fb, 2)
        r[f"morf_{nom}_negros"] = pct(fn, 2)
    r["morf_motas"] = pct(0.06, 0)
    # 33g: la foto con poco contraste y sus salidas del RTL
    e = ecu_foto()
    for nom, v in e.items():
        r[f"ecu_{nom}_min"], r[f"ecu_{nom}_max"] = str(min(v)), str(max(v))
        r[f"ecu_{nom}_niveles"] = str(len(set(v)))
        r[f"ecu_{nom}_desv"] = coma(float(np.std(v)), 1)
        r[f"ecu_{nom}_cdf"] = pct(cdf_desviacion(v), 1)
    n_vga = 640 * 480
    r["ecu_k_vga"] = coma(ECU.k_escala(n_vga))
    r["ecu_s"] = str(ECU.S)
    r["ecu_cw_vga"] = str((n_vga).bit_length())
    r["ecu_hist_bits"] = coma(256 * n_vga.bit_length()) + " bits"
    r["ecu_tabla_bits"] = coma(2 * 256 * 8) + " bits"
    try:
        r["ecu_parado"] = str(json.loads((IMAGENES / "33g-parado.json").read_text())["parado"])
    except FileNotFoundError:
        r["ecu_parado"] = str(ECU.RECORRIDO)
    r["ecu_recorrido"] = str(ECU.RECORRIDO)
    # gamma: ganancia de contraste en el 10 % del rango
    for g in (0.5, 2.2):
        r[f"gamma_pend_{str(g).replace('.', '')}"] = coma(g * 0.1 ** (g - 1), 2)
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
