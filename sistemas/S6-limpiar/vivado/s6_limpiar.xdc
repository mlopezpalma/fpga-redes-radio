# GENERADO por herramientas/sistema.py desde sistema.yaml (S6-limpiar).
create_clock -period 41.667 -name pclk [get_ports pclk]
set_clock_groups -asynchronous -group [get_clocks pclk] -group [get_clocks clk_pl_0]
set_property IOSTANDARD LVCMOS33 [get_ports pclk]
set_property IOSTANDARD LVCMOS33 [get_ports {cam_vsync}]
set_property IOSTANDARD LVCMOS33 [get_ports {cam_href}]
set_property IOSTANDARD LVCMOS33 [get_ports {cam_d[*]}]
