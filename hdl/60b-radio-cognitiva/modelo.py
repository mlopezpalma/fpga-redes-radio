"""Modelo de referencia de 60b-radio-cognitiva (bit a bit igual que rtl/radio_cognitiva.v y rtl/rasgos.v).

La cadena reutiliza, por su ruta, los modelos de los diseños que instancia el HDL:
  soluciones/28-e10  espectrómetro: FFT de 28a (N = 128) de x·2^4, |X|² y suma de 2^3 tramas
                     (su modelo es el de 28a: fft(), el cuadrado y la suma, que se hacen aquí);
  hdl/60a-cfar       CA-CFAR por bin y máscara de los 15 canales;
  hdl/44a-ddc        DDC: NCO, mezclador, CIC ↓16 y compensador ↓2 (D = 32), sintonizado al canal j;
  rasgos (aquí)      ocho rasgos de 8 bits de un bloque de LB salidas del DDC;
  hdl/53a-mlp-mnist  la red densa 8-16-5 con los pesos de rtl/*.hex (los escribe entrena.py).
Barrido: tras «barre», el primer espectro (tramas 0…7 si barre llega con el reset) pasa por el CFAR; después,
por cada canal ocupado, de menor a mayor, el DDC arranca del reset con FCW = j·2^27 en la muestra n0
(la marca de tiempo que da el diseño), descarta DESC salidas y mide LB.

Rasgos. De cada salida del DDC, a = y_i >> SHX y b = y_q >> SHX (16 bits con signo):
  p = a² + b²,  c2 = (a² − b², 2ab),  p' = min(p >> SP, 2^17 − 1),  c2' = sat18(c2 >> SP)
  c4 = (c2'_r² − c2'_i², 2·c2'_r·c2'_i),  r_m = (a·a_m + b·b_m, b·a_m − a·b_m), m = 1, 2, 4, 8
y en LB salidas se suman Sp = Σp, Sq = Σp', S2 = Σc2, S4p = Σp'², S4 = Σc4, Rm = Σr_m (48 bits con signo).
Módulo aproximado |(u, v)| ≈ máx + (mín >> 2) + (mín >> 3), y log₂ de Mitchell con 5 bits de fracción:
lg(v) = 32·e + (los 5 bits que siguen al uno de mayor peso), e = ⌊log₂ v⌋; lg(0) = 0. Rasgos (sat a 0…255):
  f0 = 255 + lg|S2| − lg Sp          f1 = 255 + lg|S4| − lg S4p          f2 = 2·(lg S4p + 32·log₂LB − 2·lg Sq)
  f3…f6 = 255 + lg|Rm| − lg Sp,  m = 1, 2, 4, 8                      f7 = 255 + lg|S2(1)| − lg Sp
con S2(1) = Σ (a·a₁ − b·b₁, a·b₁ + b·a₁), la versión sin conjugar de r₁.
"""
import importlib.util
import json
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
AQUI = Path(__file__).resolve().parent
REPO = AQUI.parents[1]
RTL = AQUI / "rtl"


def _carga(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


FFT = _carga("hdl/28a-fft", "modelo_28a")
CFAR = _carga("hdl/60a-cfar", "modelo_60a")
DDC = _carga("hdl/44a-ddc", "modelo_44a")
MLP = _carga("hdl/53a-mlp-mnist", "modelo_53a")
CLASES = ["AM", "FM", "QPSK", "OFDM", "LoRa"]

N, LT = 128, 3          # FFT y tramas del espectrómetro (2^LT)
SHX, SP = 2, 6          # desplazamientos de los rasgos
LAGS = (1, 2, 4, 8)
DESC, LB = 16, 256      # salidas del DDC descartadas y medidas
F = 5                   # bits de fracción del log₂
N0, N1, N2, P = 8, 16, 5, 8
WACC = 48


# ---------------------------------------------------------------- detección
def espectro(x, grupo=0):
    """Espectro acumulado del grupo de 2^LT tramas (muestras 1024·grupo …) que ve el CFAR."""
    m = 1 << LT
    x = np.asarray(x, np.int64)
    s = np.zeros(N, np.int64)
    for t in range(m):
        xr = x[(grupo * m + t) * N:(grupo * m + t + 1) * N] << 4
        Xr, Xi = FFT.fft(xr, np.zeros(N, np.int64), N=N)
        s += Xr.astype(np.int64) ** 2 + Xi.astype(np.int64) ** 2
    return s


def ocupacion(x, grupo=0):
    """(det, máscara) del CFAR de 60a sobre ese espectro."""
    det, _ = CFAR.cfar(espectro(x, grupo))
    return det, CFAR.mascara(det)


def canales(mascara):
    return [c for c in range(1, CFAR.C + 1) if (mascara >> (c - 1)) & 1]


# ---------------------------------------------------------------- rasgos
def _sat(v, w):
    lo, hi = -(1 << (w - 1)), (1 << (w - 1)) - 1
    return min(max(v, lo), hi)


def _acc(v):
    """Suma de 48 bits con signo (vuelta como en el hardware)."""
    v &= (1 << WACC) - 1
    return v - (1 << WACC) if v >> (WACC - 1) else v


def modulo(u, v):
    a, b = abs(u), abs(v)
    mx, mn = max(a, b), min(a, b)
    return mx + (mn >> 2) + (mn >> 3)


def lg(v):
    """log₂ de Mitchell con F bits de fracción."""
    if v <= 0:
        return 0
    e = v.bit_length() - 1
    return (e << F) + (((v << F) >> e) & ((1 << F) - 1))


def sat8(v):
    return min(max(v, 0), 255)


def sumas(yi, yq, desc=DESC, lb=LB):
    """Las sumas del bloque, de las salidas del DDC desde su reset (las de antes dan los retardos)."""
    a = [v >> SHX for v in yi]
    b = [v >> SHX for v in yq]
    s = dict(sp=0, sq=0, s2r=0, s2i=0, s4p=0, s4r=0, s4i=0, n1r=0, n1i=0)
    for m in LAGS:
        s[f"r{m}r"] = s[f"r{m}i"] = 0
    for n in range(desc, desc + lb):
        aa, bb, ab = a[n] * a[n], b[n] * b[n], a[n] * b[n]
        p = aa + bb
        pq = min(p >> SP, (1 << 17) - 1)
        c2r, c2i = _sat((aa - bb) >> SP, 18), _sat((2 * ab) >> SP, 18)
        s["sp"] += p
        s["sq"] += pq
        s["s2r"] += aa - bb
        s["s2i"] += 2 * ab
        s["s4p"] += pq * pq
        s["s4r"] += c2r * c2r - c2i * c2i
        s["s4i"] += 2 * c2r * c2i
        for m in LAGS:
            s[f"r{m}r"] += a[n] * a[n - m] + b[n] * b[n - m]
            s[f"r{m}i"] += b[n] * a[n - m] - a[n] * b[n - m]
        s["n1r"] += a[n] * a[n - 1] - b[n] * b[n - 1]
        s["n1i"] += a[n] * b[n - 1] + b[n] * a[n - 1]
    return {k: _acc(v) for k, v in s.items()}


def rasgos(yi, yq, desc=DESC, lb=LB):
    s = sumas(yi, yq, desc, lb)
    lp = lg(s["sp"])
    f = [255 + lg(modulo(s["s2r"], s["s2i"])) - lp,
         255 + lg(modulo(s["s4r"], s["s4i"])) - lg(s["s4p"]),
         2 * (lg(s["s4p"]) + (lb.bit_length() - 1) * (1 << F) - 2 * lg(s["sq"]))]
    f += [255 + lg(modulo(s[f"r{m}r"], s[f"r{m}i"])) - lp for m in LAGS]
    f += [255 + lg(modulo(s["n1r"], s["n1i"])) - lp]
    return [sat8(v) for v in f]


def palabra(f):
    """Los ocho rasgos en una palabra de 64 bits: el rasgo k en el byte k (la entrada de 53a)."""
    return sum(int(v) << (8 * k) for k, v in enumerate(f))


# ---------------------------------------------------------------- red (53a con otros tamaños)
def pesos(rtl=RTL):
    lee = MLP._lee
    S1 = int((rtl / "red.vh").read_text().split("=")[1].split(";")[0])
    sb = lambda v: v - (1 << MLP.BACC) if v >> (MLP.BACC - 1) else v
    b1 = np.array([sb(v) for v in lee(rtl / "b1.hex")][:N1], np.int64)
    b2 = np.array([sb(v) for v in lee(rtl / "b2.hex")][:N2], np.int64)
    W1 = MLP._desempaqueta(lee(rtl / "w1.hex"), N1, N0, P)
    W2 = MLP._desempaqueta(lee(rtl / "w2.hex"), N2, N1, P)
    return W1, b1, S1, W2, b2


def clasifica(f, red=None):
    """(clase, logit) de la red para los rasgos f."""
    red = red or pesos()
    c, punt, _, _ = MLP.red(np.array([f]), *red)
    return int(c[0]), int(punt[0])


# ---------------------------------------------------------------- un canal y la cadena
def fcw(canal):
    return (canal << 27) & 0xFFFFFFFF


def muestras_slot(desc=DESC, lb=LB):
    """Muestras del ADC que necesita un canal: las de las salidas pedidas, más la latencia del DDC."""
    return (desc + lb + 2) * DDC.D + 64


def canal(x, j, n0, red=None):
    """Rasgos, clase y logit del canal j con el DDC arrancado en la muestra n0."""
    seg = [int(v) for v in x[n0:n0 + muestras_slot()]]
    yi, yq = DDC.ddc(seg, fcw(j))
    f = rasgos(yi, yq)
    c, punt = clasifica(f, red)
    return f, c, punt


if __name__ == "__main__":
    import banda
    rng = np.random.default_rng(54)
    sen = banda.reparto(rng, 4, [0, 10, 20])
    x = banda.banda(sen, 40000, rng)
    det, m = ocupacion(x)
    print(sen, "máscara", canales(m))
    for j in canales(m):
        print(j, canal(x, j, 2000)[0])
    print(json.dumps({"slot": muestras_slot()}))
