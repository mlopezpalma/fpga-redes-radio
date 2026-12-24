"""Entrena la red densa 64-16-10 de 57a con los dígitos 8×8 de scikit-learn (PyTorch, CPU).

  ~/.venvs/fpga/bin/python hdl/57a-mlp-hls4ml/hls/entrena.py      (desde repo/)

Escribe hls/red_float.npz (W1, b1, W2, b2 en coma flotante, y el reparto de los datos) y
hls/entrena.json (curva y exactitud). La red no lleva softmax: la clase es el argmax de los
logits, igual en coma flotante que en el hardware.
"""
import json
import time
from pathlib import Path

import numpy as np
import torch
from sklearn.datasets import load_digits
from sklearn.model_selection import train_test_split

HLS = Path(__file__).resolve().parent
SEMILLA = 51
N0, N1, N2 = 64, 16, 10


def datos():
    """Píxeles 0..16 divididos por 16 (exactos con 4 bits fraccionarios) y reparto 75/25 fijo."""
    d = load_digits()
    X = d.data.astype(np.float64) / 16.0
    return train_test_split(X, d.target, test_size=0.25, random_state=SEMILLA, stratify=d.target)


def main():
    torch.manual_seed(SEMILLA)
    Xe, Xp, ye, yp = datos()
    red = torch.nn.Sequential(torch.nn.Linear(N0, N1), torch.nn.ReLU(), torch.nn.Linear(N1, N2))
    opt = torch.optim.Adam(red.parameters(), lr=0.01, weight_decay=1e-4)
    te, tye = torch.tensor(Xe, dtype=torch.float32), torch.tensor(ye)
    tp = torch.tensor(Xp, dtype=torch.float32)
    curva, t0 = [], time.time()
    for ep in range(1, 151):
        perm = torch.randperm(len(te))
        for i in range(0, len(te), 64):
            idx = perm[i:i + 64]
            opt.zero_grad()
            perdida = torch.nn.functional.cross_entropy(red(te[idx]), tye[idx])
            perdida.backward()
            opt.step()
        if ep % 10 == 0:
            with torch.no_grad():
                prec = float((red(tp).argmax(1).numpy() == yp).mean())
            curva.append({"epoca": ep, "perdida": float(perdida.detach()), "prec_prueba": prec})
    W1, b1 = red[0].weight.detach().double().numpy(), red[0].bias.detach().double().numpy()
    W2, b2 = red[2].weight.detach().double().numpy(), red[2].bias.detach().double().numpy()
    np.savez(HLS / "red_float.npz", W1=W1, b1=b1, W2=W2, b2=b2, Xe=Xe, ye=ye, Xp=Xp, yp=yp)
    with torch.no_grad():
        prec = float((red(tp).argmax(1).numpy() == yp).mean())
    r = {"semilla": SEMILLA, "red": [N0, N1, N2], "n_entrena": len(Xe), "n_prueba": len(Xp),
         "epocas": 150, "prec_float": prec, "segundos": round(time.time() - t0, 1), "curva": curva,
         "torch": torch.__version__}
    (HLS / "entrena.json").write_text(json.dumps(r, indent=1) + "\n")
    print(json.dumps({k: v for k, v in r.items() if k != "curva"}))


if __name__ == "__main__":
    main()
