import cocotb
from cocotb.triggers import ClockCycles, RisingEdge
from cocotb.result import TestFailure

@cocotb.test()
async def test_nco(dut):
    # Parámetros del NCO
    W = 16
    A = 20
    LIM = (1 << (A - 1)) - 1

    # Generar el reloj
    clk_period = 10  # periodo de reloj en ns
    cocotb.start_soon(Clock(dut.clk, clk_period).start())

    # Aplicar reset
    dut.rst <= 1
    await ClockCycles(dut.clk, 2)
    dut.rst <= 0

    # Estimulación del modelo y comparación con el DUT
    n_muestras = 64
    np.random.seed(42)  # Semilla fija para reproducibilidad
    x_values = [np.int16(np.random.randint(-(1 << (W - 1)), (1 << (W - 1)))).astype(int) for _ in range(n_muestras)]
    
    expected_s, expected_c = nco(2 ** (W - 1), n_muestras, N=W, P=4, A=A)

    # Esperar que el DUT esté listo
    await ClockCycles(dut.clk, LATENCIA * 2)

    for cycle in range(n_muestras):
        dut.x <= x_values[cycle]
        dut.x_val <= 1 if (cycle < n_muestras - 1) else 0
        dut.resta <= 0

        await RisingEdge(dut.clk)
        
        # Esperar la latencia del DUT para comparación
        for _ in range(LATENCIA):
            await RisingEdge(dut.clk)

        if (dut.y != expected_s[cycle]) or (dut.sat != int(expected_s[cycle] > LIM) + int(expected_s[cycle] < -LIM)):
            raise TestFailure(f"Error en ciclo {cycle}: y esperado={expected_s[cycle]:0{A}b}, obt.={dut.y.value.bin}")
        if (dut.y != expected_c[cycle]) or (dut.sat != int(expected_c[cycle] > LIM) + int(expected_c[cycle] < -LIM)):
            raise TestFailure(f"Error en ciclo {cycle}: c esperado={expected_c[cycle]:0{A}b}, obt.={dut.y.value.bin}")

        dut.resta <= 1
        await RisingEdge(dut.clk)
        
        # Esperar la latencia del DUT para comparación
        for _ in range(LATENCIA):
            await RisingEdge(dut.clk)

        if (dut.y != expected_s[cycle]) or (dut.sat != int(expected_s[cycle] > LIM) + int(expected_s[cycle] < -LIM)):
            raise TestFailure(f"Error en ciclo {cycle}: y esperado={expected_s[cycle]:0{A}b}, obt.={dut.y.value.bin}")
        if (dut.y != expected_c[cycle]) or (dut.sat != int(expected_c[cycle] > LIM) + int(expected_c[cycle] < -LIM)):
            raise TestFailure(f"Error en ciclo {cycle}: c esperado={expected_c[cycle]:0{A}b}, obt.={dut.y.value.bin}")

        dut.resta <= 0
        await RisingEdge(dut.clk)
        
    print("Pruebas completadas exitosamente.")
