import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles
from cocotb.result import TestFailure

@cocotb.test()
async def test_pid(dut):
    # Configurar el reloj
    clock = Clock(dut.clk, 10, units="ns")  # 10 ns por ciclo
    cocotb.start_soon(clock.start())

    # Aplicar reset
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1

    # Parámetros del modelo
    params = dict(W=16, C=18, F=12, FD=2, UMAX=1000, WA=48)

    # Inicializar el modelo de referencia
    model = PID(**params)
    model.reset()

    # Función para comparar los resultados
    def compare_results(model_output, dut_output):
        expected_u, sat = model_output
        actual_u = int(dut.u.value.binstr)
        if sat:
            assert int(dut.sat_alto.value) or int(dut.sat_bajo.value), f"Saturation flag not set as expected"
        else:
            assert not (int(dut.sat_alto.value) or int(dut.sat_bajo.value)), "Unexpected saturation flag"

        if actual_u != expected_u:
            raise TestFailure(f"Ciclo {dut.en_ciclo.value.integer}: Valor esperado {expected_u:016b} vs obtenido {actual_u:016b}")

    # Simular casos límite
    await cocotb.start(ClockCycles(dut.clk, 5))
    dut.en.value = 0
    dut.med_ant.value = 0
    dut.med.value = 0
    dut.ref.value = 0
    dut.kp.value = 1234
    dut.ki.value = 5678
    dut.kd.value = 91011
    await cocotb.start(ClockCycles(dut.clk, 1))
    compare_results(model.paso(0, 0, 1234, 5678, 91011), (0, 0))

    # Simular casos aleatorios con semilla fija
    import random
    random.seed(42)
    for _ in range(10):
        ref = random.randint(-1000, 1000) << 12
        med_ant = random.randint(-500, 500) << 12
        med = random.randint(-500, 500) << 12
        kp = random.randint(1, 1000)
        ki = random.randint(1, 1000)
        kd = random.randint(1, 1000)
        await cocotb.start(ClockCycles(dut.clk, 5))
        dut.en.value = 1
        dut.med_ant.value = med_ant >> 12
        dut.med.value = med >> 12
        dut.ref.value = ref >> 12
        dut.kp.value = kp
        dut.ki.value = ki
        dut.kd.value = kd
        await cocotb.start(ClockCycles(dut.clk, 1))
        compare_results(model.paso(ref >> 12, med >> 12, kp, ki, kd), (int(dut.u.value.binstr), int(dut.sat_alto.value) or int(dut.sat_bajo.value)))

    # Verificar la latencia
    for i in range(params["WA"] + params["C"] + params["FD"]):
        await RisingEdge(dut.clk)
        if i >= params["WA"] + params["C"]:
            compare_results(model.paso(0, 0, 1234, 5678, 91011), (int(dut.u.value.binstr), int(dut.sat_alto.value) or int(dut.sat_bajo.value)))

    # Finalizar la prueba
    dut._log.info("Prueba finalizada con éxito")
