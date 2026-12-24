"""Banco cocotb del alineador de comas: compara cada salida con el modelo y comprueba la alineación."""
import importlib.util
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

_spec = importlib.util.spec_from_file_location(
    "modelo_8b10b", Path(__file__).resolve().parents[2] / "36a-8b10b" / "modelo.py")
M8 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M8)
K285 = 0xBC


def flujo(rng, n, p_coma=0.02):
    """Símbolos 8b/10b de n caracteres: una coma K.28.5 delante y luego datos con comas al azar."""
    pal = [(K285, 1)] + [(K285, 1) if rng.random() < p_coma else (rng.randrange(256), 0) for _ in range(n - 1)]
    return pal, [s for s, _ in M8.codifica_flujo(pal)]


async def arranca(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.ent.value = 0
    dut.ent_val.value = 1
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def corre(dut, palabras, reloj=True, rng=None, huecos=0.0):
    """Aplica una palabra por ciclo (con ciclos sin palabra al azar si huecos > 0) y lee la salida registrada
    justo después del flanco de cada palabra."""
    await arranca(dut, reloj)
    sal = []
    for p in palabras:
        while rng is not None and rng.random() < huecos:
            dut.ent_val.value, dut.ent.value = 0, rng.randrange(1024)   # basura que no debe entrar
            await RisingEdge(dut.clk)
        dut.ent.value, dut.ent_val.value = p, 1
        await RisingEdge(dut.clk)
        await ReadOnly()
        sal.append((dut.sal.value.to_unsigned(), int(dut.coma.value), int(dut.bloqueado.value),
                    dut.desfase.value.to_unsigned()))
        await Timer(1, unit="ns")   # sale de la fase de solo lectura
    return sal


@cocotb.test()
async def cada_desfase(dut):
    """Los diez desfases: tras la primera coma, la salida son los símbolos del emisor."""
    rng = random.Random(31)
    for c in range(10):
        pal, sim = flujo(rng, 200)
        palabras = modelo.desserializa(sim, c)
        sal = await corre(dut, palabras, reloj=(c == 0))
        assert sal == modelo.alinea(palabras), f"desfase {c}: distinto del modelo"
        # el símbolo j del emisor sale tras la palabra j + 1, y el desfase es el corrimiento
        salidas = [s for s, _, _, _ in sal]
        assert salidas[1:151] == sim[:150], f"corrimiento {c}: mal alineado"
        assert sal[-1][2:] == (1, c)


@cocotb.test()
async def aleatoria(dut):
    """3000 caracteres con desfase al azar, comas al 2 % y un 20 % de ciclos sin palabra (semilla 3131),
    contra el modelo bit a bit."""
    rng = random.Random(3131)
    pal, sim = flujo(rng, 3000)
    palabras = modelo.desserializa(sim, rng.randrange(10))
    sal = await corre(dut, palabras, rng=rng, huecos=0.2)
    assert sal == modelo.alinea(palabras)


@cocotb.test()
async def sin_comas_falsas(dut):
    """Tras alinearse, 5000 datos al azar no producen ninguna coma ni mueven el desfase."""
    rng = random.Random(77)
    pal, sim = flujo(rng, 5000, p_coma=0.0)
    palabras = modelo.desserializa(sim, 3)
    sal = await corre(dut, palabras)
    assert sum(c for _, c, _, _ in sal) == 1, "comas falsas en los datos"
    assert len({d for _, _, b, d in sal if b}) == 1


@cocotb.test()
async def traza(dut):
    """Traza: desfase de 3 bits, coma y alineación."""
    t = Traza(dut, ["rst", "ent_val", "ent", "coma", "bloqueado", "desfase", "sal"], "36b-alineador")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(22))
    pal = [(0x4A, 0), (0x13, 0), (K285, 1), (0x4A, 0), (0x55, 0), (0xF0, 0), (0x00, 0), (0x7E, 0)]
    sim = [s for s, _ in M8.codifica_flujo(pal)]
    palabras = modelo.desserializa(sim, 3)
    await arranca(dut, reloj=False)
    for p in palabras:   # una palabra cada dos ciclos, para que el diagrama se lea
        dut.ent.value, dut.ent_val.value = p, 1
        await RisingEdge(dut.clk)
        dut.ent_val.value = 0
        await RisingEdge(dut.clk)
    await captura
    t.guarda()
