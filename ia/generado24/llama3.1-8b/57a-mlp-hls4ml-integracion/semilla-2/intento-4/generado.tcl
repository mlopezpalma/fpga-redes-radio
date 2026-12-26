# Crear un nuevo proyecto
create_project -name kria_kv260_prj -force

# Abrir el proyecto creado
open_project kria_kv260_prj.xpr

# Establecer el número máximo de hilos a 4
set_param general.maxThreads 4

# Crear el bloque zynq_ultra_ps_e con el preset de la placa
create_bd_design -name zynq_ultra_ps_e
set_property part xilinx.com:kv260_som:part0:1.4 [get_bd_cells /zynq_ultra_ps_e]

# Configurar M_AXI_HPM0_FPD a 32 bits
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32}] [get_bd_cells /zynq_ultra_ps_e/M_AXI_HPM0_FPD]

# Configurar pl_clk0 a 100 MHz
set_property -dict [list CONFIG.PL_CLK0_FREQ {100000000}] [get_bd_cells /zynq_ultra_ps_e/pl_clk0]

# Crear un xlconcat para conectar las interrupciones al PS
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 -path "/zynq_ultra_ps_e" xlconcat_0
set_property SEVERITY {Info Warning} [get_bd_cells /zynq_ultra_ps_e/xlconcat_0]

# Crear un proc_sys_reset para configurar el reset del PS
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 -path "/zynq_ultra_ps_e" proc_sys_reset_0
set_property SEVERITY {Info Warning} [get_bd_cells /zynq_ultra_ps_e/proc_sys_reset_0]

# Crear un smartconnect para conectar el PS con los esclavos AXI4-Lite
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.3 -path "/zynq_ultra_ps_e" smartconnect_0
set_property SEVERITY {Info Warning} [get_bd_cells /zynq_ultra_ps_e/smartconnect_0]

# Crear un libro-fpga:libro:mlp_hls4ml_axi:1.0 con la siguiente configuración:
create_bd_cell -type ip -vlnv libro-fpga:libro:mlp_hls4ml_axi:1.0 -path "/zynq_ultra_ps_e" mlp_hls4ml_axi_0
set_property SEVERITY {Info Warning} [get_bd_cells /zynq_ultra_ps_e/mlp_hls4ml_axi_0]
set_property CONFIG.S_AXIS_X_WIDTH {320} [get_bd_cells /zynq_ultra_ps_e/mlp_hls4ml_axi_0/S_AXIS_X]
set_property CONFIG.M_AXIS_Z_WIDTH {216} [get_bd_cells /zynq_ultra_ps_e/mlp_hls4ml_axi_0/M_AXIS_Z]

# Crear un axis_dwidth_converter de 8 a 40 bytes delante de s_axis_x
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:2.1 -path "/zynq_ultra_ps_e" axis_dwidth_converter_0
set_property SEVERITY {Info Warning} [get_bd_cells /zynq_ultra_ps_e/axis_dwidth_converter_0]
set_property CONFIG.S_AXIS_DWIDTH {8} [get_bd_cells /zynq_ultra_ps_e/axis_dwidth_converter_0/S_AXIS]
set_property CONFIG.M_AXIS_DWIDTH {40} [get_bd_cells /zynq_ultra_ps_e/axis_dwidth_converter_0/M_AXIS]

# Crear un axis_dwidth_converter de 27 a 8 bytes detrás de m_axis_z
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:2.1 -path "/zynq_ultra_ps_e" axis_dwidth_converter_1
set_property SEVERITY {Info Warning} [get_bd_cells /zynq_ultra_ps_e/axis_dwidth_converter_1]
set_property CONFIG.S_AXIS_DWIDTH {27} [get_bd_cells /zynq_ultra_ps_e/axis_dwidth_converter_1/S_AXIS]
set_property CONFIG.M_AXIS_DWIDTH {8} [get_bd_cells /zynq_ultra_ps_e/axis_dwidth_converter_1/M_AXIS]

# Crear un axi_dma sin Scatter Gather con la siguiente configuración:
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:2.1 -path "/zynq_ultra_ps_e" axi_dma_0
set_property SEVERITY {Info Warning} [get_bd_cells /zynq_ultra_ps_e/axi_dma_0]
set_property CONFIG.MM2S_DATA_WIDTH {64} [get_bd_cells /zynq_ultra_ps_e/axi_dma_0/MM2S]
set_property CONFIG.S2MM_DATA_WIDTH {64} [get_bd_cells /zynq_ultra_ps_e/axi_dma_0/S2MM]

# Conectar los datos del mlp_hls4ml_axi con el axi_dma
connect_bd_net -net [get_bd_nets /zynq_ultra_ps_e/mlp_hls4ml_axi_0/M_AXIS_Z] [get_bd_pins /zynq_ultra_ps_e/axi_dma_0/S2MM]

# Conectar los datos del axis_dwidth_converter_0 con el mlp_hls4ml_axi
connect_bd_net -net [get_bd_nets /zynq_ultra_ps_e/axis_dwidth_converter_0/M_AXIS] [get_bd_pins /zynq_ultra_ps_e/mlp_hls4ml_axi_0/S_AXIS_X]

# Conectar los datos del mlp_hls4ml_axi con el axis_dwidth_converter_1
connect_bd_net -net [get_bd_nets /zynq_ultra_ps_e/mlp_hls4ml_axi_0/M_AXIS_Z] [get_bd_pins /zynq_ultra_ps_e/axis_dwidth_converter_1/S_AXIS]

# Conectar los datos del axis_dwidth_converter_1 con el axi_dma
connect_bd_net -net [get_bd_nets /zynq_ultra_ps_e/axis_dwidth_converter_1/M_AXIS] [get_bd_pins /zynq_ultra_ps_e/axi_dma_0/MM2S]

# Conectar los datos del M_AXI_MM2S y M_AXI_S2MM con el S_AXI_HP0_FPD
connect_bd_net -net [get_bd_nets /zynq_ultra_ps_e/axi_dma_0/M_AXI_MM2S] [get_bd_pins /zynq_ultra_ps_e/zynq_ultra_ps_e/S_AXI_HP0_FPD/M_AXI_MM2S]
connect_bd_net -net [get_bd_nets /zynq_ultra_ps_e/axi_dma_0/M_AXI_S2MM] [get_bd_pins /zynq_ultra_ps_e/zynq_ultra_ps_e/S_AXI_HP0_FPD/M_AXI_S2MM]

# Conectar las interrupciones del PS con el xlconcat
connect_bd_net -net [get_bd_nets /zynq_ultra_ps_e/pl_ps_irq0] [get_bd_pins /zynq_ultra_ps_e/xlconcat_0/In0]
connect_bd_net -net [get_bd_nets /zynq_ultra_ps_e/pl_ps_irq1] [get_bd_pins /zynq_ultra_ps_e/xlconcat_0/In1]

# Asignar la dirección del M_AXI_HPM0_FPD
assign_bd_address -interface m_axi -addr 0x40000000 [get_bd_cells /zynq_ultra_ps_e/M_AXI_HPM0_FPD]

# Validar el diseño sin errores ni avisos críticos
validate_bd_design -design zynq_ultra_ps_e -report_error false -report_warning false

# Salir del modo de edición de bloques
exit_bd_design
