"""Banco cocotb del modulador OFDM: bit a bit con modelo.py y, además, la física del prefijo cíclico."""
import random
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

NS = modelo.N + modelo.CP     # muestras por símbolo con su prefijo
ND = len(modelo.DATOS)        # datos por símbolo


async def ejecuta(dut, datos, traza=None, ciclos_traza=0):
    """Pone cada dato en el flanco de bajada en que pide = 1 (se lee en la subida) y recoge la salida."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.d.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    if traza:
        cocotb.start_soon(traza.captura(ciclos_traza))
    pend = list(datos) + [0] * (4 * ND)          # relleno: la IFFT necesita seguir avanzando
    n_sal = len(datos) // ND * NS
    re, im, ini = [], [], []
    for _ in range(400 + 2 * n_sal):
        await FallingEdge(dut.clk)
        if int(dut.sal_val.value):
            re.append(dut.sal_re.value.to_signed())
            im.append(dut.sal_im.value.to_signed())
            ini.append(int(dut.sal_ini.value))
        dut.d.value = pend.pop(0) if int(dut.pide.value) else 0
        if len(re) >= n_sal:
            break
    assert len(re) == n_sal, f"solo {len(re)} de {n_sal} muestras"
    return np.array(re), np.array(im), ini


def compara(datos, re, im, ini):
    r_ref, i_ref = modelo.ofdm(datos)
    err = int(np.sum(re != r_ref) + np.sum(im != i_ref))
    assert err == 0, f"{err} componentes distintas del modelo"
    assert ini == [1 if n % NS == 0 else 0 for n in range(len(re))], "sal_ini mal alineada"


@cocotb.test()
async def todo_ceros(dut):
    """Todos los datos a 00: el espectro es constante salvo nulas y pilotos."""
    datos = [0] * (2 * ND)
    compara(datos, *await ejecuta(dut, datos))


@cocotb.test()
async def aleatoria(dut):
    """Veinte símbolos OFDM con datos al azar (semilla 43)."""
    rng = random.Random(43)
    datos = [rng.randrange(4) for _ in range(20 * ND)]
    compara(datos, *await ejecuta(dut, datos))


@cocotb.test()
async def prefijo_y_canal(dut):
    """Física: el prefijo es copia del final, y un canal de 3 trayectos (más corto que el prefijo)
    se deshace con una sola división por subportadora, sin un solo error."""
    rng = random.Random(4343)
    datos = [rng.randrange(4) for _ in range(6 * ND)]
    re, im, ini = await ejecuta(dut, datos)
    x = (re + 1j * im).reshape(-1, NS)
    assert np.all(x[:, :modelo.CP] == x[:, -modelo.CP:]), "el prefijo no es el final del símbolo"
    h = np.array([1.0, 0.0, 0.0, -0.55 + 0.3j, 0.0, 0.0, 0.0, 0.0, 0.0, 0.25j])
    y = np.convolve(x.reshape(-1), h)[:x.size]
    assert modelo.recibe(y, h) == datos, "errores tras el canal multitrayecto"
    sin_ecualizar = modelo.recibe(y)
    assert sum(a != b for a, b in zip(sin_ecualizar, datos)) > len(datos) // 10   # sin ecualizar: muchos errores


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: el primer símbolo y el paso al segundo."""
    t = Traza(dut, ["rst", "pide", "d", "sal_val", "sal_ini", "sal_re:s", "sal_im:s"], "48a-ofdm-arranque")
    rng = random.Random(7)
    datos = [rng.randrange(4) for _ in range(3 * ND)]
    compara(datos, *await ejecuta(dut, datos, traza=t, ciclos_traza=420))
    t.guarda()
