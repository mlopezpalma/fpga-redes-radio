set_param general.maxThreads 4

# Crear un nuevo proyecto
create_project -name kv260_som -part xck26-sfvc784-2LV-c -force

# Crear un nuevo bloque de diseño
create_bd_design -name kv260_som

# Agregar PS zynq_ultra_ps_e con preset de la placa
create_bd_cell -type ip -reference xilinx.com:ip:zynq_ultra_ps_e:5.7 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PRESET_NAME {kv260_som} CONFIG.PCI_GEN {2} CONFIG.DUAL_PORT_RAM {false} CONFIG.USE_INTERNAL_TRANSCEIVERS {true}] [get_bd_cells zynq_ultra_ps_e_0]

# Configurar M_AXI_HPM0_FPD a 32 bits y pl_clk0 a 100 MHz
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32} CONFIG.PL_CLK0_FREQ {100000000}] [get_bd_cells zynq_ultra_ps_e_0]

# Agregar AXI SmartConnect
create_bd_cell -type ip -reference libro-fpga:libro:dvi_patron_axi:1.0 dvi_patron_axi_0

# Agregar Processor System Reset
create_bd_cell -type ip -reference xilinx.com:ip:proc_sys_reset:5.7 rst_clk_0
apply_bd_automation -interface sys_rst_clk -name auto_rst_clk_0 [get_bd_cells zynq_ultra_ps_e_0] -type resetgen

# Agregar Clocking Wizard
create_bd_cell -type ip -reference xilinx.com:ip:clk_wiz:6.0 clk_wiz_0

# Configurar reloj de píxel y bit a 25,175 MHz y 125,875 MHz respectivamente
set_property -dict [list CONFIG.CLKOUT2_FREQ {25175} CONFIG.CLKOUT1_FREQ {125875}] [get_bd_cells clk_wiz_0]

# Agregar Processor System Reset para el dominio de píxel
create_bd_cell -type ip -reference xilinx.com:ip:proc_sys_reset:5.7 rst_clk_1
apply_bd_automation -interface sys_rst_clk -name auto_rst_clk_1 [get_bd_cells clk_wiz_0] -type resetgen

# Conectar s_axi a SmartConnect
connect_bd_netlist [get_bd_cells dvi_patron_axi_0] [get_bd_cells clk_wiz_0]

# Conectar conduits tmds0..2 a puertos externos de 10 bits
create_bd_port -type avmm_tmds tmds0
create_bd_port -type avmm_tmds tmds1
create_bd_port -type avmm_tmds tmds2

connect_bd_netlist [get_bd_cells clk_wiz_0] [get_bd_ports tmds0]
connect_bd_netlist [get_bd_cells clk_wiz_0] [get_bd_ports tmds1]
connect_bd_netlist [get_bd_cells clk_wiz_0] [get_bd_ports tmds2]

# Asignar direcciones a los bloques
assign_bd_address -prefix 0x40000000 [get_bd_cells zynq_ultra_ps_e_0]
assign_bd_address -prefix 0x50000000 [get_bd_cells dvi_patron_axi_0]

# Validar diseño sin errores
validate_bd_design

# Exportar diseño a archivo HDL
write_bd_tcl kv260_som.tcl
