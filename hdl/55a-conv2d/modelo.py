"""Modelo bit a bit de 55a-conv2d: la CNN de MNIST en enteros, capa a capa (igual que rtl/).

Capa convolucional 3×3 válida (sin relleno), con CI canales de entrada y CO de salida:
    acc[y,x,o] = b[o] + Σ_{i,r,c} a[y+r, x+c, i]·W[o,i,r,c]     a sin signo de 8 bits, W con signo
    t = acc·m0[o] >> (desp[o] - 1);  y = min(max((t + 1) >> 1, 0), 255)     (ReLU y saturación)
Máximo 2×2 con paso 2 (descarta la última fila y columna si son impares).
Densa final: logit[k] = b[k] + Σ f·W[k], f en orden (fila, columna, canal); la clase es el mayor.
La requantización es la de hdl/51a-neurona (capítulo 51). Los >> son aritméticos.

Hardware (rtl/conv3x3.v): en cada ciclo hace 9·PI·PO productos; una ventana pide
F = (CI/PI)·(CO/PO) ciclos, y los píxeles deben llegar separados F ciclos como mínimo.
Uso: python modelo.py  → regenera rtl/*.hex y rtl/pesos_pkg.vhd desde red.json.
"""
import json
import math
from pathlib import Path

import numpy as np

AQUI = Path(__file__).resolve().parent
BM = 16
# capas del top cnn: ancho de la línea de entrada, canales y paralelismo
CAPAS = {1: dict(ANCHO=28, CI=1, CO=4, PI=1, PO=1),
         2: dict(ANCHO=13, CI=4, CO=8, PI=1, PO=1)}
SEPARACION = 16          # ciclos entre píxeles de la cámara en el banco (≥ F1 y ≥ F2/2)


def anchura_acumulador(ci):
    """Bits del acumulador: 15 del producto 8×8 (255·127 < 2^15), log2 de los 9·CI
    términos, uno para el sesgo y uno de signo."""
    return 17 + math.ceil(math.log2(9 * ci))


def ciclos_por_pixel(CI, CO, PI=1, PO=1):
    return (CI // PI) * (CO // PO)


def multiplicador(M, bm=BM):
    """M real > 0 → (m0, desp) con M ≈ m0·2^-desp y 2^(bm-1) ≤ m0 < 2^bm (como 51a)."""
    e = math.floor(math.log2(M))
    m0 = round(M * 2.0 ** (bm - 1 - e))
    if m0 == 1 << bm:
        m0, e = m0 >> 1, e + 1
    desp = bm - 1 - e
    assert 1 <= desp <= 63, f"M = {M} no cabe con desp de 6 bits"
    return m0, desp


def requant(acc, m0, desp):
    t = (acc * m0) >> (desp - 1)
    return np.clip((t + 1) >> 1, 0, 255)


def carga_red(ruta=AQUI / "red.json"):
    d = json.loads(Path(ruta).read_text(encoding="utf-8"))
    R = {}
    for n in ("conv1", "conv2", "densa"):
        c = d[n]
        R[n] = {"W": np.array(c["W"], dtype=np.int64), "b": np.array(c["b"], dtype=np.int64)}
        if "m0" in c:
            R[n]["m0"] = np.array(c["m0"], dtype=np.int64)
            R[n]["desp"] = np.array(c["desp"], dtype=np.int64)
    for n, k in (("conv1", 1), ("conv2", 2)):
        lim = 9 * CAPAS[k]["CI"] * (1 << 15)
        assert np.all(np.abs(R[n]["b"]) <= lim), f"el sesgo de {n} no cabe en el acumulador"
    return R


def ventanas(a):
    """(..., H, W, C) → (..., H-2, W-2, C, 3, 3)."""
    return np.lib.stride_tricks.sliding_window_view(a, (3, 3), axis=(-3, -2))


def conv(a, capa):
    """a: (..., H, W, CI) enteros 0..255 → (..., H-2, W-2, CO) enteros 0..255."""
    v = ventanas(np.asarray(a, dtype=np.int64))
    acc = np.einsum("...irs,oirs->...o", v, capa["W"]) + capa["b"]
    return requant(acc, capa["m0"], capa["desp"]), acc


def maximo(a):
    a = np.asarray(a)
    h, w = a.shape[-3] // 2, a.shape[-2] // 2
    b = a[..., :2 * h, :2 * w, :]
    b = b.reshape(*a.shape[:-3], h, 2, w, 2, a.shape[-1])
    return b.max(axis=(-4, -2))


def capas(R, img):
    """img (28, 28) o (n, 28, 28) → dict con la salida entera de cada capa."""
    x = np.asarray(img, dtype=np.int64)[..., None]
    c1, acc1 = conv(x, R["conv1"])
    p1 = maximo(c1)
    c2, acc2 = conv(p1, R["conv2"])
    p2 = maximo(c2)
    f = p2.reshape(*p2.shape[:-3], -1)
    logits = f @ R["densa"]["W"].T + R["densa"]["b"]
    return {"c1": c1, "acc1": acc1, "p1": p1, "c2": c2, "acc2": acc2, "p2": p2, "logits": logits}


def densa(R, p2):
    """Clase a partir de las 5×5×8 características (las que da el hardware)."""
    f = np.asarray(p2, dtype=np.int64).reshape(-1)
    return int(np.argmax(f @ R["densa"]["W"].T + R["densa"]["b"]))


def clasifica(R, imgs, lote=500):
    out = []
    for i in range(0, len(imgs), lote):
        out.append(capas(R, imgs[i:i + lote])["logits"].argmax(-1))
    return np.concatenate(out)


def operaciones():
    """MAC, pesos y activaciones de cada capa del top (para el texto)."""
    filas = []
    h = w = 28
    ci = 1
    for k, co in ((1, 4), (2, 8)):
        ho, wo = h - 2, w - 2
        filas.append({"capa": f"conv{k}", "entrada": (h, w, ci), "salida": (ho, wo, co),
                      "mac": ho * wo * co * 9 * ci, "pesos": co * ci * 9 + co})
        h, w, ci = ho // 2, wo // 2, co
    filas.append({"capa": "densa", "entrada": (h, w, ci), "salida": (10,),
                  "mac": h * w * ci * 10, "pesos": h * w * ci * 10 + 10})
    return filas


# ---------------------------------------------------------------- tablas del HDL
def palabras(capa, CI, CO, PI, PO):
    """ROM de pesos: una palabra de 9·PI·PO·8 bits por paso k = og·(CI/PI) + ig, y ROM de
    requantización: una palabra de PO·54 bits {desp, m0, sesgo} por grupo de salida og."""
    W, b, m0, de = capa["W"], capa["b"], capa["m0"], capa["desp"]
    rw, rr = [], []
    for og in range(CO // PO):
        for ig in range(CI // PI):
            v = 0
            for q in range(PO):
                for p in range(PI):
                    for j in range(9):
                        peso = int(W[og * PO + q, ig * PI + p, j // 3, j % 3]) & 0xFF
                        v |= peso << (((q * PI + p) * 9 + j) * 8)
            rw.append(v)
        v = 0
        for q in range(PO):
            o = og * PO + q
            v |= ((int(de[o]) << 48) | (int(m0[o]) << 32) | (int(b[o]) & 0xFFFFFFFF)) << (q * 54)
        rr.append(v)
    return rw, rr


def escribe_rtl(R, carpeta=AQUI / "rtl"):
    for k, cfg in CAPAS.items():
        rw, rr = palabras(R[f"conv{k}"], cfg["CI"], cfg["CO"], cfg["PI"], cfg["PO"])
        dw = (9 * cfg["PI"] * cfg["PO"] * 8 + 3) // 4
        dr = (54 * cfg["PO"] + 3) // 4
        (carpeta / f"c{k}_pesos.hex").write_text("".join(f"{v:0{dw}x}\n" for v in rw))
        (carpeta / f"c{k}_req.hex").write_text("".join(f"{v:0{dr}x}\n" for v in rr))
    lin = ["-- Generado por modelo.py desde red.json: pesos y requantización de la CNN de 55a.",
           "-- W en orden (salida, entrada, fila, columna); sesgo, m0 y desp por canal de salida.",
           "package pesos_pkg is"]
    for k in CAPAS:
        c = R[f"conv{k}"]
        for nombre, v in (("W", c["W"].reshape(-1)), ("B", c["b"]), ("M0", c["m0"]), ("DESP", c["desp"])):
            vals = [str(int(x)) for x in v]
            filas = [", ".join(vals[i:i + 12]) for i in range(0, len(vals), 12)]
            cuerpo = ",\n    ".join(filas)
            lin.append(f"  constant C{k}_{nombre} : integer_vector(0 to {len(vals) - 1}) := (\n    {cuerpo});")
    lin.append("end package;")
    (carpeta / "pesos_pkg.vhd").write_text("\n".join(lin) + "\n")


if __name__ == "__main__":
    escribe_rtl(carga_red())
