set_param general.maxThreads 4

# Establecer la carpeta del repositorio de IP y la de salida
set repo_dir [lindex $argv 0]
set output_dir [lindex $argv 1]

# Crear un proyecto para xck26-sfvc784-2LV-c con board_part xilinx.com:kv260_som:part0:1.4
create_project kv260_design - part {xck26-sfvc784-2LV-c} - toolflow {Vivado 2024.2}

# Abrir el diseño de bloques kv260 y agregar los componentes necesarios
open_bd design.bd
add_bd_cell -type ip zynq_ultra_ps_e
set_property -dict [list CONFIG.PS7_M_AXI_HPM0_FPD_WIDTH {32} CONFIG.PS7_PL_CLK0_FREQ {100MHz}] [get_bd_cells zynq_ultra_ps_e]
apply_bd_automation -interface clk -name auto_generated_mig7s_clk_wiz_0 -type locked -view pin1
set_property -dict [list CONFIG.pl_clk0 {100MHz} CONFIG.pl_ps_irq0 {1}] [get_bd_cells zynq_ultra_ps_e]

add_bd_cell -type ip proc_sys_reset
apply_bd_automation -interface reset -name auto_generated_proc_sys_reset_srst -type locked -view pin1

# Agregar SmartConnect para conectar horner_axi a M_AXI_HPM0_FPD
add_bd_ip -library fpga:libro:horner_axi:1.0 horner_0
apply_bd_automation -interface s_axi -name auto_generated_s_axi -type locked -view pin1
set_property -dict [list CONFIG.s_axi {M_AXI_HPM0_FPD}] [get_bd_cells horner_0]

# Agregar axi_dma con configuración específica
add_bd_ip -library xilinx.com:ip:axidma_r5:2.1 axi_dma_0
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {16} CONFIG.S2MM_DATA_WIDTH {16}] [get_bd_cells axi_dma_0]
apply_bd_automation -interface axis -name auto_generated_s_axis_x -type locked -view pin1
connect_bd_net [get_bd_pins axi_dma_0/S_AXIS_S2MM] [get_bd_pins horner_0/m_axis]

# Conectar S_AXI_LITE a SmartConnect
set_property -dict [list CONFIG.S_AXI {S_AXI_LITE}] [get_bd_cells axi_dma_0]
apply_bd_automation -interface s_axi -name auto_generated_s_axi -type locked -view pin1

# Conectar M_AXIS_MM2S y M_AXIS_S2MM a S_AXI_HP0_FPD del PS
set_property -dict [list CONFIG.M_AXI {M_AXI_HP0_FPD}] [get_bd_cells axi_dma_0]
apply_bd_automation -interface axis -name auto_generated_m_axis_mm2s -type locked -view pin1

# Conectar las interrupciones del DMA a pl_ps_irq0
add_bd_cell -type ip xlconcat
set_property -dict [list CONFIG.NUM_PORTS {2}] [get_bd_cells xlconcat]
connect_bd_net [get_bd_pins axi_dma_0/INT] [get_bd_pins xlconcat/I1]
connect_bd_net [get_bd_pins axi_dma_0/INT] [get_bd_pins xlconcat/I2]

# Asignar direcciones a los componentes
assign_bd_address -tree {horner_0} -type ip

# Validar el diseño y guardar
validate_bd_design
save_bd_design
