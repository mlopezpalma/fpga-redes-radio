# Restricciones de tiempos para Quartus (Timing Analyzer): reloj de 50 MHz.
create_clock -name clk -period 20.000 [get_ports clk]
derive_pll_clocks
derive_clock_uncertainty
