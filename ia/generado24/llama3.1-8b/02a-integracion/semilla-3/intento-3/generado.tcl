set_param general.maxThreads 4

# Obtener parámetros del comando
set repo_dir [lindex $argv 0]
set output_dir [lindex $argv 1]

# Crear proyecto
create_project kv260_design -part xck26-sfvc784-2LV-c

# Agregar board_part a través de la interfaz de diseño de bloques
add_bd_design -design kv260_design -view design(kv260_design.bd)
set_property board_part "xilinx.com:kv260_som:part0:1.4" [get_bd_design]

# Agregar zynq_ultra_ps_e con configuración predefinida
apply_bd_automation -import_files [get_files zynq_ultra_ps_e.rtl] -flow {create_board_design} -interface pll -name pll_rst_gen -filter PLCRSTGEN

# Configurar M_AXI_HPM0_FPD de 32 bits
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32}] [get_bd_cells zynq_ultra_ps_e]

# Configurar pl_clk0 a 100 MHz
set_property -dict [list CONFIG.pl_clk0_FREQ {100.000000} ] [get_bd_cells zynq_ultra_ps_e]

# Habilitar pl_ps_irq0
set_property -dict [list CONFIG.pl_ps_irq0_ENABLE {1}] [get_bd_cells zynq_ultra_ps_e]

# Agregar proc_sys_reset
apply_bd_automation -import_files [get_files proc_sys_reset.v] -flow {create_board_design} -interface rst -name rst -filter RSTGEN

# Agregar SmartConnect
apply_bd_automation -import_files [get_files smartconnect_0.v] -flow {create_board_design} -interface pcie -name pcie -filter PCIE

# Configurar mac_0 con libro-fpga:libro:mac_axi:1.0
set_property -dict [list CONFIG.mac_0_IP_NAME {mac_axi} CONFIG.mac_0_IP_VERSION {1.0}] [get_bd_cells mac_0]

# Configurar s_axi a M_AXI_HPM0_FPD
apply_bd_automation -import_files [get_files smartconnect_0.v] -flow {create_board_design} -interface pcie -name pcie -filter PCIE -argspec {s_axi_name M_AXI_HPM0_FPD}

# Configurar aclk y aresetn de pl_clk0
set_property -dict [list CONFIG.aclk_FREQ {100.000000} ] [get_bd_cells mac_0]
set_property -dict [list CONFIG.aregsel {peripheral_aresetn}] [get_bd_cells mac_0]

# Agregar axi_dma sin Scatter Gather
apply_bd_automation -import_files [get_files axi_dma.v] -flow {create_board_design} -interface dma -name dma -filter DMA

# Configurar MM2S de 32 bits a s_axis_ab
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {32}] [get_bd_cells dma]

# Configurar S2MM de 64 bits desde m_axis_acc
apply_bd_automation -import_files [get_files axis_subset_converter.v] -flow {create_board_design} -interface converter -name converter -filter CONVERTER

set_property -dict [list CONFIG.S2MM_DATA_WIDTH {64}] [get_bd_cells dma]
set_property -dict [list CONFIG.S2MM_RESET_POLARITY {0}] [get_bd_cells dma]

# Configurar maestros del DMA a S_AXI_HP0_FPD
apply_bd_automation -import_files [get_files smartconnect_1.v] -flow {create_board_design} -interface pcie -name pcie -filter PCIE -argspec {s_axi_name S_AXI_HP0_FPD}

# Configurar interrupciones del DMA a pl_ps_irq0
apply_bd_automation -import_files [get_files xlconcat.v] -flow {create_board_design} -interface concat -name concat -filter CONCAT

set_property -dict [list CONFIG.S_AXI_LITE_ENABLE {1}] [get_bd_cells dma]
set_property -dict [list CONFIG.pl_ps_irq0_ENABLE {1}] [get_bd_cells zynq_ultra_ps_e]

# Asignar direcciones
assign_bd_address -interface s_axi_hp0_fpd -base 0x40000000

# Validar diseño
validate_bd_design

# Guardar proyecto en la carpeta de salida
set output_dir [file normalize $output_dir]
save_bd_design -force -directory $output_dir
