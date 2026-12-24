"""Reentrena la red de modulaciones del capítulo 48, la cuantifica a 8 bits y escribe rtl/ de 59c.

1. La red es la de calculos/cap48_sim.py, con su misma semilla (43) y el mismo orden de llamadas que
   cap48_sim.red(): los mismos datos, los mismos pesos y los mismos conjuntos de prueba (se comprueba
   que la precisión en coma flotante coincide con evidencia/48-sim.json).
2. Cuantificación tras el entrenamiento: rasgos tipificados a 8 bits sin signo con punto cero 128 y
   s_x del percentil 99,9 de |f|; pesos simétricos por capa (max|W|/127); activaciones sin signo con
   s_y del percentil 99,9 (calibración con 3000 ejemplos de entrenamiento); M = s_w·s_x/s_y en
   m0·2^-desp con la función de 51a; logits con cero en 128.
Escribe rtl/pesos.hex, sesgos.hex, requant.vh, resultados.json y tb/prueba.npz (todos los ejemplos de
prueba ya cuantificados, para el banco). Uso (desde repo/): ~/.venvs/fpga/bin/python hdl/59c-modulaciones/entrena.py
"""
import importlib.util
import json
import sys
import time
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
AQUI = Path(__file__).resolve().parent
REPO = AQUI.parents[1]
sys.path.insert(0, str(AQUI))
import modelo  # noqa: E402

_spec = importlib.util.spec_from_file_location("cap48_sim", REPO / "calculos" / "cap48_sim.py")
C43 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(C43)
SNR_PRUEBA = [-10, -5, 0, 5, 10, 15, 20]


def cuantifica(W, b, mu, sd, Xcal):
    """Red real (W[k]: entrada × salida, como cap48) → capas enteras de modelo.red y escalas."""
    f = (Xcal - mu) / sd
    sx = float(np.percentile(np.abs(f), 99.9)) / 127
    capas, escalas, s_in, z_in = [], [], sx, 128
    h = f
    for k in range(3):
        Wk = W[k].T                                    # (salida, entrada)
        z = h @ W[k] + b[k]
        sw = float(np.max(np.abs(Wk))) / 127
        Wq = np.clip(np.round(Wk / sw), -127, 127).astype(np.int64)
        bq = np.round(b[k] / (sw * s_in)).astype(np.int64) - z_in * Wq.sum(axis=1)
        if k < 2:
            h = np.maximum(z, 0)
            sy = float(np.percentile(h, 99.9)) / 255
            cero = 0
        else:
            sy = float(np.percentile(np.abs(z), 99.9)) / 127
            cero = 128
        M = sw * s_in / sy
        m0, desp = M46.multiplicador(M)
        bq = bq + int(round(cero * 2 ** desp / m0))     # el cero de la salida, dentro del sesgo
        capas.append((Wq, bq, m0, desp))
        escalas.append({"s_w": sw, "s_entrada": s_in, "s_y": sy, "M": M, "m0": m0, "desp": desp})
        s_in, z_in = sy, 0
    return capas, sx, escalas


def x_entero(X, mu, sd, sx):
    return np.clip(np.round((X - mu) / sd / sx) + 128, 0, 255).astype(np.int64)


M46 = modelo.M46


def main():
    t0 = time.time()
    rng = np.random.default_rng(43)                        # lo mismo que cap48_sim.red()
    Xe, ye, _ = C43.datos(3000, np.arange(-10, 21, 1.0), rng)
    mu, sd = Xe.mean(axis=0), Xe.std(axis=0) + 1e-9
    W, b, _ = C43.entrena((Xe - mu) / sd, ye, semilla=43)
    capas, sx, escalas = cuantifica(W, b, mu, sd, Xe[::7])
    modelo.escribe(capas)
    ref43 = json.loads((REPO / "evidencia" / "48-sim.json").read_text())["red"]["por_snr"]
    res = {"clases": C43.CLASES, "s_x": sx, "escalas": escalas, "por_snr": {}}
    Xb, yb, sb = [], [], []
    for snr in SNR_PRUEBA:
        Xp, yp, _ = C43.datos(400, [float(snr)], rng)
        cf = C43.predice(W, b, (Xp - mu) / sd)
        xq = x_entero(Xp, mu, sd, sx)
        ci, _, _ = modelo.red(xq, capas)
        conf = np.zeros((7, 7), int)
        for a, c in zip(yp, ci):
            conf[a, c] += 1
        res["por_snr"][str(snr)] = {"float": float(np.mean(cf == yp)), "entera": float(np.mean(ci == yp)),
                                    "float_cap48": ref43[str(snr)]["acierto"], "coinciden": float(np.mean(cf == ci)),
                                    "confusion": conf.tolist(), "n": int(len(yp))}
        Xb.append(xq), yb.append(yp), sb.append(np.full(len(yp), snr))
        print(snr, res["por_snr"][str(snr)]["float"], ref43[str(snr)]["acierto"],
              res["por_snr"][str(snr)]["entera"], flush=True)
    np.savez_compressed(AQUI / "tb" / "prueba.npz", X=np.concatenate(Xb).astype(np.uint8),
                        y=np.concatenate(yb), snr=np.concatenate(sb))
    res["segundos"] = round(time.time() - t0, 1)
    (AQUI / "resultados.json").write_text(json.dumps(res, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
