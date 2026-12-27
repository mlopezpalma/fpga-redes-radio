set_param general.maxThreads 4
create_project project_name kv260_som -part xck26-sfvc784-2LV-c -force

# Leer las IPs desde los archivos proporcionados
read_ip [lindex $argv 0]/libro-fpga/libro/captura_dvp_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/ecualizacion_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/convolucion_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/morfologia_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/centroide_axi/1.0.xci

# Configurar las propiedades de las IPs
set_property -dict [list CONFIG.aclk {pclk} CONFIG.pclk_aresetn {pl_ps_rst_n}] [get_ips libro_fpga_libro_captura_dvp_axi_0]
set_property -dict [list CONFIG.aclk {pl_clk0} CONFIG.aresetn {pl_resetn}] [get_ips libro_fpga_libro_ecualizacion_axi_0]
set_property -dict [list CONFIG.aclk {pl_clk0} CONFIG.aresetn {pl_resetn}] [get_ips libro_fpga_libro_convolucion_axi_0]
set_property -dict [list CONFIG.aclk {pl_clk0} CONFIG.aresetn {pl_resetn}] [get_ips libro_fpga_libro_morfologia_axi_1]
set_property -dict [list CONFIG.aclk {pl_clk0} CONFIG.aresetn {pl_resetn}] [get_ips libro_fpga_libro_morfologia_axi_2]
set_property -dict [list CONFIG.aclk {pl_clk0} CONFIG.aresetn {pl_resetn}] [get_ips libro_fpga_libro_centroide_axi_0]

# Crear el diseño
create_bd_design design_name

# Crear y conectar los componentes necesarios
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_data_fifo:2.1 axi_data_fifo_0
set_property -dict [list CONFIG.IS_ACLK_ASYNC {1} CONFIG.S_ACLK {pclk} CONFIG.M_ACLK {pl_clk0}] [get_bd_cells axi_data_fifo_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0
set_property -dict [list CONFIG.C_AUX_RESET_HIGH {0} CONFIG.C_EXT_RST_WIDTH {ACTIVE_LOWASYNC}] [get_bd_cells proc_sys_reset_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PRESET {KV260_SOM}] [get_bd_cells zynq_ultra_ps_e_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0

# Conectar las IPs
connect_bd_intf_net [get_bd_intf_pins libro_fpga_libro_captura_dvp_axi_0/m_axis_y] [get_bd_intf_pins axi_data_fifo_0/s_axis]
connect_bd_intf_net [get_bd_intf_pins axi_data_fifo_0/m_axis] [get_bd_intf_pins libro_fpga_libro_ecualizacion_axi_0/s_axis_x]
connect_bd_intf_net [get_bd_intf_pins libro_fpga_libro_ecualizacion_axi_0/m_axis_y] [get_bd_intf_pins libro_fpga_libro_convolucion_axi_0/s_axis_x]
connect_bd_intf_net [get_bd_intf_pins libro_fpga_libro_convolucion_axi_0/m_axis_y] [get_bd_intf_pins libro_fpga_libro_morfologia_axi_1/s_axis_x]
connect_bd_intf_net [get_bd_intf_pins libro_fpga_libro_morfologia_axi_1/m_axis_y] [get_bd_intf_pins libro_fpga_libro_morfologia_axi_2/s_axis_x]
connect_bd_intf_net [get_bd_intf_pins libro_fpga_libro_morfologia_axi_2/m_axis_y] [get_bd_intf_pins libro_fpga_libro_centroide_axi_0/s_axis_x]
connect_bd_intf_net [get_bd_intf_pins libro_fpga_libro_centroide_axi_0/m_axis_res] [get_bd_intf_pins axi_interconnect_0/S_AXI]
connect_bd_signal [get_bd_pins axi_interconnect_0/M_AXI_HPM0_FPD] [get_bd_addr_segs zynq_ultra_ps_e_0/M_AXI_HPM0_FPD/Reg]

# Conectar las interrupciones
connect_bd_net [get_bd_pins libro_fpga_libro_ecualizacion_axi_0/irq] [get_bd_pins xlconcat_0/in0]
connect_bd_net [get_bd_pins libro_fpga_libro_centroide_axi_0/irq] [get_bd_pins xlconcat_0/in1]

# Conectar el Processor System
make_bd_intf_pins_external [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]
make_bd_pins_external [get_bd_pins axi_data_fifo_0/s_axis_aclk]
make_bd_pins_external [get_bd_pins axi_data_fifo_0/m_axis_aclk]
make_bd_pins_external [get_bd_pins libro_fpga_libro_captura_dvp_axi_0/aclk]
make_bd_pins_external [get_bd_pins libro_fpga_libro_captura_dvp_axi_0/pclk]
make_bd_pins_external [get_bd_pins libro_fpga_libro_captura_dvp_axi_0/pclk_aresetn]
make_bd_pins_external [get_bd_pins libro_fpga_libro_ecualizacion_axi_0/aclk]
make_bd_pins_external [get_bd_pins libro_fpga_libro_ecualizacion_axi_0/pclk]
make_bd_pins_external [get_bd_pins libro_fpga_libro_ecualizacion_axi_0/pclk_aresetn]
make_bd_pins_external [get_bd_pins libro_fpga_libro_convolucion_axi_0/aclk]
make_bd_pins_external [get_bd_pins libro_fpga_libro_convolucion_axi_0/pclk]
make_bd_pins_external [get_bd_pins libro_fpga_libro_convolucion_axi_0/pclk_aresetn]
make_bd_pins_external [get_bd_pins libro_fpga_libro_morfologia_axi_1/aclk]
make_bd_pins_external [get_bd_pins libro_fpga_libro_morfologia_axi_1/pclk]
make_bd_pins_external [get_bd_pins libro_fpga_libro_morfologia_axi_1/pclk_aresetn]
make_bd_pins_external [get_bd_pins libro_fpga_libro_morfologia_axi_2/aclk]
make_bd_pins_external [get_bd_pins libro_fpga_libro_morfologia_axi_2/pclk]
make_bd_pins_external [get_bd_pins libro_fpga_libro_morfologia_axi_2/pclk_aresetn]
make_bd_pins_external [get_bd_pins libro_fpga_libro_centroide_axi_0/aclk]
make_bd_pins_external [get_bd_pins libro_fpga_libro_centroide_axi_0/pclk]
make_bd_pins_external [get_bd_pins libro_fpga_libro_centroide_axi_0/pclk_aresetn]

# Asignar direcciones y validar el diseño
assign_bd_address [get_bd_addr_segs zynq_ultra_ps_e_0/M_AXI_HPM0_FPD/Reg]
validate_bd_design

puts "Design created, validated, and mapped to M_AXI_HPM0_FPD."
