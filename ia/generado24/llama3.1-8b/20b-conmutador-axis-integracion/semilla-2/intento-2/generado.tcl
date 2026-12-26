# Configuración inicial
set_param general.maxThreads 4

# Crear un nuevo diseño de bloques
create_bd_design -name kv260_som

# Establecer la parte del dispositivo
set_part {xck26-sfvc784-2LV-c}

# Crear el bloque zynq_ultra_ps_e con apply_board_preset
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7 zynq_ultra_ps_e_0

# Conectar la prescaler clock a 100 MHz
set_property -dict [list CONFIG.PPS_CLK_FREQ {100000000} CONFIG.PPS_REF_CLK_FREQ {20000000}] $zynq_ultra_ps_e_0

# Crear el bloque conmutador AXI
create_bd_cell -type ip -vlnv libro-fpga:libro:conmutador_axi:1.0 conmutador_axi_0

# Conectar los pines de entrada y salida del conmutador
connect_bd_net [get_bd_pins conmutador_axi_0/s_axi_AWVALID] [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD_AWVALID]
connect_bd_net [get_bd_pins conmutador_axi_0/s_axi_AWREADY] [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD_AWREADY]
connect_bd_net [get_bd_pins conmutador_axi_0/s_axi_WDATA] [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD_WDATA]
connect_bd_net [get_bd_pins conmutador_axi_0/s_axi_WSTRB] [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD_WSTRB]
connect_bd_net [get_bd_pins conmutador_axi_0/s_axi_BREADY] [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD_BREADY]

# Crear los bloques AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axidma:7.1 axidma_0
connect_bd_net [get_bd_pins axidma_0/MM2S_AXIS_TDATA] [get_bd_pins conmutador_axi_0/s_axis_x0]
connect_bd_net [get_bd_pins axidma_0/S2MM_AXIS_TREADY] [get_bd_pins conmutador_axi_0/m_axis_y0]

create_bd_cell -type ip -vlnv xilinx.com:ip:axidma:7.1 axidma_1
connect_bd_net [get_bd_pins axidma_1/MM2S_AXIS_TDATA] [get_bd_pins conmutador_axi_0/s_axis_x1]
connect_bd_net [get_bd_pins axidma_1/S2MM_AXIS_TREADY] [get_bd_pins conmutador_axi_0/m_axis_y1]

# Conectar los pines de entrada y salida de los DMA
connect_bd_net [get_bd_pins axidma_0/MM2S_AXIS_TVALID] [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD_AWVALID]
connect_bd_net [get_bd_pins axidma_1/MM2S_AXIS_TVALID] [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD_AWVALID]

# Crear los puertos externos
create_bd_port -dir O s_axis_x2
create_bd_port -dir O s_axis_x3

# Conectar los pines de entrada y salida de los DMA a los puertos externos
connect_bd_net [get_bd_pins axidma_0/MM2S_AXIS_TDATA] [get_bd_ports s_axis_x2]
connect_bd_net [get_bd_pins axidma_1/MM2S_AXIS_TDATA] [get_bd_ports s_axis_x3]

# Crear el SmartConnect para conectar los DMA a S_AXI_HP0_FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:2.1 smartconnect_0
connect_bd_net [get_bd_pins smartconnect_0/s_axi_AWVALID] [get_bd_pins axidma_0/MM2S_AXIS_TVALID]
connect_bd_net [get_bd_pins smartconnect_0/s_axi_AWREADY] [get_bd_pins axidma_0/MM2S_AXIS_TREADY]
connect_bd_net [get_bd_pins smartconnect_0/s_axi_WDATA] [get_bd_pins axidma_0/MM2S_AXIS_TDATA]
connect_bd_net [get_bd_pins smartconnect_0/s_axi_WSTRB] [get_bd_pins axidma_0/MM2S_AXIS_TVALID]

# Crear el SmartConnect para conectar los DMA a S_AXI_HP0_FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:2.1 smartconnect_1
connect_bd_net [get_bd_pins smartconnect_1/s_axi_AWVALID] [get_bd_pins axidma_1/MM2S_AXIS_TVALID]
connect_bd_net [get_bd_pins smartconnect_1/s_axi_AWREADY] [get_bd_pins axidma_1/MM2S_AXIS_TREADY]
connect_bd_net [get_bd_pins smartconnect_1/s_axi_WDATA] [get_bd_pins axidma_1/MM2S_AXIS_TDATA]
connect_bd_net [get_bd_pins smartconnect_1/s_axi_WSTRB] [get_bd_pins axidma_1/MM2S_AXIS_TVALID]

# Conectar los pines de entrada y salida de los DMA a S_AXI_HP0_FPD
connect_bd_net [get_bd_pins smartconnect_0/s_axi_AWREADY] [get_bd_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD_AWREADY]
connect_bd_net [get_bd_pins smartconnect_1/s_axi_AWREADY] [get_bd_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD_AWREADY]

# Crear el xlconcat para conectar las interrupciones de los DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
connect_bd_net [get_bd_pins axidma_0/INTR] [get_bd_pins xlconcat_0/In0]
connect_bd_net [get_bd_pins axidma_1/INTR] [get_bd_pins xlconcat_0/In1]

# Conectar la interrupción de los DMA a pl_ps_irq0
connect_bd_net [get_bd_pins xlconcat_0/dout] [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0]

# Asignar las direcciones de memoria
assign_bd_address -interface axi_hp0_fpd [get_bd_cells conmutador_axi_0]
assign_bd_address -interface axi_hp1_fpd [get_bd_cells smartconnect_0]
assign_bd_address -interface axi_hp2_fpd [get_bd_cells smartconnect_1]

# Validar el diseño
validate_bd_design

# Exportar el diseño a un archivo HDL
write_bd_tcl kv260_som.tcl
