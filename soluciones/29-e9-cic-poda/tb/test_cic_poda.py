"""Banco del CIC con poda (ejercicio 24.9): bit a bit con el modelo, y el error frente a la salida ideal
dentro de lo que predice el modelo de ruido de Hogenauer."""
import random
import statistics
import sys
from pathlib import Path

import cocotb
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "hdl" / "29a-cic" / "tb"))
from test_cic import arranca, flujo  # noqa: E402


def compara(ys, xs):
    ref = modelo.cic(xs)
    assert len(ys) == len(ref), f"salen {len(ys)} de {len(ref)}"
    malas = [k for k, (a, b) in enumerate(zip(ys, ref)) if a != b]
    assert not malas, f"{len(malas)} muestras distintas; la primera, la {malas[0]}"


@cocotb.test()
async def aleatoria(dut):
    """8000 muestras al azar (semilla 24) con huecos: bit a bit, y varianza del error ≤ 1,5 veces la teoría."""
    await arranca(dut)
    rng = random.Random(24)
    xs = [rng.randrange(-32768, 32768) for _ in range(8000)]
    ys, _, _ = await flujo(dut, xs, rng=rng, hueco=0.3)
    compara(ys, xs)
    e = [a - b for a, b in zip(ys, modelo.exacta(xs))]
    var = statistics.pvariance(e)
    teo = modelo.base.varianza_teorica(modelo.PODA)
    assert var <= 1.5 * teo, f"varianza {var:.3f} LSB², teoría {teo:.3f}"


@cocotb.test()
async def continua(dut):
    """Fondo de escala: sigue sin desbordar con la poda."""
    await arranca(dut)
    xs = [32767] * 200 + [-32768] * 200
    ys, _, _ = await flujo(dut, xs)
    compara(ys, xs)
