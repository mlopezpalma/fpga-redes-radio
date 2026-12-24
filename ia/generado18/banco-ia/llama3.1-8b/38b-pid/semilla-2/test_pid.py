import cocotb
from cocotb.triggers import RisingEdge
from cocotb.clock import Clock
import random
import numpy as np

class TestPID:
    def __init__(self):
        self.pid = PID(W=16, C=18, F=12, FD=2, UMAX=1000, WA=48)
        self.model = PID(W=16, C=18, F=12, FD=2, UMAX=1000, WA=48)

    @cocotb.test()
    def test_pid(self):
        # Genera el reloj
        clk = Clock(self.dut.clk, 10, units="ns")
        cocotb.start_soon(clk.start())

        # Aplica reset
        self.dut.reset.value = 1
        await RisingEdge(self.dut.clk)
        self.dut.reset.value = 0

        # Dirigidos (casos límite)
        for e in [-100, -50, 0, 50, 100]:
            for de in [-10, -5, 0, 5, 10]:
                for kp, ki, kd in [(1, 0.1, 0), (0.01, 0.001, 0.0001)]:
                    u_model = self.model.paso(e, 50, kp, ki, kd)
                    self.dut.e.value = e
                    self.dut.med.value = 50
                    self.dut.de.value = de
                    self.dut.kp.value = kp
                    self.dut.ki.value = ki
                    self.dut.kd.value = kd
                    await RisingEdge(self.dut.clk)
                    u_dut = int(self.dut.u.value)
                    if u_model != u_dut:
                        raise AssertionError(f"Ciclo {self.model.paso.e} esperado: {u_model}, obtenido: {u_dut}")

        # Aleatorios con semilla fija
        random.seed(42)
        for _ in range(100):
            e = round(random.uniform(-100, 100))
            de = round(random.uniform(-10, 10))
            kp = round(random.uniform(0.01, 1), 2)
            ki = round(random.uniform(0.001, 0.1), 4)
            kd = round(random.uniform(0.0001, 0.01), 5)
            u_model = self.model.paso(e, 50, kp, ki, kd)
            self.dut.e.value = e
            self.dut.med.value = 50
            self.dut.de.value = de
            self.dut.kp.value = kp
            self.dut.ki.value = ki
            self.dut.kd.value = kd
            await RisingEdge(self.dut.clk)
            u_dut = int(self.dut.u.value)
            if u_model != u_dut:
                raise AssertionError(f"Ciclo {self.model.paso.e} esperado: {u_model}, obtenido: {u_dut}")

        # Verifica que no haya salido de rango
        self.model.reset()
        self.pid.reset()
        for _ in range(100):
            e = round(random.uniform(-100, 100))
            de = round(random.uniform(-10, 10))
            kp = round(random.uniform(0.01, 1), 2)
            ki = round(random.uniform(0.001, 0.1), 4)
            kd = round(random.uniform(0.0001, 0.01), 5)
            u_model, sat_model = self.model.paso(e, 50, kp, ki, kd)
            self.dut.e.value = e
            self.dut.med.value = 50
            self.dut.de.value = de
            self.dut.kp.value = kp
            self.dut.ki.value = ki
            self.dut.kd.value = kd
            await RisingEdge(self.dut.clk)
            u_dut, sat_dut = int(self.dut.u.value), int(self.dut.sat.value)
            if (sat_model and not sat_dut) or (not sat_model and sat_dut):
                raise AssertionError(f"Ciclo {self.model.paso.e} esperado: {u_model}, obtenido: {u_dut}")
