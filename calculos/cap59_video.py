"""Detección en vídeo del capítulo 59 con los modelos bit a bit de 33b, 33d y 55a → evidencia/59-video.json.

Escena de 160 × 120 píxeles: fondo oscuro (16) con ruido gaussiano de desviación sigma y un 2 % de sal y
pimienta, y una cifra de MNIST (prueba, en orden) pegada en un lugar al azar; una de cada diez imágenes va
sin cifra. La cadena es la del hardware:
  1. mediana 3 × 3 de 33b (su modelo; se comprueba que la versión de NumPy coincide con él);
  2. umbral y momentos de 33d (su modelo): N, Sx, Sy; hay objeto si N ≥ NMIN;
  3. recorte de 28 × 28 centrado en (Sx/N, Sy/N), con los píxeles que no pasan el umbral a 0;
  4. la CNN de 55a (modelo.capas, con la densa) da la clase.
Semilla 53. Datos: MNIST (ver hdl/53a-mlp-mnist/mnist.py: origen y licencia).
Uso (desde repo/): ~/.venvs/fabrica/bin/python calculos/cap59_video.py
"""
import importlib.util
import json
import sys
import time
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
SALIDA = REPO / "evidencia" / "59-video.json"


def _mod(nombre, ruta):
    spec = importlib.util.spec_from_file_location(nombre, ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MED = _mod("modelo_33b", REPO / "hdl" / "33b-mediana" / "modelo.py")
CEN = _mod("modelo_33d", REPO / "hdl" / "33d-centroide" / "modelo.py")
CNN = _mod("modelo_55a", REPO / "hdl" / "55a-conv2d" / "modelo.py")
MNIST = _mod("mnist_53a", REPO / "hdl" / "53a-mlp-mnist" / "mnist.py")
ANCHO, ALTO, FONDO, UMBRAL, NMIN = 160, 120, 16, 100, 20
SIGMAS = [0, 20, 40, 60, 80]
N_IMAGENES = 400


def mediana(img):
    """La de 33b en NumPy: la salida (y, x) es la mediana de las filas y-2…y y columnas x-2…x."""
    out = np.zeros_like(img)
    v = np.lib.stride_tricks.sliding_window_view(img, (3, 3))
    out[2:, 2:] = np.median(v.reshape(ALTO - 2, ANCHO - 2, 9), axis=2).astype(img.dtype)
    return out


def escena(digito, sigma, rng):
    img = FONDO + rng.normal(0, sigma, (ALTO, ANCHO)) if sigma else np.full((ALTO, ANCHO), float(FONDO))
    verdad = None
    if digito is not None:
        x0, y0 = int(rng.integers(0, ANCHO - 28)), int(rng.integers(0, ALTO - 28))
        d = digito.reshape(28, 28).astype(float)
        img[y0:y0 + 28, x0:x0 + 28] = np.maximum(img[y0:y0 + 28, x0:x0 + 28], d)
        yy, xx = np.nonzero(d > UMBRAL)
        verdad = (x0 + xx.mean() + 1, y0 + yy.mean() + 1)    # la mediana retrasa un píxel
    img = np.clip(np.round(img), 0, 255).astype(np.int64)
    sp = rng.random((ALTO, ANCHO))
    img[sp < 0.01], img[sp > 0.99] = 0, 255
    return img, verdad


def recorte(img, cx, cy):
    pad = np.pad(img, 14)
    c = pad[cy:cy + 28, cx:cx + 28]                          # centrado en (cx, cy) de img
    return np.where(c > UMBRAL, c, 0)


def main():
    t0 = time.time()
    R = CNN.carga_red()
    X, y = MNIST.cargar("test")
    rng = np.random.default_rng(53)
    # la mediana de NumPy es la del modelo de 33b
    img, _ = escena(X[0], 20, rng)
    ref = np.array(MED.mediana(img.tolist())).reshape(ALTO, ANCHO)
    assert np.array_equal(ref, mediana(img)), "la mediana de NumPy no es la de 33b"
    res = {"sigmas": SIGMAS, "n": N_IMAGENES, "umbral": UMBRAL, "nmin": NMIN, "por_sigma": {}}
    ejemplo = None
    for s in SIGMAS:
        det = falsas = vacias = aciertos = con_cifra = 0
        err, n_vacias = [], []
        for k in range(N_IMAGENES):
            vacia = k % 10 == 9
            img, verdad = escena(None if vacia else X[k], s, rng)
            med = mediana(img)
            n, sx, sy, *_ = CEN.momentos(med.tolist(), UMBRAL)
            hay = n >= NMIN
            if vacia:
                vacias += 1
                falsas += hay
                n_vacias.append(n)
                continue
            con_cifra += 1
            if not hay:
                continue
            det += 1
            cx, cy = sx // n, sy // n
            err.append(float(np.hypot(cx - verdad[0], cy - verdad[1])))
            c = recorte(med, cx, cy)
            clase = int(CNN.capas(R, c)["logits"].argmax())
            aciertos += clase == int(y[k])
            if s == 20 and ejemplo is None and k == 3:
                ejemplo = {"img": img.tolist(), "med": med.tolist(), "recorte": c.tolist(), "cx": int(cx),
                           "cy": int(cy), "caja": [int(v) for v in CEN.momentos(med.tolist(), UMBRAL)[3:]],
                           "clase": clase, "verdad": int(y[k])}
        res["por_sigma"][str(s)] = {"detectadas": det, "con_cifra": con_cifra, "aciertos": aciertos,
                                    "vacias": vacias, "falsas": int(falsas),
                                    "error_centro_px": float(np.mean(err)) if err else None,
                                    "pixeles_falsos": float(np.mean(n_vacias))}
        print(s, res["por_sigma"][str(s)], flush=True)
    # la misma CNN sobre las mismas cifras limpias, sin cámara
    limpias = [k for k in range(N_IMAGENES) if k % 10 != 9]
    res["aciertos_limpias"] = int(np.sum(CNN.clasifica(R, X[limpias].reshape(-1, 28, 28)) == y[limpias]))
    res["ejemplo"] = ejemplo
    res["segundos"] = round(time.time() - t0, 1)
    SALIDA.write_text(json.dumps(res) + "\n")


if __name__ == "__main__":
    main()
