"""Banco de la solución 23.10: los contadores de rendimiento frente a las órdenes que ve el modelo."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.triggers import RisingEdge

sys.path.append(str(Path(__file__).resolve().parents[3] / "hdl" / "24a-sdram" / "tb"))
import modelo  # noqa: E402
from banco_sdram import Banco, guarda  # noqa: E402

RES = {}


async def contadores(dut, b):
    await b.vacia()
    for _ in range(4):
        await RisingEdge(dut.clk)
    e = modelo.contadores_esperados(b.sd)
    got = {k: int(getattr(dut, k).value) for k in ("n_acierto", "n_cerrado", "n_conflicto")}
    total = sum(got.values())
    assert got["n_conflicto"] == e["pre"], f"conflictos {got['n_conflicto']} != PRE de un banco {e['pre']}"
    assert total == e["col"], f"peticiones contadas {total} != READ + WRITE {e['col']}"
    extra = e["act"] - got["n_cerrado"] - got["n_conflicto"]
    assert 0 <= extra <= e["ref"], f"{extra} ACT de más con {e['ref']} refrescos"
    return dict(got, h=got["n_acierto"] / total, ciclos_marcha=int(dut.n_ciclos.value))


@cocotb.test()
async def secuencial(dut):
    """4096 lecturas consecutivas: h ≈ 255/256."""
    b = Banco(dut)
    await b.arranca()
    r = await b.caudal(range(4096))
    r.update(await contadores(dut, b))
    RES["secuencial"] = r
    dut._log.info(f"secuencial: {r}")


@cocotb.test()
async def aleatoria(dut):
    """3000 accesos al azar (semilla 23) con un 30 % de direcciones repetidas y 2000 lecturas al azar."""
    b = Banco(dut, semilla=23)
    await b.arranca()
    rng = random.Random(23)
    calientes = [rng.randrange(1 << 21) for _ in range(8)]
    for _ in range(3000):
        a = rng.choice(calientes) if rng.random() < 0.3 else rng.randrange(1 << 21)
        if rng.random() < 0.5:
            await b.pide(1, a, rng.getrandbits(32), rng.choice([0, 0, rng.randrange(16)]))
        else:
            await b.pide(0, a)
    RES["mezcla"] = await contadores(dut, b)
    r = await b.caudal([rng.randrange(1 << 21) for _ in range(2000)])
    b.sd.fin(b.ciclo)
    b.comprueba()
    r.update(await contadores(dut, b))
    RES["aleatoria"] = r
    dut._log.info(f"aleatoria: {r}")
    guarda("24-e10-medidas", RES)
