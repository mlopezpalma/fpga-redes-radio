"""Banco de la solución 54.9 (SO-CFAR): decisiones y máscaras bit a bit, y la Pfa con ruido."""
import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.ent_val.value = 0
    dut.ent_k.value = 0
    dut.ent_pot.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0


async def pasa(dut, espectros):
    dets, mascaras = [], []

    async def recoge():
        while True:
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.det_val.value:
                dets.append(int(dut.det.value))
            if dut.ocu_val.value:
                mascaras.append(int(dut.ocu_mask.value))
    mon = cocotb.start_soon(recoge())
    for e, S in enumerate(espectros):
        for k, v in enumerate(S):
            dut.ent_val.value = 1
            dut.ent_k.value = k
            dut.ent_pot.value = int(v)
            await FallingEdge(dut.clk)
        dut.ent_val.value = 0
        while len(mascaras) <= e:
            await FallingEdge(dut.clk)
    mon.cancel()
    falsas = 0
    for e, S in enumerate(espectros):
        det = modelo.cfar_so(S)
        assert dets[e * len(det):(e + 1) * len(det)] == det, f"espectro {e}: decisiones"
        assert mascaras[e] == modelo.mascara(det), f"espectro {e}: máscara"
        falsas += sum(det)
    return falsas, len(espectros) * len(det)


@cocotb.test()
async def vecinas(dut):
    """Dos señales a 4 bins (canales 8 y 9), la segunda 10 dB más débil: el SO-CFAR ve las dos."""
    await arranca(dut)
    rng = np.random.default_rng(549)
    esp = []
    for _ in range(4):
        S = modelo.espectro_ruido(rng, 1)[0]
        for k, snr in ((32, 20), (36, 8)):
            S[k] += int(8000 * 10 ** (snr / 10))
            S[-k] = S[k]
        esp.append(S)
    await pasa(dut, esp)
    m = modelo.mascara(modelo.cfar_so(esp[0]))
    assert (m >> 7) & 1 and (m >> 8) & 1, f"máscara {m:x}"


@cocotb.test()
async def ruido(dut):
    """Doscientos espectros de ruido (semilla 54): la Pfa sube frente a la del CA-CFAR."""
    await arranca(dut)
    falsas, n = await pasa(dut, modelo.espectro_ruido(np.random.default_rng(54), 200))
    dut._log.info(f"Pfa SO-CFAR medida {falsas}/{n} = {falsas / n:.2e}")
