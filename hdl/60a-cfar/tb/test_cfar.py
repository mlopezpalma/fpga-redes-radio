"""Banco cocotb de 60a-cfar: cada decisión y cada máscara, bit a bit con modelo.py, y la Pfa medida."""
import json
import os
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, ReadOnly, RisingEdge

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import TRAZAS, Traza  # noqa: E402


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


async def recoge(dut, dets, mascaras):
    while True:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.det_val.value:
            dets.append((int(dut.det_k.value), int(dut.det.value)))
        if dut.ocu_val.value:
            mascaras.append(int(dut.ocu_mask.value))


async def pasa(dut, espectros, traza=None):
    """Manda cada espectro (un bin por ciclo), espera la máscara y compara con el modelo."""
    dets, mascaras = [], []
    mon = cocotb.start_soon(recoge(dut, dets, mascaras))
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
        det, _ = modelo.cfar(S)
        m = modelo.mascara(det)
        mio = dets[e * len(det):(e + 1) * len(det)]
        assert [k for k, _ in mio] == list(range(modelo.KMIN, modelo.KMAX + 1)), "orden de los bins"
        assert [d for _, d in mio] == det, f"espectro {e}: decisiones distintas del modelo"
        assert mascaras[e] == m, f"espectro {e}: máscara {mascaras[e]:x}, el modelo da {m:x}"
        falsas += sum(det)
    return falsas, len(espectros) * len(det)


@cocotb.test()
async def senales(dut):
    """Ruido y cuatro señales de 2 a 3 bins en los canales 3, 6, 9 y 13, de 3 a 20 dB por bin."""
    await arranca(dut)
    rng = np.random.default_rng(541)
    esp = []
    for _ in range(4):
        S = modelo.espectro_ruido(rng, 1)[0]
        for c, snr in ((3, 3), (6, 6), (9, 10), (13, 20)):
            for d, g in ((-1, 0.5), (0, 1.0), (1, 0.5)):
                S[4 * c + d] += int(modelo.M * 1000 * g * 10 ** (snr / 10))
                S[-(4 * c + d)] = S[4 * c + d]
        esp.append(S)
    await pasa(dut, esp)
    m = modelo.mascara(modelo.cfar(esp[0])[0])
    assert m & (1 << 12) and m & (1 << 8), "no ve las señales de 10 y 20 dB"


@cocotb.test()
async def falsa_alarma(dut):
    """Doscientos espectros de solo ruido (semilla 54): la Pfa por bin medida frente a la teórica."""
    await arranca(dut)
    rng = np.random.default_rng(54)
    esp = modelo.espectro_ruido(rng, 200)
    falsas, n = await pasa(dut, esp)
    teo = modelo.pfa(modelo.TQ / (1 << modelo.FT))
    dut._log.info(f"Pfa medida {falsas}/{n} = {falsas / n:.2e}; teórica {teo:.2e}")
    assert falsas / n < 5 * teo, "demasiadas falsas alarmas"
    if os.environ.get("BANCO_SIM") == "icarus":
        TRAZAS.mkdir(parents=True, exist_ok=True)
        (TRAZAS / "60a-cfar-pfa.json").write_text(json.dumps({"falsas": falsas, "ensayos": n, "teorica": teo}))


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: el final de un espectro y el comienzo del barrido."""
    await arranca(dut)
    rng = np.random.default_rng(542)
    S = modelo.espectro_ruido(rng, 1)[0]
    S[4] += 300000
    t = Traza(dut, ["ent_val", "ent_k", "ocupado", "det_val", "det_k", "det"], "60a-cfar-arranque")
    async def tarde():
        await ClockCycles(dut.clk, 112)
        await t.captura(72)
    cocotb.start_soon(tarde())
    await pasa(dut, [S])
    t.guarda()
