"""Banco cocotb de 20a-esclavo-axi: maestro y monitor de maestro_axi.py contra modelo.py.

Cuatro pruebas: ráfagas dirigidas (con la traza del diagrama de tiempos), errores, una prueba
aleatoria con VALID y READY al azar (semilla 2020) y la medida del caudal de las ráfagas.
Cada dato leído se compara bit a bit con el modelo, y el monitor vigila el protocolo.
"""
import json
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge

import modelo as M
from maestro_axi import Maestro, Monitor, ciclo

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "herramientas"))
from traza import Traza  # noqa: E402

NB = 4
REF = M.Memoria()      # la BRAM no se borra con el reset: un solo modelo para todas las pruebas
SENALES = ["awvalid", "awready", "awaddr", "awlen", "awburst", "wvalid", "wready", "wdata",
           "wstrb", "wlast", "bvalid", "bready", "bresp", "arvalid", "arready", "araddr", "arlen",
           "arburst", "rvalid", "rready", "rdata", "rresp", "rlast"]


async def arranca(dut, p=1.0, q=1.0, semilla=20):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    m = Maestro(dut, p, q, semilla)
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    mon = Monitor(dut)
    await RisingEdge(dut.clk)
    return m, mon


def strobes_de(a, longitud, tam, rafaga, rng=None):
    """WSTRB de cada dato: los carriles válidos (eq:carril), o un subconjunto al azar."""
    s = []
    for d in M.direcciones(a, longitud, tam, rafaga):
        v = M.strobe_valido(d, tam, NB)
        s.append(v & rng.randrange(16) if rng else v)
    return s


async def escribe(m, ref, a, longitud, tam, rafaga, datos, strobes=None, ident=1, ultimos=None):
    strobes = strobes or strobes_de(a, longitud, tam, rafaga)
    bid, bresp, ciclos = await m.escribe(ident, a, longitud, tam, rafaga, datos, strobes, ultimos)
    esperado = ref.escribe(a, longitud, tam, rafaga, datos, strobes, ultimos)
    assert (bid, bresp) == (ident, esperado), f"escritura {a:#x}: BID {bid}, BRESP {bresp}"
    return ciclos


async def lee(m, ref, a, longitud, tam, rafaga, ident=2):
    r, ciclos = await m.lee(ident, a, longitud, tam, rafaga)
    esperado = ref.lee(a, longitud, tam, rafaga)
    assert len(r) == len(esperado), f"lectura {a:#x}: {len(r)} datos, se esperaban {len(esperado)}"
    for k, ((rid, dato, resp, ult), (d_e, r_e, u_e)) in enumerate(zip(r, esperado)):
        assert (rid, dato, resp, ult) == (ident, d_e, r_e, u_e), \
            f"lectura {a:#x} dato {k}: {dato:#x},{resp},{ult} != {d_e:#x},{r_e},{u_e}"
    return ciclos


def sin_errores(mon):
    assert not mon.errores, "protocolo: " + "; ".join(mon.errores[:5])


@cocotb.test(timeout_time=2, timeout_unit="ms")
async def rafagas(dut):
    """INCR de 256 que llena la memoria, FIXED, WRAP y transferencias estrechas."""
    m, mon = await arranca(dut)
    ref = REF
    await escribe(m, ref, 0x000, 255, 2, M.INCR, [0x1000_0000 | 4 * k for k in range(256)])
    # traza del diagrama de tiempos: INCR de 4 escrituras y WRAP de 4 lecturas con RREADY al azar
    t = Traza(dut, SENALES, "20a-rafaga")
    captura = cocotb.start_soon(t.captura(30))
    await RisingEdge(dut.clk)
    m.p, m.q = 0.8, 0.7
    await escribe(m, ref, 0x040, 3, 2, M.INCR, [0xA0 + k for k in range(4)])
    await lee(m, ref, 0x048, 3, 2, M.WRAP)
    await captura
    await RisingEdge(dut.clk)          # captura acaba en la fase de solo lectura
    t.guarda()
    m.p, m.q = 1.0, 1.0
    await escribe(m, ref, 0x100, 3, 2, M.FIXED, [0xF0 + k for k in range(4)])
    await lee(m, ref, 0x100, 0, 2, M.INCR)
    await escribe(m, ref, 0x201, 7, 0, M.INCR, [0x11 * (k + 1) << 8 * ((0x201 + k) % 4)
                                                 for k in range(8)])
    await escribe(m, ref, 0x302, 5, 1, M.INCR, [0xBEEF << 16 * (k % 2 ^ 1) for k in range(6)])
    for a, n, tam, raf in [(0x200, 3, 2, M.INCR), (0x300, 3, 2, M.INCR), (0x0F4, 7, 2, M.WRAP),
                           (0x0F8, 15, 0, M.WRAP), (0x0F0, 3, 2, M.FIXED), (0x3FC, 0, 2, M.INCR)]:
        await lee(m, ref, a, n, tam, raf)
    sin_errores(mon)


@cocotb.test(timeout_time=2, timeout_unit="ms")
async def errores(dut):
    """SLVERR fuera de la memoria, con AxBURST reservado, AxSIZE grande y WLAST mal puesto."""
    m, mon = await arranca(dut)
    ref = REF
    await escribe(m, ref, 0x3F0, 7, 2, M.INCR, list(range(8)))        # 4 dentro y 4 fuera
    await lee(m, ref, 0x3F8, 3, 2, M.INCR)
    await lee(m, ref, 0x800, 1, 2, M.INCR)
    await escribe(m, ref, 0x010, 1, 2, 3, [1, 2], [0xF, 0xF])         # ráfaga reservada
    await lee(m, ref, 0x010, 1, 2, 3)
    await escribe(m, ref, 0x020, 0, 3, M.INCR, [5], [0xF])            # 8 bytes en bus de 4
    await lee(m, ref, 0x020, 0, 3, M.INCR)
    await escribe(m, ref, 0x030, 3, 2, M.INCR, [7] * 4, ultimos=[0, 1, 0, 1])   # WLAST pronto
    await lee(m, ref, 0x030, 3, 2, M.INCR)
    sin_errores(mon)


def peticion(rng, mitad):
    """Una ráfaga legal al azar dentro de una mitad de la memoria (o de la zona de error)."""
    while True:
        raf = rng.choice([M.INCR, M.INCR, M.WRAP, M.FIXED])
        tam = rng.choice([0, 1, 2, 2, 2])
        if raf == M.WRAP:
            n = rng.choice([1, 3, 7, 15])
        elif raf == M.FIXED:
            n = rng.randrange(16)
        else:
            n = rng.choice([0, 1, 3, 7, 15, rng.randrange(64)])
        bajo, alto = (0x000, 0x200) if mitad == 0 else (0x200, 0x480)
        a = rng.randrange(bajo, alto)
        if raf == M.WRAP:
            a &= ~((1 << tam) - 1)
        d = M.direcciones(a, n, tam, raf)
        if max(d) < alto and min(d) >= bajo and not M.ilegal(a, n, tam, raf):
            return a, n, tam, raf


@cocotb.test(timeout_time=2, timeout_unit="ms")
async def aleatoria(dut):
    """300 ráfagas al azar con VALID (p = 0,6) y READY (q = 0,5) aleatorios: nada se pierde."""
    m_e, mon = await arranca(dut, p=0.6, q=0.5, semilla=2020)
    m_l = Maestro.__new__(Maestro)                 # otro maestro para el sentido de lectura
    m_l.dut, m_l.p, m_l.q, m_l.rng = dut, 0.6, 0.5, random.Random(2021)
    ref, rng = REF, random.Random(2020)
    n_w = n_r = 0
    for ronda in range(30):
        mitad = ronda % 2                           # se escribe en una mitad y se lee la otra
        escrituras = [peticion(rng, mitad) for _ in range(5)]
        lecturas = [peticion(rng, 1 - mitad) for _ in range(5)]

        async def sentido_e():
            nonlocal n_w
            for k, (a, n, tam, raf) in enumerate(escrituras):
                datos = [rng.randrange(1 << 32) for _ in range(n + 1)]
                await escribe(m_e, ref, a, n, tam, raf, datos,
                              strobes_de(a, n, tam, raf, rng), ident=k % 16)
                n_w += n + 1

        async def sentido_l():
            nonlocal n_r
            for k, (a, n, tam, raf) in enumerate(lecturas):
                await lee(m_l, ref, a, n, tam, raf, ident=(k + 7) % 16)
                n_r += n + 1
        e = cocotb.start_soon(sentido_e())
        lt = cocotb.start_soon(sentido_l())
        await e
        await lt
    for _ in range(3):
        await RisingEdge(dut.clk)
    sin_errores(mon)
    assert mon.cuenta["w"] == n_w and mon.cuenta["r"] == n_r, \
        f"datos W {mon.cuenta['w']} de {n_w}, R {mon.cuenta['r']} de {n_r}"
    assert mon.cuenta["aw"] == mon.cuenta["b"] == 150 and mon.cuenta["ar"] == 150
    dut._log.info(f"aleatoria: {n_w} datos escritos y {n_r} leídos, sin pérdidas ni duplicados")


@cocotb.test(timeout_time=2, timeout_unit="ms")
async def caudal(dut):
    """Ciclos por ráfaga de n datos, seguidas, sin esperas: n + c."""
    m, mon = await arranca(dut)
    ref = REF
    medidas = []
    for n in (1, 2, 4, 8, 16, 32, 64, 128, 256):
        k = 4
        t0 = ciclo()
        for _ in range(k):
            await lee(m, ref, 0, n - 1, 2, M.INCR)
        c_l = (ciclo() - t0) / k
        t0 = ciclo()
        for _ in range(k):
            await escribe(m, ref, 0, n - 1, 2, M.INCR, [n] * n)
        c_e = (ciclo() - t0) / k
        medidas.append({"n": n, "ciclos_lectura": c_l, "ciclos_escritura": c_e})
    sin_errores(mon)
    if os.environ.get("BANCO_SIM", "icarus") == "icarus":
        (REPO / "evidencia" / "trazas" / "20a-caudal.json").write_text(
            json.dumps({"medidas": medidas}, indent=1) + "\n", encoding="utf-8")
    for x in medidas:
        dut._log.info(str(x))
