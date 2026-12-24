"""Palabras sintéticas para 59b-palabras: un modelo fuente-filtro con semilla fija (no hay voces grabadas).

Cada vocal es un tren de pulsos glotales (F0 de 90 a 240 Hz) por tres resonadores de segundo orden
(formantes F1, F2 y F3); la /n/ es un formante bajo débil; la /s/, ruido por un resonador en 4,5 kHz;
la /d/, un chasquido de ruido de 6 ms. Cada locutor escala los formantes (tracto más corto o más largo)
y cada palabra cambia de ritmo, de tono y de nivel. Los segmentos se encadenan con fundidos de 15 ms.
Los formantes son valores redondeados del orden de los del español, elegidos para el modelo: no son
medidas. La palabra cae en un lugar al azar de un clip de 24 tramas de 256 muestras a 12 kHz (512 ms),
sobre un ruido de fondo que fija la SNR.
"""
import numpy as np
from scipy.signal import lfilter

FS = 12000
NCLIP = 24 * 256
CLASES = ["silencio", "sí", "no", "uno", "dos", "otra"]
VOCALES = {"a": (750, 1300), "e": (500, 1800), "i": (300, 2300), "o": (500, 900), "u": (320, 800)}
# palabra: lista de (segmento, milisegundos)
PALABRAS = {
    "sí": [("s", 120), ("i", 220)],
    "no": [("n", 70), ("o", 250)],
    "uno": [("u", 130), ("n", 60), ("o", 180)],
    "dos": [("d", 30), ("o", 200), ("s", 130)],
}
# «otra»: palabras parecidas que la red debe rechazar
OTRAS = {
    "se": [("s", 120), ("e", 220)], "ni": [("n", 70), ("i", 230)], "una": [("u", 130), ("n", 60), ("a", 180)],
    "eso": [("e", 150), ("s", 110), ("o", 160)], "ma": [("n", 60), ("a", 250)], "a": [("a", 280)],
    "do": [("d", 30), ("o", 230)], "osa": [("o", 150), ("s", 110), ("a", 160)],
}


def resonador(x, f, bw):
    r = np.exp(-np.pi * bw / FS)
    a = [1.0, -2 * r * np.cos(2 * np.pi * f / FS), r * r]
    return lfilter([1 - r], a, x)


def segmento(tipo, n, alfa, f0, rng):
    if tipo == "s":
        return 0.35 * resonador(rng.standard_normal(n), 4500, 1500)
    if tipo == "d":
        x = np.zeros(n)
        k = min(n, int(0.006 * FS))
        x[:k] = rng.standard_normal(k) * np.linspace(1, 0, k)
        return 0.6 * x
    # sonoro: pulsos glotales con un 2 % de jitter, por los formantes
    t, pulsos = 0.0, np.zeros(n)
    while t < n:
        pulsos[int(t)] = 1.0
        t += FS / f0 * (1 + 0.02 * rng.standard_normal())
    g = lfilter([1.0], [1.0, -0.95], pulsos)              # pendiente espectral de la fuente
    if tipo == "n":
        return 0.25 * resonador(g, 250 * alfa, 80)
    f1, f2 = VOCALES[tipo]
    y = resonador(g, f1 * alfa, 80) + 0.6 * resonador(g, f2 * alfa, 100)
    return y + 0.25 * resonador(g, 2600 * alfa, 160)


def palabra(segs, rng):
    alfa = rng.uniform(0.88, 1.15)                       # locutor
    ritmo = rng.uniform(0.8, 1.25)
    f0 = rng.uniform(90, 240)
    m = int(0.015 * FS)
    partes = []
    for tipo, ms in segs:
        n = int(ms * ritmo * FS / 1000)
        s = segmento(tipo, n, alfa, f0 * rng.uniform(0.95, 1.05), rng)
        s = s / (np.sqrt(np.mean(s ** 2)) + 1e-12) * (0.3 if tipo in "nds" else 1.0)
        env = np.ones(n)
        env[:m], env[-m:] = np.linspace(0, 1, m), np.linspace(1, 0, m)
        partes.append(s * env)
    x = partes[0]
    for p in partes[1:]:                                  # fundido de m muestras
        x = np.concatenate([x[:-m], x[-m:] + p[:m], p[m:]])
    return x


def clip(clase, snr_db, rng):
    """Un clip de NCLIP muestras enteras de 16 bits de la clase dada con la SNR dada (dB)."""
    nivel = 10 ** (rng.uniform(-26, -10) / 20) * 32767    # valor eficaz de la palabra
    fondo = lfilter([1.0], [1.0, -rng.uniform(0, 0.9)], rng.standard_normal(NCLIP))
    fondo /= np.sqrt(np.mean(fondo ** 2))
    x = np.zeros(NCLIP)
    if clase == "silencio":
        nivel_f = nivel / 10 ** (snr_db / 20)
    else:
        segs = PALABRAS[clase] if clase != "otra" else OTRAS[rng.choice(sorted(OTRAS))]
        p = palabra(segs, rng)[:NCLIP]
        p = p / np.sqrt(np.mean(p ** 2)) * nivel
        o = rng.integers(0, NCLIP - len(p) + 1)
        x[o:o + len(p)] = p
        nivel_f = nivel / 10 ** (snr_db / 20)
    x = x + nivel_f * fondo
    return np.clip(np.round(x), -32768, 32767).astype(np.int64)


def conjunto(n_por_clase, snrs, rng):
    """Lista de (clip, clase, snr) mezclada."""
    datos = []
    for c, nombre in enumerate(CLASES):
        for i in range(n_por_clase):
            snr = float(rng.choice(snrs)) if len(snrs) > 1 else float(snrs[0])
            datos.append((clip(nombre, snr, rng), c, snr))
    orden = rng.permutation(len(datos))
    return [datos[i] for i in orden]
