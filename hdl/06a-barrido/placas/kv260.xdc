# Kria KV260: patillas del PMOD (HDA11 a HDA18) y del ventilador, de
# Xilinx/kria-vitis-platforms (kv260_bist/xdc/pin.xdc)
set_property PACKAGE_PIN H12 [get_ports {pmod_led[0]}]
set_property PACKAGE_PIN E10 [get_ports {pmod_led[1]}]
set_property PACKAGE_PIN D10 [get_ports {pmod_led[2]}]
set_property PACKAGE_PIN C11 [get_ports {pmod_led[3]}]
set_property PACKAGE_PIN B10 [get_ports {pmod_led[4]}]
set_property PACKAGE_PIN E12 [get_ports {pmod_led[5]}]
set_property PACKAGE_PIN D11 [get_ports pmod_boton]
set_property PULLDOWN true [get_ports pmod_boton]
set_property PACKAGE_PIN A12 [get_ports fan_en_b]
set_property IOSTANDARD LVCMOS33 [get_ports {pmod_led[*] pmod_boton fan_en_b}]
# pl_clk0 a 100 MHz: el periodo que se pide al análisis de tiempos
create_clock -period 10.000 -name pl_clk0 [get_pins bufg/I]
# las E/S lentas (LED y botón) no se analizan: el botón pasa por el sincronizador
set_false_path -to [get_ports {pmod_led[*] fan_en_b}]
set_false_path -from [get_ports pmod_boton]
