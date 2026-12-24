# 22a en la KV260: conector Pmod J2 de la portadora (LVCMOS33).
# Fila de arriba (patillas 1-4): la Pmod AD1 (1 CS, 2 D0, 4 SCLK).
# Fila de abajo (8-10): UART y LED. Las patillas salen de los ficheros de
# placa de Vivado (kv260_som, part0_pins.xml) y de un ejemplo publicado;
# comprobar en la placa con el esquema de la portadora (UG1089).
set_property -dict {PACKAGE_PIN H12 IOSTANDARD LVCMOS33} [get_ports adc_cs_n]
set_property -dict {PACKAGE_PIN E10 IOSTANDARD LVCMOS33} [get_ports adc_sdo]
set_property -dict {PACKAGE_PIN C11 IOSTANDARD LVCMOS33} [get_ports adc_sclk]
set_property -dict {PACKAGE_PIN E12 IOSTANDARD LVCMOS33} [get_ports uart_txd]
set_property -dict {PACKAGE_PIN D11 IOSTANDARD LVCMOS33} [get_ports uart_rxd]
set_property -dict {PACKAGE_PIN B11 IOSTANDARD LVCMOS33} [get_ports {led[0]}]
