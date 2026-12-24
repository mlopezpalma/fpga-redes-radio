"""Banco cocotb de la FIFO asíncrona: dos relojes que nunca coinciden; el modelo, que recibe los instantes de cada
flanco y las entradas aplicadas, predice llena, vacia, valido y dout bit a bit."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge, Timer
from cocotb.utils import get_sim_time

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
import modelo  # noqa: E402
from traza import Traza  # noqa: E402

AW = 4


async def dominio(clk, rst, n, poner, leer, eventos, salidas, etiqueta):
    """n flancos útiles de un dominio: entradas tras el flanco de bajada, salidas leídas a mitad de ciclo."""
    for k in range(n + 4):
        rst.value = int(k < 4)
        ent = poner(k)
        await RisingEdge(clk)
        t = get_sim_time("ps")
        eventos.append((t, etiqueta, int(k < 4), *ent))
        await FallingEdge(clk)
        if k >= 4:
            salidas.append((t, etiqueta, *leer()))


async def compara(dut, tw, tr, n_w, n_r, p_esc, p_lee, semilla):
    """Relojes de tw y tr ps; probabilidad de pedir escritura p_esc y lectura p_lee en cada ciclo."""
    rng = random.Random(semilla)
    dut.esc.value, dut.lee.value, dut.din.value = 0, 0, 0
    cocotb.start_soon(Clock(dut.wclk, tw, unit="ps").start())
    await Timer(3333, unit="ps")     # desfase que no es múltiplo de 1 ns: los flancos nunca coinciden
    cocotb.start_soon(Clock(dut.rclk, tr, unit="ps").start())
    ev, sal = [], []

    def pon_w(k):
        esc, din = int(rng.random() < p_esc), rng.randrange(1 << 8)
        dut.esc.value, dut.din.value = esc, din
        return esc, din

    def pon_r(k):
        lee = int(rng.random() < p_lee)
        dut.lee.value = lee
        return (lee,)

    def lee_w():
        return (int(dut.llena.value),)

    def lee_r():
        v = int(dut.valido.value)
        return (int(dut.dout.value) if v else None, v, int(dut.vacia.value))

    w = cocotb.start_soon(dominio(dut.wclk, dut.wrst, n_w, pon_w, lee_w, ev, sal, "w"))
    r = cocotb.start_soon(dominio(dut.rclk, dut.rrst, n_r, pon_r, lee_r, ev, sal, "r"))
    await w
    await r
    # el modelo recibe todos los flancos, también los de reset, y predice las salidas tras cada uno
    ref = {(s[0], s[1]): s for s in modelo.reproduce(ev, AW)}
    # cuando un dominio deja de registrar flancos, su reloj sigue: se compara hasta el primero que acaba
    t_fin = min(max(e[0] for e in ev if e[1] == d) for d in "wr")
    sal = [s for s in sal if s[0] <= t_fin]
    errores = [(s, ref[(s[0], s[1])]) for s in sal if s != ref[(s[0], s[1])]]
    leidas = sum(1 for s in sal if s[1] == "r" and s[3])
    llenas = sum(1 for s in sal if s[1] == "w" and s[2])
    vacias = sum(1 for s in sal if s[1] == "r" and s[4])
    assert not errores, f"{len(errores)} flancos distintos del modelo, el primero {errores[0]}"
    dut._log.info(f"{leidas} palabras leídas; {llenas} flancos con llena y {vacias} con vacia")
    return leidas, llenas, vacias


@cocotb.test()
async def escritor_rapido(dut):
    """wclk de 100 MHz y rclk de 76,9 MHz: la FIFO se llena y el escritor espera."""
    leidas, llenas, _ = await compara(dut, 10000, 13000, 3000, 2300, 0.9, 0.95, semilla=51)
    assert leidas > 1500 and llenas > 100


@cocotb.test()
async def lector_rapido(dut):
    """wclk de 76,9 MHz y rclk de 100 MHz: la FIFO se vacía y el lector espera."""
    leidas, _, vacias = await compara(dut, 13000, 10000, 2300, 3000, 0.95, 0.9, semilla=52)
    assert leidas > 1500 and vacias > 100


@cocotb.test()
async def relojes_lejanos(dut):
    """rclk cuatro veces más lento (ratio 4,3): ráfagas aleatorias contra un lector lento."""
    leidas, llenas, _ = await compara(dut, 7000, 30000, 4000, 900, 0.5, 0.8, semilla=53)
    assert leidas > 500 and llenas > 100


@cocotb.test()
async def traza(dut):
    """Traza para el diagrama de tiempos: muestras cada 0,5 ns de los dos dominios."""
    t = Traza(dut, ["wclk", "rclk", "esc", "din", "llena", "lee", "vacia", "valido", "dout"],
              "05c-fifo-asincrona", reloj="wclk")
    dut.esc.value, dut.lee.value, dut.din.value = 0, 0, 0
    cocotb.start_soon(Clock(dut.wclk, 10000, unit="ps").start())
    await Timer(3333, unit="ps")
    cocotb.start_soon(Clock(dut.rclk, 13000, unit="ps").start())

    async def muestras():
        for _ in range(400):
            await Timer(500, unit="ps")
            t.muestra()

    m = cocotb.start_soon(muestras())

    async def escritor():
        dut.wrst.value = 1
        for _ in range(2):
            await RisingEdge(dut.wclk)
        dut.wrst.value = 0
        for k in range(6):
            await FallingEdge(dut.wclk)
            dut.esc.value, dut.din.value = 1, 0xA1 + k
        await FallingEdge(dut.wclk)
        dut.esc.value = 0

    async def lector():
        dut.rrst.value = 1
        for _ in range(2):
            await RisingEdge(dut.rclk)
        dut.rrst.value = 0
        for _ in range(3):
            await FallingEdge(dut.rclk)
        dut.lee.value = 1

    w, r = cocotb.start_soon(escritor()), cocotb.start_soon(lector())
    await w
    await r
    await m
    t.guarda()
