set_param general.maxThreads 4
create_project -name libro_fpga -part xck26-sfvc784-2LV-c -force

# Agregar archivo de la IP FIR (suponiendo que está en el directorio actual)
add_files -norecurse libro_fir_axi.vhd libro_fir_axi.cpp

# Crear PS con preset de la placa
create_bd_design -name top -proj_name libro_fpga
apply_bd_automation -import -design top -flow {Part: xck26-sfvc784-2LV-c}  -interface ps7 -preset kv260_som_1.4

# Configurar PS
set_property -dict [list CONFIG.PS_S_AXI_HP0_FPD_WIDTH {32}] [get_bd_cells zynq_ultra_ps_e]

# Crear SmartConnect para conectar DMA con PS
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect_rtl:2.1 axi_smartconnect_0
set_property -dict [list CONFIG.S_AXI_AWIDTH {32} CONFIG.M_AXI_AWIDTH {32}] [get_bd_cells axi_smartconnect_0]
apply_bd_automation -import -design top -flow {Part: xck26-sfvc784-2LV-c}  -interface ps7 -preset kv260_som_1.4 -widget axi_smartconnect_0

# Crear DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {16} CONFIG.S2MM_DATA_WIDTH {16}] [get_bd_cells axi_dma_0]
apply_bd_automation -import -design top -flow {Part: xck26-sfvc784-2LV-c}  -interface ps7 -preset kv260_som_1.4 -widget axi_dma_0

# Conectar DMA con PS
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect_rtl:2.1 axi_smartconnect_1
set_property -dict [list CONFIG.S_AXI_AWIDTH {32} CONFIG.M_AXI_AWIDTH {32}] [get_bd_cells axi_smartconnect_1]
apply_bd_automation -import -design top -flow {Part: xck26-sfvc784-2LV-c}  -interface ps7 -preset kv260_som_1.4 -widget axi_smartconnect_1

# Conectar DMA con PS a través de SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect_rtl:2.1 axi_smartconnect_2
set_property -dict [list CONFIG.S_AXI_AWIDTH {32} CONFIG.M_AXI_AWIDTH {32}] [get_bd_cells axi_smartconnect_2]
apply_bd_automation -import -design top -flow {Part: xck26-sfvc784-2LV-c}  -interface ps7 -preset kv260_som_1.4 -widget axi_smartconnect_2

# Conectar DMA con PS
set_property -dict [list CONFIG.M_AXIS_MM2S_DATA_WIDTH {16}] [get_bd_cells axi_dma_0]
set_property -dict [list CONFIG.S_AXIS_S2MM_DATA_WIDTH {16}] [get_bd_cells axi_dma_0]

# Crear registro para DMA y FIR
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_register_slice:2.1 axi_register_slice_0
set_property -dict [list CONFIG.S_AXI_AWIDTH {32} CONFIG.M_AXI_AWIDTH {32}] [get_bd_cells axi_register_slice_0]

# Crear registro para FIR
create_bd_cell -type ip -vlnv libro-fpga:libro:fir_axi:1.0 fir_axi_0

# Conectar registros con DMA y PS
connect_bd_net -net pl_clk0 [get_bd_pins zynq_ultra_ps_e/pl_clk0]
connect_bd_net -net peripheral_aresetn [get_bd_pins zynq_ultra_ps_e/peripheral_aresetn]

# Crear xlconcat para conectar interruptos de DMA a PS
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

# Conectar interruptos de DMA con PS
connect_bd_net -net mm2s_introut [get_bd_pins axi_dma_0/mm2s_introut]
connect_bd_net -net s2mm_introut [get_bd_pins axi_dma_0/s2mm_introut]

# Asignar direcciones a la IP FIR
assign_bd_address -interface m_axi -addr 0x40000000 fir_axi_0/M_AXI_FPD

# Validar diseño
validate_bd_design
