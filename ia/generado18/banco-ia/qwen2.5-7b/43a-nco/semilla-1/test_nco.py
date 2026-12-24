import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles

W = 16
A = 20
LATENCIA = 4

@cocotb.test()
async def test_nco(dut):
    # Configurar el reloj
    clock = Clock(dut.clk, 10, units="ns")  # 100 MHz
    cocotb.start_soon(clock.start())

    # Aplicar reset
    dut.rst <= 1
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst <= 0

    # Función para generar estímulos y comparar salidas
    async def send_stimuli_and_check(n_muestras, fcw):
        s_modelo, c_modelo = nco(fcw, n_muestras + LATENCIA - 1)
        for i in range(n_muestras):
            dut.x <= int(s_modelo[i])
            dut.x_val <= 1
            await RisingEdge(dut.clk)
            y_cocotb = (await cocotb.triggers.RisingEdge(dut.y)).y.value.integer
            sat_cocotb = (await cocotb.triggers.RisingEdge(dut.sat)).sat.value.integer

            # Comparar con el modelo
            expected_y = int(s_modelo[i + LATENCIA - 1])
            expected_sat = 0 if -2**(A-1) <= y_cocotb < 2**(A-1) else 1
            assert y_cocotb == expected_y, f"Ciclo {i}: y esperado: {expected_y}, obtenido: {y_cocotb}"
            assert sat_cocotb == expected_sat, f"Ciclo {i}: sat esperado: {expected_sat}, obtenido: {sat_cocotb}"

    # Casos límite
    await send_stimuli_and_check(10, 0)
    await send_stimuli_and_check(10, 2**W - 1)  # x = -2^(W-1)
    await send_stimuli_and_check(10, (2**(W-1)) - 1)

    # Estímulos aleatorios con semilla fija
    np.random.seed(42)
    fcw_values = [np.random.randint(-(2**(W-1)), 2**(W-1)-1) for _ in range(5)]
    for fcw in fcw_values:
        await send_stimuli_and_check(30, fcw)

