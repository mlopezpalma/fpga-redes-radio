"""Banco cocotb de la cadena completa de 60b con bandas sintéticas (banda.py, semilla 54).

Cada banda: reset, «barre» con la primera muestra y una muestra del ADC por ciclo hasta «fin». Se comparan
con modelo.py, bit a bit, la máscara del CFAR y, de cada canal clasificado, sus rasgos, su clase y su logit
(el DDC del modelo arranca en la muestra cls_t que da el diseño). Además se cuentan, frente a la verdad de
la banda, las detecciones, las falsas alarmas y la matriz de confusión: es la medida «en la FPGA simulada»
del capítulo 60, que queda en evidencia/trazas/60b-banco.json.
"""
import json
import os
import sys
from pathlib import Path
from types import SimpleNamespace

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import banda
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import TRAZAS, Traza  # noqa: E402

SNRS = [-5.0, 0.0, 5.0, 10.0, 15.0, 20.0]
N_BANDAS = int(os.environ.get("BANDAS54", "60"))   # BANDAS54=2 para una prueba rápida
POR_BANDA = 4
MASCARA = (1 << 12) - 1


async def barrido(dut, x, traza=None):
    """Un barrido de la banda x; devuelve (máscara, [(canal, clase, punt, t, rasgos)], ciclos)."""
    dut.rst.value = 1
    dut.barre.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0
    res = {"mask": None, "cls": [], "fin": None}

    async def mira():
        ciclo = 0
        while True:
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.ocu_val.value:
                res["mask"] = int(dut.ocu_mask.value)
                res["t_mask"] = ciclo
            if dut.cls_val.value:
                res["cls"].append((int(dut.cls_canal.value), int(dut.cls_clase.value),
                                   dut.cls_punt.value.to_signed(), int(dut.cls_t.value),
                                   int(dut.cls_rasgos.value), ciclo))
            if dut.fin.value:
                res["fin"] = ciclo
                return
            ciclo += 1
    mon = cocotb.start_soon(mira())
    if traza:
        cocotb.start_soon(traza())
    for n, v in enumerate(x):
        dut.barre.value = 1 if n == 0 else 0
        dut.x.value = int(v) & MASCARA
        await FallingEdge(dut.clk)
        if res["fin"] is not None:
            break
    assert res["fin"] is not None, "la banda se acaba antes del fin del barrido"
    mon.cancel()
    return res


def comprueba(x, res, red):
    det, m = modelo.ocupacion(x)
    assert res["mask"] == m, f"máscara {res['mask']:x}, el modelo da {m:x}"
    assert [c[0] for c in res["cls"]] == modelo.canales(m), "canales clasificados"
    for j, clase, punt, t, ras, _ in res["cls"]:
        f, c, p = modelo.canal(x, j, t, red)
        assert ras == modelo.palabra(f), f"canal {j}: rasgos {ras:016x}, el modelo da {modelo.palabra(f):016x}"
        assert (clase, punt) == (c, p), f"canal {j}: clase {clase} ({punt}), el modelo da {c} ({p})"
    return m


@cocotb.test()
async def bandas(dut):
    """N_BANDAS bandas de cuatro señales en canales no contiguos, clases y SNR al azar (semilla 54)."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    rng = np.random.default_rng(54)
    red = modelo.pesos()
    n_x = 1024 + 4000 + (modelo.CFAR.C + 1) * (modelo.muestras_slot() + 800)
    registro = {"senales": [], "falsas": 0, "canales_libres": 0, "bandas": 0, "ciclos": []}
    for b in range(N_BANDAS):
        sen = banda.reparto(rng, POR_BANDA, SNRS)
        x = banda.banda(sen, n_x, rng)
        res = await barrido(dut, x)
        m = comprueba(x, res, red)
        clases = {j: c for j, c, *_ in res["cls"]}
        verdad = {j for _, j, _ in sen}
        for clase, j, snr in sen:
            registro["senales"].append({"clase": modelo.CLASES.index(clase), "canal": j, "snr": snr,
                                        "detectada": bool((m >> (j - 1)) & 1), "decidida": clases.get(j)})
        libres = [c for c in range(1, modelo.CFAR.C + 1) if c not in verdad and all(abs(c - v) > 1 for v in verdad)]
        registro["falsas"] += sum((m >> (c - 1)) & 1 for c in libres)
        registro["canales_libres"] += len(libres)
        registro["bandas"] += 1
        registro["ciclos"].append({"mascara": res["t_mask"], "fin": res["fin"],
                                   "t": [c[3] for c in res["cls"]], "cls": [c[5] for c in res["cls"]]})
        dut._log.info(f"banda {b}: {sen} → {modelo.canales(m)} {[modelo.CLASES[c] for c in clases.values()]}")
    if os.environ.get("BANCO_SIM", "icarus") == "icarus":
        TRAZAS.mkdir(parents=True, exist_ok=True)
        (TRAZAS / "60b-banco.json").write_text(json.dumps(registro, ensure_ascii=False) + "\n")


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: la máscara y el arranque del primer canal."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    rng = np.random.default_rng(5400)
    sen = [("QPSK", 3, 20.0), ("FM", 9, 20.0)]
    x = banda.banda(sen, 1024 + 4000 + 3 * (modelo.muestras_slot() + 800), rng)
    v = SimpleNamespace(clk=dut.clk, ocu_val=dut.ocu_val, est=dut.est, ddc_rst=dut.ddc_rst, fcw=dut.fcw,
                        y_val=dut.y_val, yi=dut.yi)
    t = Traza(v, ["ocu_val", "est", "ddc_rst", "fcw", "y_val", "yi:s"], "60b-radio-arranque")

    async def captura():                # desde el último bin del CFAR: la máscara sale 3 ciclos después
        while not (dut.u_cfar.det_val.value and int(dut.u_cfar.det_k.value) == 63):
            await RisingEdge(dut.clk)
        await t.captura(150)
    res = await barrido(dut, x, captura)
    comprueba(x, res, modelo.pesos())
    t.guarda()
