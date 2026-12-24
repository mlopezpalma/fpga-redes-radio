"""Banco cocotb del 8b/10b: codificador y decodificador contra el modelo, bit a bit."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

K_VALIDOS = [28 | y << 5 for y in range(8)] + [x | 7 << 5 for x in modelo.K_X7]


async def arranca(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.ent_val.value = 0
    dut.ent_k.value = 0
    dut.ent_dato.value = 0
    dut.dec_ent_val.value = 0
    dut.dec_ent.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def codifica(dut, palabras, huecos=0.0, rng=None):
    """Envía (byte, k) con ciclos vacíos al azar; devuelve los símbolos que salen."""
    sal = []

    async def recoge():
        while True:
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.cod_val.value == 1:
                sal.append((dut.cod.value.to_unsigned(), int(dut.cod_rd.value)))

    tarea = cocotb.start_soon(recoge())
    for b, k in palabras:
        while rng is not None and rng.random() < huecos:
            dut.ent_val.value = 0
            await RisingEdge(dut.clk)
        dut.ent_val.value, dut.ent_k.value, dut.ent_dato.value = 1, k, b
        await RisingEdge(dut.clk)
    dut.ent_val.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    tarea.cancel()
    return sal


async def decodifica(dut, simbolos):
    sal = []

    async def recoge():
        while True:
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.dec_val.value == 1:
                sal.append((dut.dec_dato.value.to_unsigned(), int(dut.dec_k.value),
                            int(dut.err_cod.value), int(dut.err_disp.value)))

    tarea = cocotb.start_soon(recoge())
    for s in simbolos:
        dut.dec_ent_val.value, dut.dec_ent.value = 1, s
        await RisingEdge(dut.clk)
    dut.dec_ent_val.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    tarea.cancel()
    return sal


def compara_dec(sal, ref):
    """Si hay error de código, el byte y k no importan."""
    assert len(sal) == len(ref), f"{len(sal)} salidas, {len(ref)} esperadas"
    for i, (a, b) in enumerate(zip(sal, ref)):
        if b[2]:
            assert a[2] == 1, f"símbolo {i}: no marca el error de código"
        else:
            assert a == b, f"símbolo {i}: {a} en vez de {b}"


@cocotb.test()
async def todos_los_caracteres(dut):
    """Los 256 datos y los 12 K, cada uno desde RD− y desde RD+ (se repite cada uno dos veces)."""
    await arranca(dut)
    palabras = []
    for b in range(256):
        palabras += [(b, 0), (b, 0)]
    for b in K_VALIDOS:
        palabras += [(b, 1), (b, 1)]
    sal = await codifica(dut, palabras)
    assert sal == modelo.codifica_flujo(palabras)


@cocotb.test()
async def decodifica_los_1024(dut):
    """Los 1024 símbolos posibles, dos veces: la tabla entera y el error de disparidad."""
    await arranca(dut)
    simbolos = list(range(1024)) * 2
    sal = await decodifica(dut, simbolos)
    compara_dec(sal, modelo.decodifica_flujo(simbolos))


@cocotb.test()
async def ida_y_vuelta(dut):
    """Flujo aleatorio (semilla 31) con un 5 % de K y huecos: lo codificado se decodifica sin error."""
    await arranca(dut)
    rng = random.Random(31)
    palabras = [(rng.choice(K_VALIDOS), 1) if rng.random() < 0.05 else (rng.randrange(256), 0)
                for _ in range(3000)]
    sal = await codifica(dut, palabras, huecos=0.2, rng=rng)
    ref = modelo.codifica_flujo(palabras)
    assert sal == ref, "el codificador no coincide con el modelo"
    dec = await decodifica(dut, [s for s, _ in sal])
    assert dec == [(b, k, 0, 0) for b, k in palabras]


@cocotb.test()
async def errores_de_canal(dut):
    """Se invierte un bit al azar en un 2 % de los símbolos: el decodificador marca lo que dice el modelo."""
    await arranca(dut)
    rng = random.Random(310)
    palabras = [(rng.randrange(256), 0) for _ in range(4000)]
    sim = [s for s, _ in modelo.codifica_flujo(palabras)]
    sim = [s ^ (1 << rng.randrange(10)) if rng.random() < 0.02 else s for s in sim]
    sal = await decodifica(dut, sim)
    ref = modelo.decodifica_flujo(sim)
    compara_dec(sal, ref)
    assert sum(r[2] or r[3] for r in ref) > 0


@cocotb.test()
async def traza(dut):
    """Traza para el diagrama de tiempos: K.28.5 y unos datos, un carácter cada dos ciclos; el decodificador
    recibe lo que salió del codificador."""
    t = Traza(dut, ["rst", "ent_val", "ent_k", "ent_dato", "cod_val", "cod", "cod_rd",
                    "dec_val", "dec_dato", "dec_k", "err_cod"], "36a-8b10b")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(18))
    await arranca(dut, reloj=False)
    palabras = [(0xBC, 1), (0x4A, 0), (0x00, 0), (0xFF, 0), (0x07, 0)]
    ref = modelo.codifica_flujo(palabras)
    for i in range(len(palabras) + 1):
        if i < len(palabras):
            dut.ent_val.value, dut.ent_k.value, dut.ent_dato.value = 1, palabras[i][1], palabras[i][0]
        if i >= 1:
            dut.dec_ent_val.value, dut.dec_ent.value = 1, ref[i - 1][0]
        await RisingEdge(dut.clk)
        dut.ent_val.value = 0
        dut.dec_ent_val.value = 0
        await RisingEdge(dut.clk)
    await captura
    t.guarda()
