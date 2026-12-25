set_param general.maxThreads 4

# Abre o crea el proyecto
open_project -force kv260.xpr

create_bd_design "top"

# Create Zynq UltraPS E
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
apply_bd_automation -rule xil_default_rfs -config {addr_width 32 reg_map_address {0x40000000 0x1000}} [get_bd_cells zynq_ultra_ps_e_0]
set_property preset "KV260" [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.C_USE_M_AXI_HPM0_FPD true [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_VERSION "1.4" [get_bd_cells zynq_ultra_ps_e_0]

# Create AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property C_S00_AXI_ID_WIDTH 4 [get_bd_cells axi_interconnect_0]
set_property C_M00_AXI_DATA_WIDTH 32 [get_bd_cells axi_interconnect_0]
set_property C_NUM_SI 1 [get_bd_cells axi_interconnect_0]
set_property C_NUM_MI 2 [get_bd_cells axi_interconnect_0]

# Create Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

# Create FIR IP
set repo_path $1
create_ip -name fir_axi -version 1.0 -vendor libro-fpga.com -library libro -module_name fir_axi_0 -src set_repo_path $repo_path
set_property CONFIG.DATASIZE 32 [get_bd_cells fir_axi_0]
apply_bd_automation -rule xil_default_rfs -config {addr_width 16 reg_map_address {0x40000000 0x1000}} [get_bd_cells fir_axi_0]

# Create AXI DMA
create_ip -name axi_dma -version 7.1 -vendor xilinx.com -library ip -module_name axi_dma_0
set_property C_S_AXI_LITE_ADDR_WIDTH 24 [get_bd_cells axi_dma_0]
set_property C_M_AXIS_MM2S_TDATA_NUM_BYTES 2 [get_bd_cells axi_dma_0]
set_property C_S_AXIS_S2MM_TDATA_NUM_BYTES 2 [get_bd_cells axi_dma_0]

# Connect DMA to SmartConnect
connect_bd_intf_net -intf_net mm2s_s_axi [get_bd_intf_pins axi_dma_0/M_AXI_MM2S] [get_bd_intf_pins axi_interconnect_0/S00_AXI]
connect_bd_intf_net -intf_net s2mm_m_axi [get_bd_intf_pins axi_dma_0/M_AXI_S2MM] [get_bd_intf_pins axi_interconnect_0/M01_AXI]

# Connect SmartConnect to M_AXI_HPM0_FPD
connect_bd_intf_net -intf_net S_AXI_HP0 [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0] [get_bd_intf_pins axi_interconnect_0/S01_AXI]
connect_bd_intf_net -intf_net M_AXI_HPM0_FPD [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_interconnect_0/M00_AXI]

# Connect DMA to HPM0_FPD
assign_bd_address -offset 0x40100000 -range 4M -offset_axis_net mm2s_introut [get_bd_addr_segs M_AXI_HPM0_FPD/inst/一片段]
assign_bd_address -offset 0x40180000 -range 4M -offset_axis_net s2mm_introut [get_bd_addr_segs M_AXI_HPM0_FPD/inst/一片段]

# Create xlconcat
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
add_bd_intf_pins xlconcat_0 S00_AXIS {M_AXIS_TDATA_WIDTH 32}
add_bd_intf_pins xlconcat_0 S01_AXIS {M_AXIS_TDATA_WIDTH 32}
connect_bd_intf_net -intf_net mm2s_introut [get_bd_intf_pins axi_dma_0/mm2s_introut] [get_bd_intf_pins xlconcat_0/In0]
connect_bd_intf_net -intf_net s2mm_introut [get_bd_intf_pins axi_dma_0/s2mm_introut] [get_bd_intf_pins xlconcat_0/In1]

# Connect xlconcat to pl_ps_irq0
connect_bd_intf_net -intf_net xlconcat_out [get_bd_intf_pins xlconcat_0/MAXRST_OUT] [get_bd_intf_pins zynq_ultra_ps_e_0/pl_ps_irq0]
connect_bd_intf_net -intf_net xlconcat_out [get_bd_intf_pins zynq_ultra_ps_e_0/peripheral_aresetn]

# Validate design
validate_bd_design

close_project
