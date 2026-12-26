set_param general.maxThreads 4

create_project -name kv260_design -part xck26-sfvc784-2LV-c

# Agregar bibliotecas de IP
add_files -norecurse libro-fpga/libro/dvi_patron_axi_1.0.xci
update_ip_catalog

# Crear diseño
create_bd_design -name kv260_design -project_name kv260_design

# Configurar PS Zynq UltraPS
create_bd_cell -type ip -vlnv xilinx.com:zynq_ultra_ps_e:2.3 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS_S_AXI_DATA_WIDTH {32} CONFIG.PS7_S_AXI_DATA_WIDTH {32}] [get_bd_cells zynq_ultra_ps_e_0]
apply_bd_automation -interface clk -name auto_enabled_clk_wiz_0_MCLK -flow {axis_stream master} -interface_name auto_enabled_clk_wiz_0_MCLK

# Configurar AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:axi_smartconnect:1.0 axi_smartconnect_0
apply_bd_automation -interface clk -name auto_enabled_axi_smartconnect_0_M00_AXI -flow {axis_stream master} -interface_name auto_enabled_axi_smartconnect_0_M00_AXI

# Configurar Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:proc_sys_reset:5.0 proc_sys_reset_0
apply_bd_automation -interface rst -name auto_rst -flow {axis_stream master} -interface_name auto_rst

# Configurar Clocking Wizard
create_bd_cell -type ip -vlnv xilinx.com:clk_wiz:6.0 clk_wiz_0
set_property -dict [list CONFIG.CLKIN1_JITTER_PS {10.0} CONFIG.CLKOUT2_PHASE_ERROR {0.01}] [get_bd_cells clk_wiz_0]
apply_bd_automation -interface rst -name auto_rst_clk_wiz_0 -flow {axis_stream master} -interface_name auto_rst_clk_wiz_0

# Agregar IP DVI Patron AXI desde la biblioteca
add_files -norecurse libro-fpga/libro/dvi_patron_axi_1.0.xci
update_ip_catalog
create_bd_cell -type ip -vlnv libro-fpga:libro:dvi_patron_axi:1.0 dvi_patron_axi_0
set_property -dict [list CONFIG.DVI_PATTERN {AXI}] [get_bd_cells dvi_patron_axi_0]

# Conectar puertos y relojes
connect_bd_net [get_bd_pins clk_wiz_0/clk_in1] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins clk_wiz_0/clk_out2] [get_bd_pins dvi_patron_axi_0/s_axi_aclk]

# Asignar direcciones
assign_bd_address -interface axi -addr 0x40000000 -size 64K -offset 0 [get_bd_cells zynq_ultra_ps_e_0/M_AXI_HPM0_FPD_S2MM]
assign_bd_address -interface axi -addr 0x80000000 -size 64K -offset 0 [get_bd_cells dvi_patron_axi_0/s_axi_aclk]

# Validar diseño
validate_bd_design

# Exportar diseño
write_bd_tcl kv260_design.tcl
