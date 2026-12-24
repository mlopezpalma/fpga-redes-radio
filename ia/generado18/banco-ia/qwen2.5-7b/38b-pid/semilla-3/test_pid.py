import cocotb
from cocotb.triggers import ClockCycles, RisingEdge
from cocotb.result import TestFailure

@cocotb.test()
async def test_pid(dut):
    # Parámetros del PID
    W = 16
    C = 18
    F = 12
    FD = 2
    UMAX = 1000
    WA = 48

    # Inicializar el modelo
    model = PID(W=W, C=C, F=F, FD=FD, UMAX=UMAX, WA=WA)

    # Generar reloj
    clk_period = 10  # período del reloj en ns
    cocotb.start_soon(Clock(dut.clk, clk_period).start())

    # Aplicar reset
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1

    # Definir la latencia y el número de ciclos a esperar
    latency = 5

    # Estímulos dirigidos (casos límite)
    test_cases = [
        ((0, 0), (0.0, 0.0, 0.0)),
        ((1000, 1000), (0.0, 0.0, 0.0)),  # saturación
        ((-1000, -1000), (-0.0, 0.0, 0.0)),  # saturación negativa
    ]

    for i, (inputs, expected) in enumerate(test_cases):
        ref, med = inputs
        kp, ki, kd = expected

        dut.e_i.value = ref - med
        dut.med_ant.value = med
        await RisingEdge(dut.clk)
        for _ in range(latency):
            await RisingEdge(dut.clk)

        pid_val = int(dut.u_o.value)
        model_u, sat = model.paso(ref, med, kp, ki, kd)
        if pid_val != model_u or (sat and dut.sat_o.value.int_value == 0) or ((not sat) and dut.sat_o.value.int_value):
            raise TestFailure(f"Test {i} failed at cycle {dut._time // clk_period}: expected {model_u}, got {pid_val}, saturation: {sat}")

    # Estímulos aleatorios con semilla fija
    import random
    random.seed(42)
    for _ in range(10):
        ref = random.randint(-UMAX, UMAX)
        med = random.randint(-UMAX, UMAX)
        kp = random.uniform(0.01, 10)
        ki = random.uniform(0.01, 10)
        kd = random.uniform(0.01, 10)

        dut.e_i.value = ref - med
        dut.med_ant.value = med
        await RisingEdge(dut.clk)
        for _ in range(latency):
            await RisingEdge(dut.clk)

        pid_val = int(dut.u_o.value)
        model_u, sat = model.paso(ref, med, kp, ki, kd)
        if pid_val != model_u or (sat and dut.sat_o.value.int_value == 0) or ((not sat) and dut.sat_o.value.int_value):
            raise TestFailure(f"Test {i} failed at cycle {dut._time // clk_period}: expected {model_u}, got {pid_val}, saturation: {sat}")

    print("All tests passed!")
