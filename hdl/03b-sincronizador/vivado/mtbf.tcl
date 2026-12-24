# MTBF de los sincronizadores de 03b en el K26 de la Kria, según Vivado.
# Uso (desde una carpeta de trabajo):
#   vivado -mode batch -source <repo>/hdl/03b-sincronizador/vivado/mtbf.tcl
# Deja mtbf.txt (report_synchronizer_mtbf) y cdc.txt (report_cdc).
set aqui [file dirname [file normalize [info script]]]
read_verilog -sv $aqui/../rtl/sincronizador.v
synth_design -top sincronizador -part xck26-sfvc784-2LV-c -mode out_of_context
create_clock -period 3.333 -name clk   [get_ports clk]     ;# 300 MHz
create_clock -period 4.000 -name clk_b [get_ports clk_b]   ;# 250 MHz
set_clock_groups -asynchronous -group clk -group clk_b
opt_design
place_design
route_design
report_synchronizer_mtbf -file mtbf.txt
report_cdc -details -file cdc.txt
report_timing_summary -file tiempos.txt
