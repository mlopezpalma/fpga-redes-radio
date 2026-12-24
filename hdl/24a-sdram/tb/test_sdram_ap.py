"""Banco cocotb de 24a-sdram con autoprecarga (ABIERTA = 0): datos contra la referencia y tiempos contra modelo.Sdram."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.triggers import RisingEdge

import modelo
from banco_sdram import Banco, guarda

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

SENALES = ["rst", "pet_val", "pet_listo", "pet_dir", "sd_ras_n", "sd_cas_n", "sd_we_n", "sd_ba", "sd_a",
           "lec_val", "lec_dato"]
P = modelo.PARAMETROS_100


@cocotb.test()
async def modelo_detecta(dut):
    """El modelo de la memoria rechaza cada violación de tiempos y acepta la secuencia correcta."""
    casos = modelo.autoprueba()
    assert casos.pop("correcta") is False, "el modelo rechaza una secuencia correcta"
    sin = [k for k, v in casos.items() if not v]
    assert not sin, f"el modelo no detecta: {sin}"


@cocotb.test()
async def inicializacion(dut):
    """200 µs de espera, PRECHARGE de todos, dos AUTO REFRESH y el registro de modo, con traza."""
    b = Banco(dut)
    t = Traza(dut, SENALES, "24a-sdram-inicio-ap")

    async def ventana():
        for _ in range(P["tINIT"] - 4):
            await RisingEdge(dut.clk)
        await t.captura(36)
        t.guarda()
    v = cocotb.start_soon(ventana())
    await b.arranca()
    await v
    ordenes = [o for _, o, _, _ in b.sd.historial]
    assert ordenes[:4] == ["PRE", "REF", "REF", "MRS"], ordenes[:4]
    assert b.sd.historial[0][0] >= P["tINIT"]
    assert b.sd.mrs == P["CL"] << 4


@cocotb.test()
async def dirigida(dut):
    """Misma fila, otra fila del mismo banco, otro banco y escrituras con máscara de bytes."""
    b = Banco(dut)
    t = Traza(dut, SENALES, "24a-sdram-filas-ap")
    await b.arranca()
    cap = cocotb.start_soon(t.captura(48))
    d = modelo.dir_palabra
    await b.pide(1, d(5, 0, 0), 0x11111111)
    await b.pide(1, d(5, 0, 1), 0x22222222)
    await b.pide(0, d(5, 0, 0))                 # acierto de fila
    await b.pide(0, d(5, 0, 1))
    await b.pide(0, d(9, 0, 0))                 # otra fila del banco 0: PRE, ACT
    await b.pide(0, d(5, 1, 3))                 # otro banco: solo ACT
    await b.pide(0, d(5, 0, 1))                 # vuelve a la fila 5 del banco 0
    await cap
    t.guarda()
    await RisingEdge(dut.clk)
    await b.pide(1, d(7, 3, 255), 0xAABBCCDD, mas=0b0101)   # solo los bytes 1 y 3
    await b.pide(0, d(7, 3, 255))
    await b.pide(1, d(2047, 2, 128), 0xFFFFFFFF)
    await b.pide(0, d(2047, 2, 128))
    await b.vacia()


@cocotb.test()
async def secuencial(dut):
    """4096 lecturas consecutivas (16 filas): caudal medido y refrescos dentro de la ráfaga."""
    b = Banco(dut)
    await b.arranca()
    r = await b.caudal(range(4096))
    b.sd.fin(b.ciclo)
    b.comprueba()
    dut._log.info(f"secuencial: {r}")
    guarda("24-caudal-secuencial-ap", r)


@cocotb.test()
async def aleatoria(dut):
    """3000 lecturas y escrituras al azar (semilla 23) con huecos, y 2000 lecturas al azar seguidas."""
    b = Banco(dut, semilla=23)
    await b.arranca()
    rng = random.Random(23)
    calientes = [rng.randrange(1 << 21) for _ in range(8)]   # localidad: unas pocas direcciones repetidas
    for _ in range(3000):
        a = rng.choice(calientes) if rng.random() < 0.3 else rng.randrange(1 << 21)
        if rng.random() < 0.5:
            await b.pide(1, a, rng.getrandbits(32), rng.choice([0, 0, 0, rng.randrange(16)]))
        else:
            await b.pide(0, a)
        for _ in range(rng.choice([0, 0, 0, 1, 3])):
            await RisingEdge(dut.clk)
    await b.vacia()
    r = await b.caudal([rng.randrange(1 << 21) for _ in range(2000)])
    b.sd.fin(b.ciclo)
    b.comprueba()
    r["ordenes"] = b.sd.cuenta
    dut._log.info(f"aleatoria: {r}")
    guarda("24-caudal-aleatorio-ap", r)
