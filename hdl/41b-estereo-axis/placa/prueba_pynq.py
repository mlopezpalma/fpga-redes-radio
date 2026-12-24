"""Prueba de 41b en la KR260 con PYNQ: manda el par estéreo sintético por el DMA y compara con el modelo.
Sin probar en la placa (ver MEDIDAS.md). Necesita kr260.bit y kr260.hwh de vivado/construir.py.

    sudo python3 prueba_pynq.py kr260.bit
"""
import sys
import time

import numpy as np
from pynq import Overlay, allocate

sys.path.insert(0, "..")
import modelo  # noqa: E402

ANCHO, ALTO = 640, 480                      # los del diseño de bloques
ol = Overlay(sys.argv[1])
dma, sad = ol.dma, ol.sad
assert sad.read(0x00) == modelo.ID
assert sad.read(0x14) == (ALTO << 16) | ANCHO

izq, der, gt = modelo.sad.escena(ALTO, ANCHO, sigma=4)
ent = allocate(shape=(ALTO * ANCHO,), dtype=np.uint16)
sal = allocate(shape=(ALTO * ANCHO,), dtype=np.uint16)
ent[:] = (der.astype(np.uint16) << 8 | izq.astype(np.uint16)).ravel()
t0 = time.perf_counter()
dma.recvchannel.transfer(sal)               # primero el que recibe
dma.sendchannel.transfer(ent)
dma.sendchannel.wait()
dma.recvchannel.wait()
t = time.perf_counter() - t0

ref = np.array([w for w, _ in modelo.palabras(izq, der)], np.uint16)
print("palabras distintas:", int(np.count_nonzero(sal != ref)))
print(f"tiempo por imagen: {t * 1e3:.2f} ms ({ALTO * ANCHO / t / 1e6:.1f} Mpíxel/s)")
print("PARADAS:", sad.read(0x0C), " ESPERAS:", sad.read(0x10), " IMAGENES:", sad.read(0x08))
disp = (sal & 0xF).reshape(ALTO, ANCHO)
ok = disp[2:, modelo.D + 1:] == gt[1:-1, modelo.D:-1]
print(f"píxeles con la disparidad exacta: {100 * ok.mean():.1f} %")
