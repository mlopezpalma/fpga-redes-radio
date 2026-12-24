import cocotb
from cocotb.triggers import ClockCycles, RisingEdge
from cocotb.result import TestFailure

@cocotb.test()
async def test_pid(dut):
    # Configuración del reloj
    clk_period = 10  # periodo en ns
    cocotb.start_soon(Clock(dut.clk, clk_period).start())

    # Aplicar reset
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1

    # Parámetros del PID (se pueden ajustar según sea necesario)
    model = PID(W=16, C=18, F=12, FD=2, UMAX=1000, WA=48)

    # Función para calcular la salida esperada
    def expected_output(model, ref, med, kp, ki, kd, aw):
        return model.paso(ref, med, ganancia(kp), ganancia(ki), ganancia(kd), aw)[0]

    # Casos de prueba dirigidos y aleatorios
    test_cases = [
        (100, 50, 2.0, 0.1, -0.5),
        (-50, -30, 1.5, -0.2, 0.8),
        # ... añadir más casos de prueba según sea necesario
    ]

    # Semilla fija para reproducibilidad
    import random
    random.seed(42)

    for i in range(len(test_cases)):
        ref, med, kp, ki, kd = test_cases[i]
        await ClockCycles(dut.clk, 1)  # Esperar un ciclo para inicializar

        # Estimulación y comparación de salidas
        dut.e.value = ref - med
        dut.med_ant.value = med
        dut.kp.value = int(kp * (1 << model.F))
        dut.ki.value = int(ki * (1 << model.F))
        dut.kd.value = int(kd * (model.WD + 1))

        for _ in range(model.LATENCIA):
            await RisingEdge(dut.clk)

        expected = expected_output(model, ref, med, kp, ki, kd)
        actual = int(dut.u.value)

        if expected != actual:
            raise TestFailure(f"Error en ciclo {i+1}: esperado={expected:0{model.W}b}, obtenido={actual:0{model.W}b}")

    print("Pruebas completadas con éxito.")
