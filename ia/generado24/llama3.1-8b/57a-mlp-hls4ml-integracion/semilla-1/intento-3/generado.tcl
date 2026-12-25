# Configuración general
set_param general.maxThreads 4

# Crear nuevo diseño
create_bd_design -name zynq_ultra_ps_e

# Agregar bloque zynq_ultra_ps_e al diseño
add_bd_cell /zynq_ultra_ps_e

# Configurar la parte del diseño
set_property SEVERITY {INFO} [get_bd_cells /zynq_ultra_ps_e]
set_property part xilinx.com:kv260_som:part0:1.4 [get_bd_cells /zynq_ultra_ps_e]

# Configuración del bloque zynq_ultra_ps_e
set_property -dict [list CONFIG.PS7_M_AXI_HPM0_FPD_WIDTH {32} \
                    CONFIG.PL_CLK0_FREQ {100000000} \
                    CONFIG.PL_PS_IRQ0 {1}] [get_bd_cells /zynq_ultra_ps_e]

# Crear bloque proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.7.0 proc_sys_reset

# Conectar el bloque proc_sys_reset al PS
connect_bd_net [get_bd_pins /zynq_ultra_ps_e/ps7_reset_0] [get_bd_pins /proc_sys_reset/slowest_sync_clk]

# Crear bloque smartconnect entre el PS y los esclavos AXI4-Lite
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.5.1 smartconnect

# Configuración del bloque smartconnect
set_property -dict [list CONFIG.S_AXI_HP0_FPD_WIDTH {32} \
                    CONFIG.M_AXI_HPM0_FPD_WIDTH {32}] [get_bd_cells /smartconnect]

# Conectar el bloque smartconnect al PS y a los esclavos AXI4-Lite
connect_bd_net [get_bd_pins /zynq_ultra_ps_e/ps7_axi_m_axi_hp0_fpd] [get_bd_pins /smartconnect/M_AXI_HPM0_FPD]
connect_bd_net [get_bd_pins /zynq_ultra_ps_e/ps7_axi_m_axi_hpm0_fpd] [get_bd_pins /smartconnect/M_AXI_HPM0_FPD]

# Crear bloque libro-fpga:libro:mlp_hls4ml_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:mlp_hls4ml_axi:1.0 mlp_hls4ml_axi

# Configuración del bloque mlp_hls4ml_axi
set_property -dict [list CONFIG.S_AXIS_X_WIDTH {320} \
                    CONFIG.M_AXIS_Z_WIDTH {216}] [get_bd_cells /mlp_hls4ml_axi]

# Conectar el bloque mlp_hls4ml_axi al PS y a los esclavos AXI4-Lite
connect_bd_net [get_bd_pins /zynq_ultra_ps_e/ps7_axi_m_axi_hp0_fpd] [get_bd_pins /mlp_hls4ml_axi/M_AXIS_X]
connect_bd_net [get_bd_pins /smartconnect/S_AXI_HP0_FPD] [get_bd_pins /mlp_hls4ml_axi/S_AXIS_X]

# Crear bloque axi_dma sin Scatter Gather
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:2.17.21 axi_dma

# Configuración del bloque axi_dma
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {64} \
                    CONFIG.S2MM_DATA_WIDTH {64}] [get_bd_cells /axi_dma]

# Conectar el bloque axi_dma al PS y a los esclavos AXI4-Lite
connect_bd_net [get_bd_pins /zynq_ultra_ps_e/ps7_axi_m_axi_hp0_fpd] [get_bd_pins /axi_dma/M_AXI_MM2S]
connect_bd_net [get_bd_pins /smartconnect/S_AXI_HP0_FPD] [get_bd_pins /axi_dma/M_AXI_S2MM]

# Crear bloque axis_dwidth_converter de 8 a 40 bytes delante de s_axis_x
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:2.1.14 axis_dwidth_converter_0

# Configuración del bloque axis_dwidth_converter_0
set_property -dict [list CONFIG.S_AXIS_WIDTH {8} \
                    CONFIG.M_AXIS_WIDTH {40}] [get_bd_cells /axis_dwidth_converter_0]

# Conectar el bloque axis_dwidth_converter_0 al PS y a los esclavos AXI4-Lite
connect_bd_net [get_bd_pins /mlp_hls4ml_axi/S_AXIS_X] [get_bd_pins /axis_dwidth_converter_0/s_axis]
connect_bd_net [get_bd_pins /axi_dma/M_AXI_MM2S] [get_bd_pins /axis_dwidth_converter_0/m_axis]

# Crear bloque axis_dwidth_converter de 27 a 8 bytes detrás de m_axis_z
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:2.1.14 axis_dwidth_converter_1

# Configuración del bloque axis_dwidth_converter_1
set_property -dict [list CONFIG.S_AXIS_WIDTH {27} \
                    CONFIG.M_AXIS_WIDTH {8}] [get_bd_cells /axis_dwidth_converter_1]

# Conectar el bloque axis_dwidth_converter_1 al PS y a los esclavos AXI4-Lite
connect_bd_net [get_bd_pins /mlp_hls4ml_axi/M_AXIS_Z] [get_bd_pins /axis_dwidth_converter_1/s_axis]
connect_bd_net [get_bd_pins /axi_dma/M_AXI_S2MM] [get_bd_pins /axis_dwidth_converter_1/m_axis]

# Crear bloque xlconcat para interrupciones
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1.3 xlconcat

# Configuración del bloque xlconcat
set_property -dict [list CONFIG.NUM_PORTS {1}] [get_bd_cells /xlconcat]

# Conectar el bloque xlconcat al PS y a los esclavos AXI4-Lite
connect_bd_net [get_bd_pins /zynq_ultra_ps_e/ps7_axi_m_axi_hp0_fpd] [get_bd_pins /xlconcat/InT]
connect_bd_net [get_bd_pins /proc_sys_reset/interrupt] [get_bd_pins /xlconcat/InT]

# Asignar direcciones a las IP
assign_bd_address -tree [get_bd_design]

# Validar el diseño sin errores ni avisos críticos
validate_bd_design -design_name zynq_ultra_ps_e -runs {Synthesis}

# Guardar el proyecto con el nombre "zynq_ultra_ps_e"
set_project_property ProjectName "zynq_ultra_ps_e"

# Salir del script Tcl
exit
