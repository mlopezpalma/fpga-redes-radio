"""Banco de 52a-sistolico con N = 8 (envoltorio sistolico8): los mismos datos y ciclos."""
import cocotb

from comun import dimension, flujo, guarda, latencias, reinicia


@cocotb.test()
async def ciclos_aislados_n8(dut):
    await reinicia(dut)
    Ks, med = await latencias(dut, 48, "52a-ciclos-n8")
    guarda("52a-ciclos-n8", {"N": dimension(dut), "K": Ks, "latencia": med})


@cocotb.test()
async def aleatoria_n8(dut):
    """24 productos seguidos con N = 8 (semilla 48)."""
    await reinicia(dut)
    Ks, total = await flujo(dut, 48)
    guarda("52a-flujo-n8", {"N": dimension(dut), "K": Ks, "ciclos": total})
