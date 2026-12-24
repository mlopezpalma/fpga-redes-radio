"""Banco cocotb de 49a-lvds-iq: compara cada ciclo con el modelo y comprueba que salen las muestras enviadas."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

SALIDAS = ("i0", "q0", "i1", "q1", "val", "err", "eng")


def lee(dut):
    v = []
    for n in SALIDAS:
        x = getattr(dut, n).value
        v.append(x.to_signed() if n[0] in "iq" else int(x))
    return tuple(v)


async def ejecuta(dut, entradas, modo2r, reloj=True):
    """Aplica el reset y las entradas ciclo a ciclo; devuelve las salidas del diseño y las del modelo."""
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 4, unit="ns").start())
    ref = modelo.LvdsIQ()
    dut.modo2r.value = modo2r
    reset = [(0, 0, 0, 0)] * 3
    hw, sw = [], []
    for k, e in enumerate(reset + entradas + [(0, 0, 0, 0)] * 6):
        dut.rst.value = int(k < len(reset))
        dut.d_r.value, dut.d_f.value, dut.fr_r.value, dut.fr_f.value = e
        await RisingEdge(dut.clk)
        await ReadOnly()
        hw.append(lee(dut) if k else None)   # el primer flanco puede llegar antes que el reset
        sw.append(ref.paso(e, modo2r, rst=int(k < len(reset))))
        await Timer(1, unit="ns")   # sale de la fase de solo lectura
    distintos = [k for k, (h, s) in enumerate(zip(hw, sw)) if k and h != s]
    assert not distintos, f"{len(distintos)} ciclos distintos del modelo; primero {distintos[0]}: " \
                          f"{hw[distintos[0]]} frente a {sw[distintos[0]]}"
    return hw[1: len(reset) + len(entradas) + modelo.LATENCIA - 1]   # después el bus se para: la trama falla


def recibidas(hw, modo2r):
    return [h[:4] if modo2r else h[:2] + (0, 0) for h in hw if h[4]]


async def dirigida(dut, modo2r, desfase, reloj=True):
    ms = modelo.muestras_al_azar(200, semilla=440 + 2 * modo2r + desfase)
    if not modo2r:
        ms = [(i, q, 0, 0) for i, q, _, _ in ms]
    hw = await ejecuta(dut, modelo.bus(ms, modo2r, desfase=desfase, relleno=4), modo2r, reloj)
    rec = recibidas(hw, modo2r)
    # la física: tras engancharse, salen exactamente las muestras enviadas, en orden y sin errores
    assert len(rec) >= len(ms) - 2, f"solo {len(rec)} muestras de {len(ms)}"
    assert rec == ms[len(ms) - len(rec):], "las muestras no son las enviadas"
    assert not any(h[5] for h in hw), "error de trama en un bus correcto"


@cocotb.test()
async def r1_en_fase(dut):
    await dirigida(dut, 0, 0)


@cocotb.test()
async def r1_medio_ciclo(dut):
    await dirigida(dut, 0, 1)


@cocotb.test()
async def r2_en_fase(dut):
    await dirigida(dut, 1, 0)


@cocotb.test()
async def r2_medio_ciclo(dut):
    await dirigida(dut, 1, 1)


@cocotb.test()
async def aleatoria(dut):
    """Diez tramos al azar (semilla 44): modo, desfase, relleno y bits de trama corrompidos."""
    rng = random.Random(44)
    for t in range(10):
        modo2r = rng.randrange(2)
        ms = modelo.muestras_al_azar(rng.randrange(20, 120), semilla=rng.randrange(1 << 30))
        ent = modelo.bus(ms, modo2r, desfase=rng.randrange(2), relleno=rng.randrange(6))
        for _ in range(rng.randrange(4)):      # fallos: un bit de trama invertido
            k = rng.randrange(len(ent))
            d_r, d_f, fr_r, fr_f = ent[k]
            ent[k] = (d_r, d_f, fr_r ^ rng.randrange(2), fr_f ^ 1)
        await ejecuta(dut, ent, modo2r, reloj=(t == 0))


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: 1R1T con la trama medio ciclo desplazada."""
    t = Traza(dut, ["rst", "fr_r", "fr_f", "d_r", "d_f", "fase", "eng", "val", "i0:s", "q0:s"],
              "49a-lvds-iq-arranque")
    cocotb.start_soon(Clock(dut.clk, 4, unit="ns").start())
    captura = cocotb.start_soon(t.captura(30))
    ms = [(100 * k - 700, 1500 - 300 * k, 0, 0) for k in range(10)]
    await ejecuta(dut, modelo.bus(ms, 0, desfase=1, relleno=2), 0, reloj=False)
    await captura
    t.guarda()
