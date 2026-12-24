"""Modelo bit a bit de 59d-anomalias: el Kalman de 40b, el residuo r = sat16(z - θ) y el clasificador de
31c con tramas de 64 muestras (LN = 6) y pesos propios. Ninguno de los dos se copia: se importan sus
modelos (y en el HDL, sus módulos) desde sus carpetas.

Clases de cada trama de 64 muestras (0,64 s a 100 muestras/s): 0 normal, 1 golpes (picos en el
acelerómetro), 2 vibración (un seno de 8 a 25 Hz en el acelerómetro) y 3 giróscopo atascado (w
constante toda la trama). El estímulo es el de 40b (balanceo, sesgo y ruido del MPU-6050) con
parámetros al azar por secuencia; semilla fija. El atasco es un fallo permanente: desde la trama en que
empieza, todas las tramas de la secuencia son de la clase 3. El residuo se divide entre 4 (>> 2) para
que ±32 767 cubra ±10°: r = sat16((z - θ) >> 2).
"""
import importlib.util
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
AQUI = Path(__file__).resolve().parent


def _carga(nombre, carpeta):
    spec = importlib.util.spec_from_file_location(nombre, AQUI.parent / carpeta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


KAL = _carga("modelo_40b", "40b-kalman")
CLS = _carga("modelo_31c", "31c-clasificador")
CLS.LN, CLS.N, CLS.RTL = 6, 64, AQUI / "rtl"       # tramas de 64 muestras y los pesos de este diseño
LN, N = CLS.LN, CLS.N
CLASES = ["normal", "golpes", "vibración", "giróscopo atascado"]
PASOS_GRADO = 13100


def sat16(v):
    return max(-32768, min(32767, v))


def secuencia(clases, rng):
    """(w, z) enteros de len(clases)·N muestras; la trama t lleva la anomalía clases[t]."""
    amp, frec = rng.uniform(5, 25), rng.uniform(0.2, 1.0)
    deriva, sesgo = rng.uniform(-5, 5), rng.uniform(200, 400)
    ang, ws, atasco = 0.0, [], None
    for t, c in enumerate(clases):
        golpes = set(rng.choice(N, rng.integers(1, 4), replace=False).tolist()) if c == 1 else set()
        fv, av, fase = rng.uniform(8, 25), rng.uniform(1.5, 4.0), rng.uniform(0, 2 * math.pi)
        for j in range(N):
            k = t * N + j
            vel = amp * 2 * math.pi * frec * math.cos(2 * math.pi * frec * k / 100) + deriva
            ang += vel / 100
            w = sat16(round(vel * 131 + sesgo + rng.normal(0, 6.55)))
            if c == 3:                                # fallo permanente
                atasco = w if atasco is None else atasco
                w = atasco
            z = ang * PASOS_GRADO + rng.normal(0, 3000)
            if j in golpes:
                z += rng.choice([-1, 1]) * rng.uniform(8, 40) * PASOS_GRADO
            if c == 2:
                z += av * PASOS_GRADO * math.sin(2 * math.pi * fv * k / 100 + fase)
            ws.append((w, int(round(z))))
    return ws


def clases_secuencia(n, rng, p_atasco=0.3):
    """Clases de n tramas: normal, golpes o vibración al azar; a veces un atasco permanente al final."""
    c = rng.choice([0, 0, 1, 2], n).tolist()
    if rng.random() < p_atasco:
        k = int(rng.integers(3, n))
        c[k:] = [3] * (n - k)
    return c


def cadena(muestras, P=None):
    """El circuito muestra a muestra: lista de (θ, r) por muestra y de (rasgos, clase, logit) por trama."""
    kal, cls = KAL.Kalman(), CLS.Clasificador(P)
    por_muestra, por_trama = [], []
    for w, z in muestras:
        th = KAL.Kalman.paso(kal, w, z)[0]
        r = sat16((z - th) >> 2)
        por_muestra.append((th, r))
        s = cls.muestra(r)
        if s is not None:
            por_trama.append(s)
    return por_muestra, por_trama


def rasgos_secuencia(muestras):
    """Rasgos de cada trama (sin la red): para entrenar."""
    kal, xs = KAL.Kalman(), []
    for w, z in muestras:
        xs.append(sat16((z - kal.paso(w, z)[0]) >> 2))
    out, xp = [], 0
    for t in range(len(xs) // N):
        tr = xs[t * N:(t + 1) * N]
        out.append(CLS.rasgos_trama(tr, xp))
        xp = tr[-1]
    return np.array(out, np.int64), np.array(xs)


def cargar_pesos():
    return CLS.cargar_pesos()


def red(f, P):
    return CLS.red(f, P)
