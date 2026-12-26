# Abrir Vivado
source /usr/Xilinx/Vivado/2024.2/settings64.sh

# Crear un nuevo proyecto
create_project kv260_design -part xck26-sfvc784-2LV-c

# Establecer parámetros del proyecto
set_param general.maxThreads 4

# Abrir el proyecto
open_project kv260_design

# Crear el bloque zynq_ultra_ps_e con apply_board_preset
create_bd_design -name zynq_ultra_ps_e
add_bd_intf_pin -dv150i {ps2axi} -pv [get_bd_pins ps2axi/PS_M_AXI]
apply_board_preset -board_part xilinx.com:kv260_som:part0:1.4

# Crear el bloque M_AXI_HPM0_FPD de 32 bits
create_bd_intf_port -name M_AXI_HPM0_FPD -type axi_master -where {0..31} [get_bd_pins M_AXI_HPM0_FPD/AXIM_AWADDR]
create_bd_intf_pin -dv150i {pl_clk0} -pv [get_bd_pins pl_clk0/pl_clk0]

# Crear el bloque libro-fpga:libro:soc_axi:1.0
create_bd_ip -library libro -ip_type hdl libro/soc_axi/1.0
set_property -dict [list CONFIG.PICORV32.NUM_OF_PINS 19] [get_bd_cells /soc_axi]
set_property -dict [list CONFIG.S_AXI_ACLK {pl_clk0}] [get_bd_pins /soc_axi/aclk]
set_property -dict [list CONFIG.S_AXI_ARESETN {Processor_System_Reset/reset_n}] [get_bd_pins /soc_axi/aresetn]

# Conectar la IP al PS mediante AXI SmartConnect
create_bd_intf_pin -dv150i {s_axi} -pv [get_bd_pins s_axi/s_axi]
connect_bd_intf_net -intf_net ps2axi_s_axi [get_bd_intf_pins ps2axi/PS_M_AXI] [get_bd_intf_pins /soc_axi/s_axi]

# Crear el bloque AXI4-Stream Data FIFO de 512 palabras
create_bd_ip -library ip -ip_type hdl xilinx.com:ip:axis_data_fifo_rtl:3.0
set_property -dict [list CONFIG.FIFO_DEPTH {512}] [get_bd_cells /axis_data_fifo_rtl]
set_property -dict [list CONFIG.M_AXIS_TDATA_WIDTH {32}] [get_bd_pins /axis_data_fifo_rtl/M_AXIS_TDATA]

# Conectar la IP al puerto externo
create_bd_intf_pin -dv150i {M_AXIS} -pv [get_bd_pins M_AXIS/M_AXIS]
connect_bd_intf_net -intf_net axis_data_fifo_rtl_M_AXIS [get_bd_intf_pins /axis_data_fifo_rtl/M_AXIS] [get_bd_intf_pins M_AXIS]

# Conectar la IP al puerto externo
set_property -dict [list CONFIG.FREQ_HZ {100000000}] [get_bd_pins pl_clk0/pl_clk0]

# Conectar el irq de la IP a pl_ps_irq0
create_bd_intf_pin -dv150i {irq} -pv [get_bd_pins irq/irq]
connect_bd_intf_net -intf_net soc_axi_irq [get_bd_intf_pins /soc_axi/irq] [get_bd_intf_pins pl_ps_irq0]

# Asignar la dirección del puerto externo
assign_bd_address -tree [get_bd_intf_pins M_AXIS]

# Validar el diseño
validate_bd_design
