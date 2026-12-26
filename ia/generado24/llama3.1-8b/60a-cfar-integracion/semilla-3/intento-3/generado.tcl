# Abrir o crear un proyecto
open_project -reset kria_kv260_project

# Establecer el número máximo de hilos a utilizar
set_param general.maxThreads 4

# Crear un bloque Zynq Ultra PS con la placa KV260 seleccionada en el proyecto
create_bd_design -name zynq_ultra_ps_e -part xck26-sfvc784-2LV-c

# Configurar M_AXI_HPM0_FPD a 32 bits
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32} CONFIG.M_AXI_HPM0_FPD_DATA_WIDTH {32}] [get_bd_cells zynq_ultra_ps_e/M_AXI_HPM0_FPD]

# Configurar pl_clk0 a 100 MHz
set_property -dict [list CONFIG.pl_clk0_FREQ {100.000000} CONFIG.pl_clk0_PHASE {0.000000}] [get_bd_cells zynq_ultra_ps_e/pl_clk0]

# Crear un bloque de reset para el PS
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.1 proc_sys_reset

# Conectar el bloque de reset al PS
connect_bd_net [get_bd_pins zynq_ultra_ps_e/proc_sys_reset_aresetn] [get_bd_pins zynq_ultra_ps_e/a_resetn]

# Crear un bloque smartconnect para conectar los esclavos AXI4-Lite al PS
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.0 zynq_ultra_ps_e/smartconnect_0

# Conectar el bloque de smartconnect al PS y a los esclavos AXI4-Lite
connect_bd_net [get_bd_pins zynq_ultra_ps_e/axi_aclk] [get_bd_pins zynq_ultra_ps_e/smartconnect_0/m_axi_awaddr]
connect_bd_net [get_bd_pins zynq_ultra_ps_e/axi_aclk] [get_bd_pins zynq_ultra_ps_e/smartconnect_0/m_axi_awvalid]
connect_bd_net [get_bd_pins zynq_ultra_ps_e/axi_aclk] [get_bd_pins zynq_ultra_ps_e/smartconnect_0/m_axi_wdata]
connect_bd_net [get_bd_pins zynq_ultra_ps_e/axi_aclk] [get_bd_pins zynq_ultra_ps_e/smartconnect_0/m_axi_wvalid]

# Crear un bloque libro-fpga:libro:cfar_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:cfar_axi:1.0 cfar_axi

# Configurar el bloque de CFAR AXI a 48 bits en s_axis_esp, 8 bits en m_axis_det y 16 bits en m_axis_ocu
set_property -dict [list CONFIG.s_axis_esp_WIDTH {48} CONFIG.m_axis_det_WIDTH {8} CONFIG.m_axis_ocu_WIDTH {16}] [get_bd_cells cfar_axi]

# Crear un bloque axi_dma sin Scatter Gather con MM2S de 64 bits a s_axis_esp
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:3.0 axi_dma_0

# Configurar el bloque de DMA a 64 bits en MM2S y 16 bits en S2MM con tlast en cada máscara
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {64} CONFIG.S2MM_DATA_WIDTH {16}] [get_bd_cells axi_dma_0]

# Crear un bloque axis_subset_converter de 8 a 6 bytes
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:3.1 axis_subset_converter_0

# Conectar el bloque de DMA al bloque de CFAR AXI y al bloque de subset converter
connect_bd_net [get_bd_pins cfar_axi/s_axis_esp_tdata] [get_bd_pins axi_dma_0/MM2S_TDATA]
connect_bd_net [get_bd_pins cfar_axi/m_axis_ocu_tdata] [get_bd_pins axis_subset_converter_0/S_AXIS_TDATA]

# Crear un bloque de FIFO para el m_axis_det
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo:2.1 axis_data_fifo_0

# Configurar el bloque de FIFO a 64 palabras
set_property -dict [list CONFIG.M_AXIS_DATA_WIDTH {64} CONFIG.M_AXIS_DEPTH {64}] [get_bd_cells axis_data_fifo_0]

# Crear un puerto externo para el M_AXIS del bloque de FIFO
create_bd_port -dir O -type AXI_M_AXIS M_AXIS

# Conectar el bloque de FIFO al puerto externo
connect_bd_net [get_bd_pins axis_data_fifo_0/M_AXIS_TDATA] [get_bd_ports M_AXIS]

# Crear un bloque xlconcat para las interrupciones
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

# Configurar el bloque de concat a 8 bits en pl_ps_irq0
set_property -dict [list CONFIG.NUM_PORTS {8}] [get_bd_cells xlconcat_0]

# Conectar el bloque de concat al PS y a los esclavos AXI4-Lite
connect_bd_net [get_bd_pins zynq_ultra_ps_e/pl_ps_irq0] [get_bd_pins xlconcat_0/IN0]
connect_bd_net [get_bd_pins cfar_axi/m_axis_det_tdata] [get_bd_pins xlconcat_0/IN1]

# Asignar direcciones a los bloques
assign_bd_address -interface axi -offset 0x00000000 [get_bd_cells zynq_ultra_ps_e/S_AXI_HP0_FPD]
assign_bd_address -interface axi -offset 0x10000000 [get_bd_cells cfar_axi]

# Validar el diseño sin errores ni avisos críticos
validate_bd_design -design zynq_ultra_ps_e -lint only -fixup all

report_utilization -file utilization_report.txt
