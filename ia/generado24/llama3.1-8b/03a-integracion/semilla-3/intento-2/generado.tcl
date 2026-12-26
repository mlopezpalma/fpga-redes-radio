set_param general.maxThreads 4

# Obtener parámetros del comando
if {[llength $argv] != 2} {
    puts "Error: Debe proporcionar dos argumentos: la carpeta del repositorio de IP y la de salida."
    exit 1
}
set repo_ip [lindex $argv 0]
set output_dir [lindex $argv 1]

# Crear proyecto
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Agregar board_part
add_files -fileset sources_1 [glob -nocomplain -directory $repo_ip {kv260_som_board.tcl}]

# Crear diseño de bloques
create_bd_design -name kv260_design -part xck26-sfvc784-2LV-c

# Agregar bloques preset de la placa
add_files -fileset sources_1 [glob -nocomplain -directory $repo_ip {kv260_som_board.tcl}]

# Agregar zynq_ultra_ps_e
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:r2022_1 {zynq_ultra_ps_e_0}
set_property -dict [list CONFIG.PS_M_AXI_FPD_WIDTH {32} CONFIG.PS_CLK0_FREQ {100MHz}] $zynq_ultra_ps_e_0

# Agregar proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:r2021_2 {proc_sys_reset_0}

# Agregar SmartConnect para PS
set_smartconnect [create_bd_intf_ip -interface AXI4 {SmartConnect_0}]
set_property -dict [list CONFIG.S_AXI_WIDTH {32} CONFIG.S_AXI_DATA_WIDTH {32}] $smartconnect

# Agregar horner_axi
add_files -fileset sources_1 [glob -nocomplain -directory $repo_ip {horner_axi.xci}]
create_bd_intf_ip -interface AXI4 {horner_0}
set_property -dict [list CONFIG.S_AXI_WIDTH {32} CONFIG.S_AXI_DATA_WIDTH {32}] horner_0
apply_bd_automation -interface axi -name SmartConnect_1 -type ip -vlnv libro-fpga:libro:horner_axi:1.0 -to [get_bd_intf_pins M_AXI_HPM0_FPD]

# Agregar axi_dma
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:r2022_1 {axi_dma_0}
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {16} CONFIG.S2MM_DATA_WIDTH {16}] axi_dma_0

# Agregar SmartConnect para DMA
set_smartconnect [create_bd_intf_ip -interface AXI4 {SmartConnect_1}]
set_property -dict [list CONFIG.S_AXI_WIDTH {32} CONFIG.S_AXI_DATA_WIDTH {32}] $smartconnect

# Conectar DMA a PS
apply_bd_automation -interface axi -name SmartConnect_2 -type ip -vlnv xilinx.com:ip:axi_lite_sysace:1.0 -to [get_bd_intf_pins S_AXI_LITE]
apply_bd_automation -interface axi -name SmartConnect_3 -type ip -vlnv xilinx.com:ip:axis_s2mm:1.0 -to [get_bd_intf_pins M_AXIS_MM2S]
apply_bd_automation -interface axi -name SmartConnect_4 -type ip -vlnv xilinx.com:ip:axis_mm2s:1.0 -to [get_bd_intf_pins S_AXIS_S2MM]

# Conectar DMA a PS por SmartConnect
set_smartconnect [create_bd_intf_ip -interface AXI4 {SmartConnect_5}]
set_property -dict [list CONFIG.S_AXI_WIDTH {32} CONFIG.S_AXI_DATA_WIDTH {32}] $smartconnect
apply_bd_automation -interface axi -name SmartConnect_6 -type ip -vlnv xilinx.com:ip:axis_mm2s:1.0 -to [get_bd_intf_pins M_AXI_MM2S]
apply_bd_automation -interface axi -name SmartConnect_7 -type ip -vlnv xilinx.com:ip:axis_s2mm:1.0 -to [get_bd_intf_pins M_AXI_S2MM]

# Conectar DMA a PS
connect_bd_intf_net [get_bd_intf_pins M_AXIS_MM2S] [get_bd_intf_pins S_AXI_HP0_FPD]
connect_bd_intf_net [get_bd_intf_pins M_AXI_S2MM] [get_bd_intf_pins S_AXI_HP0_FPD]

# Agregar xlconcat para DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 {xlconcat_0}

# Conectar DMA a PS por xlconcat
connect_bd_intf_net [get_bd_intf_pins M_AXIS_MM2S] [get_bd_intf_pins xlconcat_0/In0]
connect_bd_intf_net [get_bd_intf_pins S_AXIS_S2MM] [get_bd_intf_pins xlconcat_0/In1]

# Asignar direcciones
assign_bd_address -tree {zynq_ultra_ps_e_0/pl_clk0 peripheral_aresetn}

# Validar diseño
validate_bd_design

# Guardar proyecto
save_bd_design
