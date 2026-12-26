set_param general.maxThreads 4

create_project -name kv260_design -part xck26-sfvc784-2LV-c

add_files -norecurse $1/libro-fpga/libro/nco_axi/nco_axi.xci

open_bd_design $1/libro-fpga/libro/nco_axi/nco_axi.bd

make_bd_pins_external [get_bd_ports {dac[7:0]}]
make_bd_pins_external [get_bd_ports {senosin[15:8]_TOUT}]
make_bd_pins_external [get_bd_ports {cosenosin[15:8]_TOUT}]

# Agregar PS zynq_ultra_ps_e con el preset de la placa
create_bd_cell -type ip -vlnv xilinx.com:zynq_ultra_ps:e -module_name ps
set_property -dict [list CONFIG.PS_S_AXI_DATA_WIDTH {32} CONFIG.PS_S_AXI_AFW {1} CONFIG.PS_S_AXI_ID_WIDTH {4}] $ps

# Agregar M_AXI_HPM0_FPD de 32 bits y pl_clk0 a 100 MHz
create_bd_intf_ip -name M_AXI_HPM0_FPD -type axi
set_property -dict [list CONFIG.M_AXI_DATA_WIDTH {32} CONFIG.M_AXI_ID_WIDTH {4}] $M_AXI_HPM0_FPD

# Agregar AXI SmartConnect y Processor System Reset por apply_bd_automation
apply_bd_automation -interface aclk -name auto_rst_clk_wiz_1 -instance rst_clk_wiz_1 [get_bd_cells rst_clk_wiz_1]
apply_bd_automation -interface aclk -name auto_pl_clk0_clk_wiz_1 -instance pl_clk0_clk_wiz_1 [get_bd_cells pl_clk0_clk_wiz_1]

# Agregar xlslice que tome los bits 15:8 del conduit seno y los saque a un puerto externo dac[7:0]
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:2.1 -module_name xlconst_0
set_property -dict [list CONFIG.CONST_VAL {16}] $xlconst_0

# Agregar coseno a un puerto externo de 16 bits
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:2.1 -module_name xlconst_1
set_property -dict [list CONFIG.CONST_VAL {32}] $xlconst_1

# Asignar direcciones a las IP
assign_bd_address -interface M_AXI_HPM0_FPD $M_AXI_HPM0_FPD

# Validar diseño sin errores
validate_bd_design

# Verificar que la IP quede en el mapa de M_AXI_HPM0_FPD
get_property -dict [list CONFIG.MODULE_NAME {nco_axi}] $nco_axi

close_project
