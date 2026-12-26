# Abrir o crear un nuevo proyecto en Vivado
open_project -source {/path/a/tu/proyecto.xpr}

# Establecer parámetros generales
set_param general.maxThreads 4

# Crear una instancia del bloque zynq_ultra_ps_e con el preset de la placa
create_bd_design -name my_design
add_files [glob -nocomplain -directory ./srcs/verilog/hw designs/zynq_ultra_ps_e/xck26-sfvc784-2LV-c/board_part.xilinx.com_kv260_som_part0_1.4/]

# Configurar el bloque zynq_ultra_ps_e
set_property -dict [list CONFIG.PS_MASTER_AXI_DATA_WIDTH {32} \
                     CONFIG.PS_MASTER_AXI_ADDR_WIDTH {32} \
                     CONFIG.PL_CLK0_FREQ {100000000} \
                     CONFIG.M00_AXI_FPD {1}] [get_bd_cells zynq_ultra_ps_e_0]

# Crear un bloque de reset
proc_sys_reset -name sys_rst

# Conectar el PS con los esclavos AXI4-Lite a través de smartconnect
smartconnect -from [get_bd_intf_pins ps7/S_AXI] -to [get_bd_intf_pins libro_fpga:libro:mac_doble_axi_0/M00_AXI]

# Crear una instancia de la IP mac_doble_axi
create_bd_cell -type ip -vlnv libro-fpga:libro:mac_doble_axi:1.0 mac_doble_axi_0

# Configurar el bloque mac_doble_axi
set_property -dict [list CONFIG.S_AXIS_TRIO_TUSER_WIDTH {1} \
                     CONFIG.S_AXIS_TRIO_TLAST_WIDTH {1} \
                     CONFIG.M_AXIS_Y_WIDTH {16}] [get_bd_cells mac_doble_axi_0]

# Crear un bloque de DMA sin Scatter Gather
axi_dma -name dma_0 -m00_axis_subset_converter subset_converter_0

# Conectar el M_AXI_MM2S al S_AXI_HP0_FPD
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M00_AXI] [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD]

# Crear un bloque de subset_converter para tomar los 3 bytes bajos del S_AXIS_TRIO
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter_rtl:2.1 subset_converter_0

# Conectar el S_AXIS_TRIO al subset_converter
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S00_AXI] [get_bd_intf_pins subset_converter_0/M_AXIS]

# Crear un bloque de subset_converter para tomar tuser del bit 24 del S_AXIS_TRIO
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter_rtl:2.1 subset_converter_1

# Conectar el S_AXIS_TRIO al subset_converter
connect_bd_intf_net [get_bd_intf_pins mac_doble_axi_0/S_AXIS_TRIO] [get_bd_intf_pins subset_converter_1/M_AXIS]

# Configurar los subset_converters para tomar los 3 bytes bajos y tuser del bit 24
set_property -dict [list CONFIG.M_AXIS_WIDTH {32} \
                     CONFIG.TUSER_WIDTH {1}] [get_bd_cells subset_converter_0]
set_property -dict [list CONFIG.M_AXIS_WIDTH {8} \
                     CONFIG.TUSER_WIDTH {1}] [get_bd_cells subset_converter_1]

# Crear un bloque de DMA sin Scatter Gather para el S2MM
axi_dma -name dma_1 -m00_axis_subset_converter subset_converter_2

# Conectar el M_AXI_S2MM al S_AXI_HP0_FPD
connect_bd_intf_net [get_bd_intf_pins axi_dma_1/M00_AXI] [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD]

# Crear un bloque de subset_converter para tomar los 16 bits del M_AXIS_Y
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter_rtl:2.1 subset_converter_3

# Conectar el M_AXIS_Y al subset_converter
connect_bd_intf_net [get_bd_intf_pins mac_doble_axi_0/M_AXIS_Y] [get_bd_intf_pins subset_converter_3/M_AXIS]

# Crear un bloque de xlconcat para interrupciones
xlconcat -name irq_concat

# Conectar los señales de interrupción a la xlconcat
connect_bd_net [get_bd_nets mac_doble_axi_0/INTR] [get_bd_pins irq_concat/DIN]
connect_bd_net [get_bd_nets axi_dma_0/INTR] [get_bd_pins irq_concat/DIN]

# Configurar la xlconcat para conectar a pl_ps_irq0
set_property -dict [list CONFIG.NUM_PORTS {2}] [get_bd_cells irq_concat]
set_property -dict [list CONFIG.INTERRUPT_NAME {pl_ps_irq0}] [get_bd_cells zynq_ultra_ps_e_0]

# Asignar direcciones al diseño
assign_bd_address

# Validar el diseño sin errores ni avisos críticos
validate_bd_design -design my_design -lint_only true
