# Establecer parámetro para número máximo de hilo y parte del proyecto
set_param general.maxThreads 4
set_param project.part xck26-sfvc784-2LV-c

# Cargar repositorio y carpeta del proyecto
set repo [lindex $argv 0]
set project_dir [lindex $argv 1]

# Crear proyecto con la parte ya especificada en el parámetro de proyecto
create_project -name libro_fpga -part xck26-sfvc784-2LV-c -p $project_dir

# Agregar IP de UART AXI
add_files -norecurse $repo/libro/fpga/libro/uart_axi/1.0/hdl/*.xci
set_property -dict [list CONFIG.ACLK_BIT_WIDTH {8} CONFIG.ARESETN_BIT_WIDTH {1} CONFIG.S_AXI_BIT_WIDTH {32} CONFIG.S_AXIS_TX_BIT_WIDTH {8} CONFIG.M_AXIS_RX_BIT_WIDTH {8}] [get_ips uart_axi]

# Agregar IP de CRC AXI
add_files -norecurse $repo/libro/fpga/libro/crc_axi/1.0/hdl/*.xci
set_property -dict [list CONFIG.ACLK_BIT_WIDTH {8} CONFIG.ARESETN_BIT_WIDTH {1} CONFIG.S_AXI_BIT_WIDTH {32} CONFIG.S_AXIS_X_BIT_WIDTH {8}] [get_ips crc_axi]

# Crear flujo de la UART a CRC
connect_bd_intf_net uart_axi/m_axis_rx crc_axi/s_axis_x

# Conectar interrupciones
connect_bd_intf_net uart_axi/irq pl_ps_irq0

# Crear PS Zynq Ultra PS E con preset de la placa
create_bd_cell -type ip -vlnv xilinx.com:zynq_ultra_ps_e:1.4 {zynq_ultra_ps_e_0}
apply_bd_automation -interface clk -name auto_generated_mig7s_clk_wiz_0_100M -filter IP -instance auto_generated_mig7s_clk_wiz_0_100M
apply_bd_automation -interface rst -name auto_generated_rst_clk_wiz_0_100M -filter IP -instance auto_generated_rst_clk_wiz_0_100M

# Crear AXI SmartConnect con salida hacia s_axi de la CRC
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect_rtl:2.1 {axi_smartconnect_rtl_0}
set_property -dict [list CONFIG.S_AXI_WIDTH {32} CONFIG.M_AXI_WIDTH {32}] [get_ips axi_smartconnect_rtl_0]

# Crear AXI Interconector con salida hacia s_axi de la CRC
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_intercon:2.1 {axi_intercon_0}
set_property -dict [list CONFIG.S_AXI_WIDTH {32} CONFIG.M_AXI_WIDTH {32}] [get_ips axi_intercon_0]

# Conectar M_AXI_HPM0_FPD a la CRC
connect_bd_intf_net crc_axi/s_axi axi_intercon_0/M00_AXI

# Crear Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 {proc_sys_reset_0}

# Conectar pl_clk0 a 100 MHz
set_property -dict [list CONFIG.FREQ_HZ {100000000}] [get_pins zynq_ultra_ps_e_0/pl_clk0]

# Conectar peripheral_aresetn
connect_bd_intf_net proc_sys_reset_0/peripheral_aresetn zynq_ultra_ps_e_0/proc_sys_reset

# Crear puertos externos para los flujos que no van a otra IP
make_bd_intf_pins_external -interface uart_axi/m_axis_rx -filter IP -instance uart_axi
set_property -dict [list CONFIG.FREQ_HZ {100000000}] [get_pins uart_axi/m_axis_rx]
make_bd_intf_pins_external -interface crc_axi/s_axis_x -filter IP -instance crc_axi
set_property -dict [list CONFIG.FREQ_HZ {100000000}] [get_pins crc_axi/s_axis_x]

# Crear puertos externos para los conduits
make_bd_pins_external -pin uart_axi/txd -filter IP -instance uart_axi
make_bd_pins_external -pin crc_axi/rxd -filter IP -instance crc_axi

# Asignar direcciones a las IP en el mapa de M_AXI_HPM0_FPD
assign_bd_address -interface axi -addr 0x00000000 [get_ips uart_axi]
assign_bd_address -interface axi -addr 0x01000000 [get_ips crc_axi]

# Validar diseño sin errores
validate_bd_design

# Exportar diseño a un archivo de proyecto
export_project -file libro_fpga.xpr -ip_repo $repo -force
