"""Entrena la red 4-8-4 de 31c para detectar anomalías en el residuo del Kalman de 40b y escribe rtl/.

1. Datos: secuencias de 24 tramas de 64 muestras de modelo.secuencia (semilla 53 para entrenar, 54 para
   probar); los rasgos de cada trama son los de 31c sobre el residuo r = sat16((z - θ) >> 2) del modelo
   bit a bit del Kalman.
2. Red 4-8-4 en coma flotante con la función de entrenamiento de 31c (Adam, entrada f/64).
3. Pesos de 8 bits con escalas potencia de dos, como 31c, pero con S1 = 5, el de 31c (el mismo red.vh).
Escribe rtl/pesos1.hex, sesgos1.hex, pesos2.hex, sesgos2.hex, red.vh, resultados.json y tb/prueba.npz.
Uso (desde repo/): ~/.venvs/fpga/bin/python hdl/59d-anomalias/entrena.py
"""
import importlib.util
import json
import math
import sys
import time
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
AQUI = Path(__file__).resolve().parent


def _carga(nombre, ruta):
    spec = importlib.util.spec_from_file_location(nombre, ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MOD = _carga("modelo_59d", AQUI / "modelo.py")
E26 = _carga("entrena_31c", AQUI.parent / "31c-clasificador" / "entrena.py")
S1 = 5                                       # el de 31c
TRAMAS = 24


def conjunto(n_sec, semilla):
    rng = np.random.default_rng(semilla)
    X, y, secs = [], [], []
    for _ in range(n_sec):
        c = MOD.clases_secuencia(TRAMAS, rng)
        m = MOD.secuencia(c, rng)
        f, _ = MOD.rasgos_secuencia(m)
        X.append(f), y.append(c), secs.append((m, c))
    return np.concatenate(X), np.concatenate(y), secs


def cuantifica(par, X):
    """Como E26.cuantifica, con S1 fijo: qh = q1 + 6 - S1."""
    W1, b1, W2, b2 = par
    q1 = int(math.floor(math.log2(127 / np.abs(W1).max())))
    q2 = int(math.floor(math.log2(127 / np.abs(W2).max())))
    qh = q1 + 6 - S1
    P = {"w1": [int(v) for v in np.round(W1 * 2 ** q1).ravel()],
         "b1": [int(v) for v in np.round(b1 * 2 ** (q1 + 6))],
         "w2": [int(v) for v in np.round(W2 * 2 ** q2).ravel()],
         "b2": [int(v) for v in np.round(b2 * 2 ** (q2 + qh))], "S1": S1}
    _, h = E26.predice_flotante(par, X)
    return P, {"q1": q1, "q2": q2, "qh": qh, "h_saturada": float(np.mean(h * 2 ** qh > 255))}


def main():
    t0 = time.time()
    Xe, ye, _ = conjunto(150, 53)
    Xp, yp, secs = conjunto(60, 54)
    par = E26.entrenar(Xe, ye, semilla=53, pasos=4000)
    P, esc = cuantifica(par, Xe)
    rtl = AQUI / "rtl"

    def hexs(vals, bits):
        return "".join(f"{v & ((1 << bits) - 1):0{bits // 4}x}\n" for v in vals)
    (rtl / "pesos1.hex").write_text(hexs(P["w1"], 8))
    (rtl / "sesgos1.hex").write_text(hexs(P["b1"], 24))
    (rtl / "pesos2.hex").write_text(hexs(P["w2"], 8))
    (rtl / "sesgos2.hex").write_text(hexs(P["b2"], 24))
    (rtl / "red.vh").write_text(f"// lo escribe entrena.py (el mismo S1 que 31c)\nlocalparam S1 = {S1};\n")
    pf, _ = E26.predice_flotante(par, Xp)
    pi = np.array([MOD.red(list(f), P)[0] for f in Xp])
    conf = np.zeros((4, 4), int)
    for a, b in zip(yp, pi):
        conf[a, b] += 1
    res = {"clases": MOD.CLASES, "tramas_entrena": int(len(ye)), "tramas_prueba": int(len(yp)),
           "exactitud_flotante": float(np.mean(pf == yp)), "exactitud_entera": float(np.mean(pi == yp)),
           "coinciden": float(np.mean(pf == pi)), "confusion_entera": conf.tolist(), "escalas": esc,
           "por_clase_entrena": np.bincount(ye, minlength=4).tolist(), "segundos": round(time.time() - t0, 1),
           "rasgos_prueba": Xp.tolist(), "clase_prueba": yp.tolist()}
    (AQUI / "resultados.json").write_text(json.dumps(res, ensure_ascii=False) + "\n")
    # el banco: las 60 secuencias de prueba
    np.savez_compressed(AQUI / "tb" / "prueba.npz", w=np.array([[w for w, _ in m] for m, _ in secs]),
                        z=np.array([[z for _, z in m] for m, _ in secs]), y=np.array([c for _, c in secs]))
    print({k: res[k] for k in ("exactitud_flotante", "exactitud_entera", "coinciden", "confusion_entera",
                               "escalas", "por_clase_entrena", "segundos")})


if __name__ == "__main__":
    main()
