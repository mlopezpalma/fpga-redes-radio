# Configuración inicial
set_param general.maxThreads 4

# Abrir la plataforma KV260
source ../ip_dir/libro-fpga/libraries/tcl/zynq_ultra_ps_e.tcl
create_bd_design -name kv260_design
make_wrapper -files [get_files ../kv260_som.xsa] -top kv260_design -wrapper_file_output wrapper_kv260_design

# Agregar el bloque zynq_ultra_ps_e con apply_board_preset
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:2.1.10 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS_S_AXI_DATA_WIDTH {32} \
                    CONFIG.PS_S_AXI_ADDR_WIDTH {32} \
                    CONFIG.MMCM_CLKFB_CTRL0 {100000000} \
                    CONFIG.MMCM_CLKOUT0_DIVISOR {10}] $zynq_ultra_ps_e_0

# Agregar la IP SDRAM AXI
create_bd_cell -type ip -vlnv libro-fpga:libro:sdram_axi:1.0 sdram_axi_0
set_property -dict [list CONFIG.S_AXI_DATA_WIDTH {64} \
                    CONFIG.S_AXI_ADDR_WIDTH {32} \
                    CONFIG.C_S_AXI_ID_WIDTH {0}] $sdram_axi_0

# Conectar la SDRAM AXI a la Zynq UltraPS
connect_bd_net [get_bd_addr_wr -of_objects [get_bd_cells sdram_axi_0]] [get_bd_addr_wr -of_objects [get_bd_cells zynq_ultra_ps_e_0]]

# Agregar el puerto M_AXI_HPM0_FPD de 32 bits
create_bd_intf_port -vlnv xilinx.com:interface:m_axi_ralib:1.0 M_AXI_HPM0_FPD

# Conectar la SDRAM AXI a los puertos externos (SDRAM)
connect_bd_net [get_bd_addr_wr -of_objects [get_bd_cells sdram_axi_0]] sd_dq_i
connect_bd_net [get_bd_addr_wr -of_objects [get_bd_cells sdram_axi_0]] sd_dq_o
connect_bd_net [get_bd_addr_wr -of_objects [get_bd_cells sdram_axi_0]] sd_dq_oe

# Agregar el puerto s_axis_pet de 64 bits
create_bd_intf_port -vlnv xilinx.com:interface:s_axis_ralib:1.0 s_axis_pet

# Agregar el puerto m_axis_lec de 32 bits sin TLAST
create_bd_intf_port -vlnv xilinx.com:interface:m_axis_ralib:1.0 m_axis_lec

# Conectar los puertos AXI a la lógica externa
connect_bd_net [get_bd_addr_wr -of_objects [get_bd_cells sdram_axi_0]] s_axis_pet
connect_bd_net [get_bd_addr_rd -of_objects [get_bd_cells sdram_axi_0]] m_axis_lec

# Conectar el puerto M_AXI_HPM0_FPD a la Zynq UltraPS
connect_bd_intf_port -to [get_bd_intf_ports M_AXI_HPM0_FPD] [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]

# Configurar el reloj y la señal de reset para la SDRAM AXI
set_property -dict [list CONFIG.C_MCLK {100000000} \
                    CONFIG.C_S_AXI_ID_WIDTH {0}] $sdram_axi_0

# Conectar la señal de reset a la Zynq UltraPS
connect_bd_net [get_bd_pins sdram_axi_0/aresetn] [get_bd_pins zynq_ultra_ps_e_0/aresetn]

# Conectar la señal de interrupción (irq) de la SDRAM AXI a la Zynq UltraPS
connect_bd_net [get_bd_pins sdram_axi_0/irq] [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0]

# Asignar la dirección del puerto S_AXI
assign_bd_address -tree [get_bd_addr_wr -of_objects [get_bd_cells sdram_axi_0]]

# Validar el diseño
validate_bd_design

# Guardar el diseño
save_hw_design -flow custom kv260_design
