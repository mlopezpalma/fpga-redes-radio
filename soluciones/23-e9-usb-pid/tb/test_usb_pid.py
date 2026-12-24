"""Ejercicio 22.9: PID correctos y PID con un bit cambiado (con el CRC recalculado, para que solo los delate
la comprobación del PID). rx_pid_ok debe coincidir con la regla del modelo en 200 paquetes al azar."""
import importlib.util
import random
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, RisingEdge, Timer

_spec = importlib.util.spec_from_file_location(
    "modelo22a", Path(__file__).resolve().parents[3] / "hdl" / "23a-usb-linea" / "modelo.py")
M = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M)
PER = 20834


def pid_bueno(p):
    return (p >> 4) == (~p & 0xF)


async def conduce(dut, est, eps):
    t, hecho = 0.0, 0
    for e in est:
        dut.dp_i.value, dut.dn_i.value = M.NIVELES[e]
        t += 4 * PER * (1 + eps)
        paso = round(t) - hecho
        hecho += paso
        await Timer(paso, unit="ps")
    dut.dp_i.value, dut.dn_i.value = 1, 0


@cocotb.test()
async def pid(dut):
    cocotb.start_soon(Clock(dut.clk, PER, unit="ps").start())
    dut.rst.value, dut.dp_i.value, dut.dn_i.value = 1, 1, 0
    await ClockCycles(dut.clk, 4)
    dut.rst.value = 0
    rng = random.Random(9)
    for _ in range(200):
        carga = [rng.randrange(256) for _ in range(rng.randint(0, 8))]
        p = M.datos_con_crc(rng.choice(["DATA0", "DATA1"]), carga)
        if rng.random() < 0.5:
            p[0] ^= 1 << rng.randrange(8)
        fin = []

        async def mira():
            while True:
                await RisingEdge(dut.clk)
                if int(dut.rx_fin.value):
                    fin.append((None, int(dut.rx_crc16_ok.value)))
                    return
        tarea = cocotb.start_soon(mira())
        await Timer(rng.randrange(PER), unit="ps")
        await conduce(dut, [M.J] * 3 + M.paquete(p) + [M.J] * 3, rng.uniform(-0.0025, 0.0025))
        await ClockCycles(dut.clk, 8)
        await tarea
        await RisingEdge(dut.clk)      # rx_pid_ok se registra con rx_fin: se lee un ciclo después
        assert int(dut.rx_pid_ok.value) == int(pid_bueno(p[0])), (hex(p[0]), fin)
        assert fin[0][1] == 1
