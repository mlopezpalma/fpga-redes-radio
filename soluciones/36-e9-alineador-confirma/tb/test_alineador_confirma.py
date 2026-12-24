"""Banco del alineador con confirmación: contra su modelo y contra un salto de bit aislado."""
import importlib.util
import random
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo

_s = importlib.util.spec_from_file_location("modelo_8b10b", Path(__file__).resolve().parents[3] / "hdl" /
                                            "36a-8b10b" / "modelo.py")
M8 = importlib.util.module_from_spec(_s)
_s.loader.exec_module(M8)


def flujo(rng, n, p_coma):
    pal = [(0xBC, 1)] + [(0xBC, 1) if rng.random() < p_coma else (rng.randrange(256), 0) for _ in range(n - 1)]
    return [s for s, _ in M8.codifica_flujo(pal)]


async def corre(dut, palabras, reloj):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.ent_val.value, dut.ent.value, dut.rst.value = 1, 0, 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    sal = []
    for p in palabras:
        dut.ent.value = p
        await RisingEdge(dut.clk)
        await ReadOnly()
        sal.append((dut.sal.value.to_unsigned(), int(dut.coma.value), int(dut.bloqueado.value),
                    dut.desfase.value.to_unsigned()))
        await Timer(1, unit="ns")
    return sal


def resbala(palabras, k, bits=1):
    """Flujo de bits con «bits» bits perdidos a partir de la palabra k (un deslizamiento del reloj)."""
    b = "".join(f"{p:010b}" for p in palabras)
    b = b[:10 * k] + b[10 * k + bits:]
    return [int(b[i:i + 10], 2) for i in range(0, len(b) - 9, 10)]


@cocotb.test()
async def aleatoria(dut):
    """3000 caracteres, comas al 3 %, con un deslizamiento de 1 bit en medio (semilla 319)."""
    rng = random.Random(319)
    pal = resbala(modelo.desserializa(flujo(rng, 3000, 0.03), 4), 1500)
    sal = await corre(dut, pal, True)
    assert sal == modelo.alinea(pal)
    assert sal[100][3] == 4 and sal[-1][3] != 4   # se ha realineado tras confirmar


@cocotb.test()
async def coma_falsa_aislada(dut):
    """Una sola coma en otro desfase (un error de canal) no mueve el desfase."""
    rng = random.Random(9)
    pal = modelo.desserializa(flujo(rng, 400, 0.0), 2)
    w = (pal[200] << 10) | pal[201]
    w = (w & ~(0x7F << 8)) | (0b0011111 << 8)    # fuerza una coma en el desfase 5
    pal[200], pal[201] = w >> 10, w & 0x3FF
    sal = await corre(dut, pal, True)
    assert sal == modelo.alinea(pal)
    assert {d for _, _, b, d in sal[5:]} == {2}
