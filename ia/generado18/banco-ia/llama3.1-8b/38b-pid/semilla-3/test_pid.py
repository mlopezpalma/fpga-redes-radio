import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge
from random import randint
from model import PID, DEFECTO, LATENCIA

def test_pid(dut):
    # Aplicar reset
    dut.reset.value = 1
    dut.clk = Clock(dut.clk, 10, units="ns")  # 100 MHz
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())
    await RisingEdge(dut.clk)
    dut.reset.value = 0

    # Estimulos dirigidos (casos límite)
    for _ in range(2):
        for e in (-1 << DEFECTO["W"], 1 << DEFECTO["W"]):
            for de in (-1 << DEFECTO["W"], 1 << DEFECTO["W"]):
                dut.e.value = e
                dut.de.value = de
                await RisingEdge(dut.clk)
                u, sat = dut.u.value.integer, dut.sat.value.integer
                pid = PID()
                u_model, sat_model = pid.paso(e, 0, 1, 1, 1).value_integer, pid.sat_alto or pid.sat_bajo

    # Estimulos aleatorios con semilla fija
    seed = 12345
    for _ in range(10):
        e = randint(-1 << DEFECTO["W"], 1 << DEFECTO["W"])
        de = randint(-1 << DEFECTO["W"], 1 << DEFECTO["W"])
        dut.e.value = e
        dut.de.value = de
        await RisingEdge(dut.clk)

    pid = PID()
    for _ in range(LATENCIA):
        u, sat = dut.u.value.integer, dut.sat.value.integer
        u_model, sat_model = pid.paso(e, 0, 1, 1, 1).value_integer, pid.sat_alto or pid.sat_bajo

        if u != u_model:
            print(f"Ciclo {LATENCIA}: u esperado: {u_model}, obtenido: {u}")
            raise AssertionError
        if sat != sat_model:
            print(f"Ciclo {LATENCIA}: sat esperado: {sat_model}, obtenido: {sat}")
            raise AssertionError

if __name__ == "__main__":
    cocotb.test(test_pid)
