set_param general.maxThreads 4

# Definir variables
set ip_repo [lindex $argv 0]
set proj_dir [lindex $argv 1]

# Crear proyecto
create_project -force kv260_fpga $proj_dir -part xck26-sfvc784-2LV-c

# Agregar repositorio de IP
read_ip $ip_repo/libro-fpga/libro/uart_axi/1.0
read_ip $ip_repo/libro-fpga/libro/crc_axi/1.0

# Crear sub-designs
create_bd_design "kv260_fpga"

# Incluir IPs en el diseño
set uart [get_filesets -srcset sources_1]
add_files -norecurse $uart
update_compile_order -fileset $uart

set crc [get_filesets -srcset sources_1]
add_files -norecurse $crc
update_compile_order -fileset $uart

# Configurar la placa Zynq Ultra PS E
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0
apply_bd_automation -rule xil_default_loc_tcl -config {board_part www.xilinx.com:kv260_som:part0:1.4} [get_bd_cells zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.PCW_PL_DEFAULT_X_PFU_COUNT {8} CONFIG.PCW_PLório_XPFU_COUNT_PER_SLICE {2}] [get_files ${proj_dir}/kv260_fpga.srcs/sources_1/bd/kv260_fpga/kv260_fpga.bd]

# Configurar el reloj
create_bd_pin -dir O -type clk pl_clk0
set_property -dict [list CONFIG.FREQ_HZ {100000000}] [get_bd_ports pl_clk0]
make_bd_pins_external [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]

# Conectar UART y CRC
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {3}] [get_bd_cells axi_interconnect_0]
make_bd_pins_external [get_bd_pins axi_interconnect_0/S00_AXI]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 gpio_0
set_property -dict [list CONFIG.C_GPIO_WIDTH {1} CONFIG.C_GPIO_OUPUT_VALUE {0x0}] [get_bd_cells gpio_0]
make_bd_pins_external [get_bd_pins gpio_0/S_AXI]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_timer:2.0 timer_0
set_property -dict [list CONFIG.C_M_AXI_DATA_WIDTH {32}] [get_bd_cells timer_0]
make_bd_pins_external [get_bd_pins timer_0/S_AXI]

# Conectar UART a la interconexión
create_bd_intf_net -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 axi_interconnect_0/M00_AXI
create_bd_pin -dir O -type axilite s_axis_x
make_bd_pins_external [get_bd_pins axi_interconnect_0/S00_AXI]
connect_bd_intf_net -intfnet axi_interconnect_0/M00_AXI -master s_axis_x

# Conectar CRC a la interconexión
create_bd_intf_net -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 axi_interconnect_0/M01_AXI
create_bd_pin -dir O -type axilite m_axis_x
make_bd_pins_external [get_bd_pins axi_interconnect_0/S01_AXI]
connect_bd_intf_net -intfnet axi_interconnect_0/M01_AXI -master m_axis_x

# Conectar UART y CRC a la interconexión
create_bd_pin -dir O -type axis s_axis_tx
make_bd_pins_external [get_bd_pins uart_axi_0/s_axis]
connect_bd_intf_net -intfnet axi_interconnect_0/S00_AXI -master s_axis_tx

create_bd_pin -dir I -type axis m_axis_rx
make_bd_pins_external [get_bd_pins uart_axi_0/m_axis]
connect_bd_intf_net -intfnet axi_interconnect_0/M00_AXI -slave m_axis_rx

# Conectar CRC a UART
connect_bd_intf_net -intfnet axi_interconnect_0/S01_AXI -master s_axis_x

# Conectar la interrupción
create_bd_pin -dir O -type interrupt irq
make_bd_pins_external [get_bd_pins uart_axi_0/irq]
set_property -dict [list CONFIG.C_IS_CASCADE_DISABLE_ALLOWED {true}] [get_bd_cells zynq_ultra_ps_e_0]
connect_bd_net -net axi_interconnect_0/s00_axis irq

# Conectar el reloj a la interconexión
create_bd_pin -dir O -type clk pl_ps_clk
make_bd_pins_external [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net -net axi_interconnect_0/aclk pl_ps_clk

# Conectar el reset a la interconexión
create_bd_pin -dir O -type rst pl_resetn
make_bd_pins_external [get_bd_pins zynq_ultra_ps_e_0/pl_reset_n]
connect_bd_net -net axi_interconnect_0/aresetn pl_resetn

# Conectar la interconexión a los puertos externos
make_bd_intf_pins_external [get_bd_intf_pins axi_interconnect_0/M02_AXI]

# Asignar direcciones de memoria
assign_bd_address -offset 0x40000000 -range 0x10000000 -mode Slave [get_bd_addr_segs zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]

# Validar el diseño
validate_bd_design

# Guardar el diseño
save_bd_design
