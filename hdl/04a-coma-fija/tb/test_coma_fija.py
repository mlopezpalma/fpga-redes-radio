"""Banco cocotb de 04a-coma-fija: cada salida, bit a bit contra modelo.py."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock

import modelo
from comun import aleatorias, arranca, flujo, formato

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


@cocotb.test()
async def esquinas(dut):
    """−1 · −1 (el único producto que no cabe), máximos, cero y uno, en los cuatro modos."""
    await arranca(dut)
    f = formato(dut)
    ma, mb = 1 << (f["WA"] - 1), 1 << (f["WB"] - 1)
    pares = [(-ma, -mb), (-ma, mb - 1), (ma - 1, mb - 1), (ma - 1, -mb), (0, -mb), (1, 1), (-1, 1), (-1, -1)]
    await flujo(dut, [(a, b, m, s) for a, b in pares for m in range(4) for s in range(2)])


@cocotb.test()
async def empates(dut):
    """b = ±½ y a impar: el producto cae justo a medio LSB y cada modo resuelve el empate a su manera."""
    await arranca(dut)
    f = formato(dut)
    medio = 1 << (f["FB"] - 1)
    rng = random.Random(4)
    ma = 1 << (f["WA"] - 1)
    impares = [2 * rng.randrange(-ma // 2, ma // 2) + 1 for _ in range(50)] + [1, -1, 3, -3]
    r = await flujo(dut, [(a, s * medio, m, 1) for a in impares for s in (1, -1) for m in range(4)])
    if f == modelo.DEFECTO:   # con K = 15 el empate es exacto: el convergente siempre da par
        conv = [y for (y, _), (a, s, m) in zip(r, [(a, s, m) for a in impares for s in (1, -1)
                                                   for m in range(4)]) if m == 2]
        assert all(y % 2 == 0 for y in conv)


@cocotb.test()
async def aleatoria(dut):
    """4000 productos al azar (semilla 4), con modo y saturación al azar y un 20 % de ciclos sin muestra."""
    await arranca(dut)
    rng = random.Random(4)
    await flujo(dut, aleatorias(formato(dut), rng, 4000), rng, huecos=0.2)


class Alterna:
    """Sustituto de random.Random para flujo(): un ciclo sin muestra antes de cada una, salvo la primera.
    Así cada entrada dura dos ciclos y el diagrama de tiempos puede escribir su valor."""
    def __init__(self):
        self.n = 0

    def random(self):
        self.n += 1
        return 0.0 if self.n % 2 == 0 and self.n > 1 else 1.0


@cocotb.test()
async def latencia(dut):
    """Traza para el diagrama de tiempos: seis productos, cada uno sostenido dos ciclos, y su salida."""
    t = Traza(dut, ["rst", "val_ent", "a:s", "b:s", "modo", "sat", "val_sal", "y:s", "desb"],
              "04a-coma-fija-latencia")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(22))
    await arranca(dut, reloj=False)
    q = 1 << 15
    await flujo(dut, [(q // 2, q // 2, 0, 1), (-q, -q, 0, 1), (-q, -q, 0, 0),
                      (5, q // 2, 0, 1), (5, q // 2, 1, 1), (5, q // 2, 2, 1)], Alterna(), huecos=0.5)
    await captura
    t.guarda()
