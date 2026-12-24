"""Lector de MNIST (formato IDX comprimido) para 53a-mlp-mnist.

Datos: MNIST, de Y. LeCun, C. Cortes y C. J. C. Burges (yann.lecun.com/exdb/mnist).
La página original no indica licencia; la ficha de Hugging Face (ylecun/mnist) la
declara MIT (consultado el 2026-12-19). Copia descargada del espejo de PyTorch:
https://ossci-datasets.s3.amazonaws.com/mnist/ (SHA-256 en SUMAS).
Si faltan los ficheros de datos/, se descargan.
"""
import gzip
import hashlib
import urllib.request
from pathlib import Path

import numpy as np

DATOS = Path(__file__).resolve().parent / "datos"
ESPEJO = "https://ossci-datasets.s3.amazonaws.com/mnist/"
FICHEROS = {
    "train": ("train-images-idx3-ubyte.gz", "train-labels-idx1-ubyte.gz"),
    "test": ("t10k-images-idx3-ubyte.gz", "t10k-labels-idx1-ubyte.gz"),
}
SUMAS = {
    "t10k-images-idx3-ubyte.gz": "8d422c7b0a1c1c79245a5bcf07fe86e33eeafee792b84584aec276f5a2dbc4e6",
    "t10k-labels-idx1-ubyte.gz": "f7ae60f92e00ec6debd23a6088c31dbd2371eca3ffa0defaefb259924204aec6",
    "train-images-idx3-ubyte.gz": "440fcabf73cc546fa21475e81ea370265605f56be210a4024d2ca8f203523609",
    "train-labels-idx1-ubyte.gz": "3552534a0a558bbed6aed32b30c495cca23d567ec52cac8be1a0730e8010255c",
}


def _fichero(nombre):
    f = DATOS / nombre
    if not f.exists():
        DATOS.mkdir(exist_ok=True)
        urllib.request.urlretrieve(ESPEJO + nombre, f)
    if hashlib.sha256(f.read_bytes()).hexdigest() != SUMAS[nombre]:
        raise ValueError(f"{nombre}: la suma SHA-256 no coincide")
    return f


def cargar(conjunto="test"):
    """(X, y): X uint8 de forma (n, 784), píxel i = fila·28 + columna; y uint8."""
    fi, fe = FICHEROS[conjunto]
    with gzip.open(_fichero(fi)) as g:
        X = np.frombuffer(g.read(), np.uint8, offset=16).reshape(-1, 784)
    with gzip.open(_fichero(fe)) as g:
        y = np.frombuffer(g.read(), np.uint8, offset=8)
    return X, y
