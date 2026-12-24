"""Banco cocotb de 57a: el RTL que generan hls4ml y Vitis HLS frente a modelo.red(), bit a bit.

Cada logit de cada imagen se compara con el modelo en enteros; además se mide el intervalo
entre entradas aceptadas (debe ser el ReuseFactor) y la latencia de entrada a salida.
"""
import json
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
from cocotb.utils import get_sim_time
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

P = modelo.carga()
BZ = P["bits_z"]
DISENO = Path(__file__).resolve().parents[1].name
PREFIJO = "57a-mlp" if DISENO.startswith("57a") else DISENO   # nombre de las trazas


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.x_valido.value = 0
    dut.x.value = 0
    dut.rst.value = 1
    for _ in range(4):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0


async def recoge(dut, n, salida, ciclos_salida):
    while len(salida) < n:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.z_valido.value == 1:
            v = dut.z.value.to_unsigned()
            salida.append([modelo.con_signo(v >> (BZ * k), BZ) for k in range(modelo.N2)])
            ciclos_salida.append(get_sim_time("ns") / 10)   # flanco en que la salida es válida


async def manda(dut, imagenes, rng=None, hueco=0.0, presentada=None):
    """Cada imagen se mantiene con x_valido = 1 hasta que x_listo la acepta (ap_ctrl_hs)."""
    aceptada = []
    presentada = [] if presentada is None else presentada
    await FallingEdge(dut.clk)
    for img in imagenes:
        while rng is not None and rng.random() < hueco:
            dut.x_valido.value = 0
            await FallingEdge(dut.clk)
        dut.x.value = modelo.empaqueta(img)
        dut.x_valido.value = 1
        presentada.append((get_sim_time("ns") + 5) / 10)   # primer flanco con x_valido = 1
        while True:
            await ReadOnly()
            listo = dut.x_listo.value == 1
            t = get_sim_time("ns")
            await FallingEdge(dut.clk)
            if listo:
                aceptada.append((t + 5) / 10)          # flanco de subida que la acepta
                break
    dut.x_valido.value = 0
    return aceptada


async def ejecuta(dut, imagenes, rng=None, hueco=0.0, presentada=None):
    salida, cs = [], []
    tarea = cocotb.start_soon(recoge(dut, len(imagenes), salida, cs))
    acept = await manda(dut, imagenes, rng, hueco, presentada)
    for _ in range(200 + 4 * P["rf"]):
        if len(salida) == len(imagenes):
            break
        await RisingEdge(dut.clk)
    tarea.cancel()
    return salida, acept, cs


def compara(salida, imagenes):
    _, z, _ = modelo.red(imagenes, P)
    assert len(salida) == len(imagenes), f"salen {len(salida)} de {len(imagenes)}"
    malas = [k for k in range(len(imagenes)) if list(z[k]) != salida[k]]
    assert not malas, (f"{len(malas)} imágenes distintas del modelo; la primera, la {malas[0]}: "
                       f"RTL {salida[malas[0]]}, modelo {list(z[malas[0]])}")


@cocotb.test()
async def digitos(dut):
    """Los 450 dígitos de prueba seguidos: logits iguales al modelo y la exactitud de la red."""
    await arranca(dut)
    pix, y = modelo.digitos()
    salida, acept, _ = await ejecuta(dut, pix)
    compara(salida, pix)
    clase = [max(range(10), key=lambda k: (s[k], -k)) for s in salida]
    prec = sum(int(c == e) for c, e in zip(clase, y)) / len(y)
    dut._log.info(f"exactitud en la simulación del RTL: {prec:.4f}")
    if cocotb.SIM_NAME.lower().startswith("icarus"):
        evid = Path(__file__).resolve().parents[3] / "evidencia" / "trazas"
        evid.mkdir(parents=True, exist_ok=True)
        (evid / f"{PREFIJO}-exactitud.json").write_text(json.dumps(
            {"n": len(y), "aciertos": sum(int(c == e) for c, e in zip(clase, y)), "prec": prec,
             "rf": P["rf"], "W": P["W"]}) + "\n")


@cocotb.test()
async def aleatoria(dut):
    """300 entradas al azar en todo el rango de ap_ufixed<5,1> (semilla 51), con un 30 % de
    huecos: satura la ReLU y recorre los bordes que los dígitos no tocan."""
    await arranca(dut)
    rng = random.Random(51)
    imgs = [[rng.randrange(32) for _ in range(64)] for _ in range(300)]
    imgs += [[31] * 64, [0] * 64]
    salida, _, _ = await ejecuta(dut, imgs, rng, hueco=0.3)
    compara(salida, imgs)
    _, _, h = modelo.red(imgs, P)
    assert (h == (1 << P["bits_h"]) - 1).any(), "la prueba no llega a saturar la ReLU"


@cocotb.test()
async def caudal(dut):
    """A plena carga entra una imagen cada II ciclos; mide la latencia y deja la traza."""
    t = Traza(dut, ["rst", "x_valido", "x_listo", "z_valido"], f"{PREFIJO}-caudal")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(48))
    dut.x_valido.value = 0
    dut.x.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0
    pix, _ = modelo.digitos()
    imgs = pix[:12]
    pres = []
    salida, acept, cs = await ejecuta(dut, imgs, presentada=pres)
    compara(salida, imgs)
    # csynth informa II = 80 (R + 16, el peor caso de la plantilla de la capa 2, con R mayor
    # que sus entradas); en régimen permanente el RTL acepta una imagen cada R ciclos
    ii = P["rf"]
    pasos = {b - a for a, b in zip(acept, acept[1:])}
    assert pasos == {ii}, f"intervalo entre imágenes {pasos}, se esperaba {ii}"
    lat = int(cs[0] - acept[0])
    lat_inicio = int(cs[0] - pres[0])       # desde ap_start con la red vacía, como cuenta csynth
    dut._log.info(f"intervalo {ii} ciclos; latencia {lat_inicio} ciclos desde x_valido "
                  f"y {lat} desde x_listo")
    if cocotb.SIM_NAME.lower().startswith("icarus"):
        (Path(__file__).resolve().parents[3] / "evidencia" / "trazas" / f"{PREFIJO}-latencia.json").write_text(
            json.dumps({"intervalo": ii, "latencia": lat, "latencia_inicio": lat_inicio}) + "\n")
    await captura
    t.guarda()
