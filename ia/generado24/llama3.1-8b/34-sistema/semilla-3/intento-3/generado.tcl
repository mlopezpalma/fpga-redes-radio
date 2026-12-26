# Setear parámetros generales
set_param general.maxThreads 4

# Abrir proyecto existente o crear uno nuevo
open_project -force [lindex $argv 1]

# Agregar IP del repositorio
add_files -norecurse [lindex $argv 0]/libro-fpga/libro/uart_axi/1.0/uart_axi.xci
add_files -norecurse [lindex $argv 0]/libro-fpga/libro/crc_axi/1.0/crc_axi.xci

# Agregar bloques de diseño
create_bd_design -name top

# Agregar zynq_ultra_ps_e con preset de la placa
apply_bd_automation -interface clk -name auto_rst_clk_wiz_0 [get_bd_cells zynq_ultra_ps_e]
apply_bd_automation -interface rst -name auto_rst_clk_wiz_0 [get_bd_cells zynq_ultra_ps_e]

# Agregar M_AXI_HPM0_FPD
make_bd_intf_pins_external -board_part xilinx.com:kv260_som:part0:1.4 [get_bd_intf_pins M_AXI_HPM0_FPD]
set_property -dict [list CONFIG.M_AXI_ID_WIDTH {32} \
                    CONFIG.M_AXI_ADDR_WIDTH {32}] $M_AXI_HPM0_FPD
set_property -dict [list CONFIG.S00_AXI.IS_READY_FOR_WRITE {1}] $S00_AXI

# Agregar Processor System Reset
make_bd_intf_pins_external -board_part xilinx.com:kv260_som:part0:1.4 [get_bd_intf_pins pl_ps_reset]
apply_bd_automation -interface rst -name auto_rst_pl_ps_reset_0 [get_bd_cells pl_ps_reset]

# Agregar AXI SmartConnect
make_bd_intf_pins_external -board_part xilinx.com:kv260_som:part0:1.4 [get_bd_intf_pins axi_smartconnect]
apply_bd_automation -interface rst -name auto_rst_axi_smartconnect_0 [get_bd_cells axi_smartconnect]

# Agregar UART y CRC
make_bd_intf_pins_external -board_part xilinx.com:kv260_som:part0:1.4 [get_bd_intf_pins uart_axi]
apply_bd_automation -interface rst -name auto_rst_uart_axi_0 [get_bd_cells uart_axi]
make_bd_intf_pins_external -board_part xilinx.com:kv260_som:part0:1.4 [get_bd_intf_pins crc_axi]
apply_bd_automation -interface rst -name auto_rst_crc_axi_0 [get_bd_cells crc_axi]

# Conectar flujos entre IP
connect_bd_intf_net uart_axi/m_axis_rx crc_axi/s_axis_x

# Conectar interrupciones
connect_bd_intf_net uart_axi/irq pl_ps_irq0

# Asignar direcciones a cada IP en M_AXI_HPM0_FPD
assign_bd_address -target_controller [get_bd_cells uart_axi] -range 0x00000000 -base 0x40000000
assign_bd_address -target_controller [get_bd_cells crc_axi] -range 0x00001000 -base 0x40010000

# Validar diseño sin errores
validate_bd_design

# Exportar proyecto a un archivo HDL
export_project -no_cleanup -file top.xpr
