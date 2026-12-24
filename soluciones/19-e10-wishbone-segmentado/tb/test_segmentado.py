"""Banco del ejercicio 19.10: un maestro Wishbone segmentado manda una petición por ciclo."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

import modelo


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    for s in ("wb_cyc_i", "wb_stb_i", "wb_we_i", "wb_adr_i", "wb_sel_i", "wb_dat_i"):
        getattr(dut, s).value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)


async def rafaga(dut, peticiones):
    """Manda (adr, we, dato) seguidas, respetando STALL; devuelve lecturas y ciclos."""
    leidas, pendientes, ciclos, i = [], 0, 0, 0
    dut.wb_cyc_i.value = 1
    while i < len(peticiones) or pendientes:
        if i < len(peticiones):
            adr, we, dato = peticiones[i]
            dut.wb_stb_i.value, dut.wb_we_i.value = 1, we
            dut.wb_adr_i.value, dut.wb_dat_i.value, dut.wb_sel_i.value = adr, dato, 0xF
        else:
            dut.wb_stb_i.value = 0
        await Timer(1, unit="ns")                 # STALL ya refleja la petición
        aceptada = i < len(peticiones) and not int(dut.wb_stall_o.value)
        await RisingEdge(dut.clk)
        ciclos += 1
        await ReadOnly()
        if int(dut.wb_ack_o.value):
            pendientes -= 1
            v = dut.wb_dat_o.value
            leidas.append(v.to_unsigned() if v.is_resolvable else None)
        await Timer(1, unit="ns")
        if aceptada:
            i += 1
            pendientes += 1
        assert ciclos < 10 * len(peticiones) + 10
    dut.wb_cyc_i.value = dut.wb_stb_i.value = 0
    return leidas, ciclos


@cocotb.test()
async def una_por_ciclo(dut):
    """64 escrituras A, B seguidas: una por flanco de reloj, sin ningún STALL."""
    await arranca(dut)
    rng = random.Random(1919)
    x = [rng.randrange(-128, 128) for _ in range(128)]
    w = [rng.randrange(-128, 128) for _ in range(128)]
    pet = []
    for a, b in zip(modelo.empaqueta(x), modelo.empaqueta(w)):
        pet += [(2, 1, a), (3, 1, b)]
    _, ciclos = await rafaga(dut, pet)
    # el ack de cada petición sale en el flanco que la acepta: n flancos en total
    assert ciclos == len(pet), f"{ciclos} flancos para {len(pet)} escrituras"
    leidas, _ = await rafaga(dut, [(4, 0, 0)])
    assert modelo.con_signo(leidas[0]) == modelo.producto_escalar(x, w)


@cocotb.test()
async def aleatoria(dut):
    """Ráfagas al azar (semilla 19), con lecturas tras escribir B: STALL debe evitarlas."""
    await arranca(dut)
    ref = modelo.Acelerador()
    rng = random.Random(19)
    for _ in range(200):
        pet = []
        for _ in range(rng.randrange(1, 12)):
            adr = rng.choice([2, 3, 3, 4, 5, 6, 7, 0, 1])
            we = 0 if adr in (0, 4, 5, 7) else rng.randrange(2)
            dato = rng.getrandbits(32) if adr != 1 else int(rng.random() < 0.1)
            pet.append((adr, we, dato))
        leidas, _ = await rafaga(dut, pet)
        esperadas = []
        for adr, we, dato in pet:
            if we:
                ref.escribe(adr, dato)
            esperadas.append(ref.lee(adr) if not we else None)
        for v, e in zip(leidas, esperadas):
            if e is not None:
                assert v == e, f"{v:#x} != {e:#x}"
