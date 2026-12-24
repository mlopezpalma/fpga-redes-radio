"""13a-axi-lite en la KV260 con PYNQ (comprobar en la placa).

Copia a la placa kv260.bit y kv260.hwh (de vivado/construir.py) y modelo.py, y ejecuta:
    sudo python3 prueba_pynq.py
"""
import random
import time

from pynq import MMIO, Overlay

import modelo                      # el mismo modelo del banco

ov = Overlay("kv260.bit")          # carga el bitstream y lee el mapa del .hwh
base = ov.ip_dict["mac"]["phys_addr"]   # 0xA0000000, del diseño de bloques
mac = MMIO(base, 0x1000)

assert mac.read(0x00) == modelo.ID, "no responde el periférico"
ref, rng = modelo.Periferico(), random.Random(13)
for _ in range(1000):              # las mismas operaciones contra el modelo
    a, b = rng.randrange(1 << 32), rng.randrange(1 << 32)
    for d, v in ((0x08, a), (0x0C, b), (0x04, 1)):
        mac.write(d, v)
        ref.escribe(d, v)
    assert mac.read(0x10) == ref.lee(0x10)[0]
assert mac.read(0x14) == ref.lee(0x14)[0] and mac.read(0x18) == 1000

n = 100_000                        # latencia de una lectura vista desde Python
t0 = time.perf_counter()
for _ in range(n):
    mac.read(0x00)
print(f"lectura: {(time.perf_counter() - t0) / n * 1e9:.0f} ns por llamada")
