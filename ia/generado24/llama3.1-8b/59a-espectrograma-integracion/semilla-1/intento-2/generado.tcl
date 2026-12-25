# Abrir un nuevo proyecto o seleccionar uno existente
open_project -reset ./kv260_som_zu_ps

# Establecer parámetros generales
set_param general.maxThreads 4

# Crear bloque zynq_ultra_ps_e con preset de la placa
create_bd_design -name kv260_som_zu_ps
add_files [list {
  "/path/to/xilinx/boards/kv260_som/zynq_ultra_ps_e.xmp"
}]

# Configurar zynq_ultra_ps_e
set_property -dict [list {
  "CONFIG.PS7_FPD_HPM0_AXI_DATA_WIDTH" 32
  "CONFIG.PL_CLK0_FREQ" 100000000
}] $design(kv260_som_zu_ps)

# Crear bloque proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:interface:proc_sys_reset_rtl:1.2 proc_sys_reset

# Conectar proc_sys_reset a zynq_ultra_ps_e
connect_bd_net [get_bd_pins proc_sys_reset/slowest_sync_clk] [get_bd_pins zynq_ultra_ps_e/pl_clk0]

# Crear bloque smartconnect entre PS y esclavos AXI4-Lite
create_bd_cell -type ip -vlnv xilinx.com:interface:aximm_rtl:1.2 M00_AXI
set_property -dict [list {
  "CONFIG.AXI_DATA_WIDTH" 32
}] $design(M00_AXI)

# Conectar smartconnect a zynq_ultra_ps_e y esclavos AXI4-Lite
connect_bd_net [get_bd_pins M00_AXI/AWADDR] [get_bd_pins zynq_ultra_ps_e/M00_AXI_AWADDR]
connect_bd_net [get_bd_pins M00_AXI/AWVALID] [get_bd_pins zynq_ultra_ps_e/M00_AXI_AWVALID]
connect_bd_net [get_bd_pins M00_AXI/WDATA] [get_bd_pins zynq_ultra_ps_e/M00_AXI_WDATA]
connect_bd_net [get_bd_pins M00_AXI/WLAST] [get_bd_pins zynq_ultra_ps_e/M00_AXI_WLAST]

# Crear bloque libro-fpga:libro:espectrograma_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:espectrograma_axi:1.0 espectrograma_axi
set_property -dict [list {
  "CONFIG.S_AXIS_X_WIDTH" 16
  "CONFIG.M_AXIS_L_WIDTH" 8
}] $design(espectrograma_axi)

# Conectar espectrograma_axi a smartconnect y axis_dwidth_converter
connect_bd_net [get_bd_pins espectrograma_axi/s_axis_x] [get_bd_pins M00_AXI/AWADDR]
connect_bd_net [get_bd_pins espectrograma_axi/m_axis_l] [get_bd_pins zynq_ultra_ps_e/M01_AXI_M_AXIS_L]

# Crear bloque libro-fpga:libro:palabras_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:palabras_axi:1.0 palabras_axi
set_property -dict [list {
  "CONFIG.S_AXIS_ESP_WIDTH" 64
  "CONFIG.M_AXIS_C_WIDTH" 40
}] $design(palabras_axi)

# Conectar palabras_axi a espectrograma_axi y axis_dwidth_converter
connect_bd_net [get_bd_pins palabras_axi/s_axis_esp] [get_bd_pins M00_AXI/AWADDR]
connect_bd_net [get_bd_pins palabras_axi/m_axis_c] [get_bd_pins zynq_ultra_ps_e/M01_AXI_M_AXIS_C]

# Crear bloque axis_dwidth_converter de 1 a 8 bytes
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter_rtl:2.0 axis_dwidth_converter
set_property -dict [list {
  "CONFIG.DWIDTH" 8
}] $design(axis_dwidth_converter)

# Conectar axis_dwidth_converter a espectrograma_axi y palabras_axi
connect_bd_net [get_bd_pins axis_dwidth_converter/S_AXIS] [get_bd_pins espectrograma_axi/s_axis_x]
connect_bd_net [get_bd_pins axis_dwidth_converter/M_AXIS] [get_bd_pins palabras_axi/s_axis_esp]

# Crear bloque axi_dma sin Scatter Gather
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma_rtl:2.1 axi_dma
set_property -dict [list {
  "CONFIG.MM2S_DATA_WIDTH" 16
  "CONFIG.S2MM_DATA_WIDTH" 64
}] $design(axi_dma)

# Conectar axi_dma a axis_dwidth_converter y smartconnect
connect_bd_net [get_bd_pins axi_dma/MM2S_S_AXIS] [get_bd_pins axis_dwidth_converter/S_AXIS]
connect_bd_net [get_bd_pins axi_dma/S2MM_M_AXIS] [get_bd_pins axis_dwidth_converter/M_AXIS]

# Crear bloque axis_subset_converter de 5 a 8 bytes
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter_rtl:1.0 axis_subset_converter
set_property -dict [list {
  "CONFIG.DWIDTH" 8
}] $design(axis_subset_converter)

# Conectar axis_subset_converter a axi_dma y smartconnect
connect_bd_net [get_bd_pins axis_subset_converter/S_AXIS] [get_bd_pins axi_dma/MM2S_S_AXIS]
connect_bd_net [get_bd_pins axis_subset_converter/M_AXIS] [get_bd_pins axi_dma/S2MM_M_AXIS]

# Crear bloque xlconcat para combinar irq de IP y DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat_rtl:1.0 xlconcat
set_property -dict [list {
  "CONFIG.NUM_PORTS" 3
}] $design(xlconcat)

# Conectar xlconcat a smartconnect y zynq_ultra_ps_e
connect_bd_net [get_bd_pins xlconcat/In0] [get_bd_pins espectrograma_axi/m_axis_l_irq]
connect_bd_net [get_bd_pins xlconcat/In1] [get_bd_pins palabras_axi/m_axis_c_irq]
connect_bd_net [get_bd_pins xlconcat/In2] [get_bd_pins axi_dma/S2MM_M_AXIS_IRQ]

# Asignar direcciones a los bloques
assign_bd_address -net [get_bd_nets M00_AXI_AWADDR] [get_bd_addr_segs {M00_AXI_0/S_AXI_HP0_FPD/REG}]
assign_bd_address -net [get_bd_nets M00_AXI_WDATA] [get_bd_addr_segs {M00_AXI_0/S_AXI_HP0_FPD/REG}]
assign_bd_address -net [get_bd_nets axi_dma/MM2S_S_AXIS] [get_bd_addr_segs {axi_dma_0/MM2S_S_AXI_HP0_FPD/REG}]
assign_bd_address -net [get_bd_nets axi_dma/S2MM_M_AXIS] [get_bd_addr_segs {axi_dma_0/S2MM_M_AXI_HP0_FPD/REG}]

# Validar diseño sin errores ni avisos críticos
validate_bd_design -designname kv260_som_zu_ps -check_for_optimizations true -run_all_checks true -report_file kv260_som_zu_ps_report.txt

# Exportar diseño a HDL
export_design -flow vivado -language verilog -directory ./kv260_som_zu_ps
