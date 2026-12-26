set_param general.maxThreads 4
create_bd_design "kv260_design"

# Zynq UltraPS Subsystem
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
set_property preset {KV260 SOM} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_VERSION "1.4" [get_bd_cells zynq_ultra_ps_e_0]
create_bd_port -dir O -type rst pl_reset_out
create_bd_port -dir O -type clk pl_clk0
create_bd_port -dir O -type interrupt pl_ps_irq0

# AXI Interconnect and Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset proc_sys_reset_0
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect v_axis_interconnect_0
set_property S_AXI_ACLK [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins v_axis_interconnect_0/S00_ACLK]
set_property S_AXI_ARESETN [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins v_axis_interconnect_0/S00_ARESETN]

# AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma axi_dma_0
set_property MM2S_DATA_WIDTH 64 [get_bd_intf_pins axi_dma_0/mm2s_axi]
set_property S2MM_DATA_WIDTH 16 [get_bd_intf_pins axi_dma_0/s2mm_axi]

# AXI Subset Converter
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter axis_subset_converter_0
set_property S_AXIS_TDATA_WIDTH 8 [get_bd_intf_pins axis_subset_converter_0/S_AXIS]
set_property M_AXIS_TDATA_WIDTH 64 [get_bd_intf_pins axis_subset_converter_0/M_AXIS]

# Cfar IP Core
create_bd_cell -type ip -vlnv libro-fpga:libro:cfar_axi:1.0 cfar_axi_0
set_property S_AXIS_ESP_TDATA_WIDTH 48 [get_bd_intf_pins cfar_axi_0/s_axis_esp]
set_property M_AXIS_DET_TDATA_WIDTH 8 [get_bd_intf_pins cfar_axi_0/m_axis_det]
set_property M_AXIS_OCU_TDATA_WIDTH 16 [get_bd_intf_pins cfar_axi_0/m_axis_ocu]

# AXI DMA Connections
connect_bd_intf_net -intf_net mm2s_s_axis [get_bd_intf_pins axi_dma_0/mm2s_s_AXIS] [get_bd_intf_pins axis_subset_converter_0/S_AXIS]
connect_bd_intf_net -intf_net s2mm_m_axis [get_bd_intf_pins axi_dma_0/s2mm_M_AXIS] [get_bd_intf_pins cfar_axi_0/m_axis_ocu]

# AXI DMA M2S and S2MM Connections
connect_bd_intf_net -intf_net mm2s_m_axis [get_bd_intf_pins axis_subset_converter_0/M_AXIS] [get_bd_intf_pins axi_dma_0/mm2s_M_AXIS]
connect_bd_intf_net -intf_net s2mm_s_axis [get_bd_intf_pins cfar_axi_0/s_axis_esp] [get_bd_intf_pins axi_dma_0/s2mm_S_AXIS]

# AXI DMA M2S and S2MM to AXI Interconnect
connect_bd_intf_net -intf_net mm2s_mm2s_s_axi [get_bd_intf_pins axi_dma_0/mm2s_MM2S_ACLK] [get_bd_intf_pins v_axis_interconnect_0/M00_ACLK]
connect_bd_intf_net -intf_net mm2s_mm2s_s_axi [get_bd_intf_pins axi_dma_0/mm2s_MM2S_ARESETN] [get_bd_pins proc_sys_reset_0/peripheral_aresetn]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00_AWID] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_AWID]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00_AWADDR] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_AWADDR]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00_AWLEN] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_AWLEN]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00_AWSIZE] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_AWSIZE]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 AWBURST] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_AWBURST]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00_AWVALID] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_AWVALID]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 AWREADY] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_AWREADY]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 ARID] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_ARID]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 ARADDR] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_ARADDR]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 ARLEN] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_ARLEN]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 ARSIZE] [get_bd_intf_pins axi_dma_0/mm2s_MM2SARSIZE]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 ARBURST] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_ARBURST]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 ARVALID] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_ARVALID]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 ARREADY] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_ARREADY]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 RID] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_RID]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 RDATA] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_RDATA]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 RRESP] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_RRESP]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 RLAST] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_RLAST]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 RVALID] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_RVALID]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/M00 RREADY] [get_bd_intf_pins axi_dma_0/mm2s_MM2S_RREADY]

# AXI DMA S2MM to Interconnect
connect_bd_intf_net -intf_net s2mm_s2mm_s_axi [get_bd_intf_pins axi_dma_0/s2mm_S2MM_ACLK] [get_bd_intf_pins v_axis_interconnect_0/M01_ACLK]
connect_bd_intf_net -intf_net s2mm_s2mm_s_axi [get_bd_intf_pins axi_dma_0/s2mm_S2MM_ARESETN] [get_bd_pins proc_sys_reset_0/peripheral_aresetn]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01_AWID] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_AWID]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01_AWADDR] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_AWADDR]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01_AWLEN] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_AWLEN]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01_AWSIZE] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_AWSIZE]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 AWBURST] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_AWBURST]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01_AWVALID] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_AWVALID]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 AWREADY] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_AWREADY]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 ARID] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_ARID]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 ARADDR] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_ARADDR]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 ARLEN] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_ARLEN]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 ARSIZE] [get_bd_intf_pins axi_dma_0/s2mm_S2MMARSIZE]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 ARBURST] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_ARBURST]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 ARVALID] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_ARVALID]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 ARREADY] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_ARREADY]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 RID] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_RID]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 RDATA] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_RDATA]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 RRESP] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_RRESP]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 RLAST] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_RLAST]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 RVALID] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_RVALID]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_intf_pins v_axis_interconnect_0/M01 RREADY] [get_bd_intf_pins axi_dma_0/s2mm_S2MM_RREADY]

# AXI Interconnect to Cfar
connect_bd_intf_net -intf_net mm2s_mm2s_s_axi [get_bd_intf_pins v_axis_interconnect_0/S00_ACLK] [get_bd_intf_pins cfar_axi_0/mm2s_aclk]
connect_bd_intf_net -intf_net mm2s_mm2s_s_axi [get_bd_intf_pins v_axis_interconnect_0/S00_ARESETN] [get_bd_pins proc_sys_reset_0/peripheral_aresetn]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_awid] [get_bd_intf_pins v_axis_interconnect_0/S00_AWID]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_awaddr] [get_bd_intf_pins v_axis_interconnect_0/S00_AWADDR]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_awlen] [get_bd_intf_pins v_axis_interconnect_0/S00_AWLEN]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_awsize] [get_bd_intf_pins v_axis_interconnect_0/S00_AWSIZE]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_awburst] [get_bd_intf_pins v_axis_interconnect_0/S00_AWBURST]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_awvalid] [get_bd_intf_pins v_axis_interconnect_0/S00_AWVALID]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/S00_AWREADY] [get_bd_intf_pins cfar_axi_0/mm2s_awready]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_wdata] [get_bd_intf_pins v_axis_interconnect_0/S00_WDATA]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_wstrb] [get_bd_intf_pins v_axis_interconnect_0/S00_WSTRB]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_wlast] [get_bd_intf_pins v_axis_interconnect_0/S00_WLAST]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_wvalid] [get_bd_intf_pins v_axis_interconnect_0/S00_WVALID]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/S00_WREADY] [get_bd_intf_pins cfar_axi_0/mm2s_wready]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_bresp] [get_bd_intf_pins v_axis_interconnect_0/S00_BRESP]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_bvalid] [get_bd_intf_pins v_axis_interconnect_0/S00_BVALID]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/S00_BREADY] [get_bd_intf_pins cfar_axi_0/mm2s_bready]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_arid] [get_bd_intf_pins v_axis_interconnect_0/S00_ARID]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_araddr] [get_bd_intf_pins v_axis_interconnect_0/S00_ARADDR]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_arlen] [get_bd_intf_pins v_axis_interconnect_0/S00_ARLEN]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_arsize] [get_bd_intf_pins v_axis_interconnect_0/S00_AWSIZE]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_arburst] [get_bd_intf_pins v_axis_interconnect_0/S00_AWBURST]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_arvalid] [get_bd_intf_pins v_axis_interconnect_0/S00_ARVALID]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/S00_ARREADY] [get_bd_intf_pins cfar_axi_0/mm2s_arready]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_rid] [get_bd_intf_pins v_axis_interconnect_0/S00_RID]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_rdata] [get_bd_intf_pins v_axis_interconnect_0/S00_RDATA]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_rresp] [get_bd_intf_pins v_axis_interconnect_0/S00_RRESP]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_rlast] [get_bd_intf_pins v_axis_interconnect_0/S00_RLAST]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins cfar_axi_0/mm2s_rvalid] [get_bd_intf_pins v_axis_interconnect_0/S00_RVALID]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_intf_pins v_axis_interconnect_0/S00 RREADY] [get_bd_intf_pins cfar_axi_0/mm2s_rready]

# Cfar to Data FIFO
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo axis_data_fifo_0
set_property M_AXIS_TDATA_WIDTH 64 [get_bd_intf_pins axis_data_fifo_0/M_AXIS]
connect_bd_intf_net -intf_net cfar_axi_0_m_axis_det [get_bd_intf_pins cfar_axi_0/m_axis_det] [get_bd_intf_pins axis_data_fifo_0/S_AXIS]
connect_bd_intf_net -intf_net axis_data_fifo_0_M_AXIS [get_bd_intf_pins v_axis_interconnect_0/M02_AWID] [get_bd_intf_pins axis_data_fifo_0/M_AXIS_TID]
connect_bd_intf_net -intf_net axis_data_fifo_0_M_AXIS [get_bd_intf_pins axis_data_fifo_0/M_AXIS_TDATA] [get_bd_intf_pins v_axis_interconnect_0/M02_AWADDR]
connect_bd_intf_net -intf_net axis_data_fifo_0_M_AXIS [get_bd_intf_pins axis_data_fifo_0/M_AXIS_TVALID] [get_bd_intf_pins v_axis_interconnect_0/M02_AWVALID]
connect_bd_intf_net -intf_net v_axis_interconnect_0/M02_AWREADY [get_bd_intf_pins axis_data_fifo_0/M_AXIS_TREADY] [get_bd_intf_pins axis_data_fifo_0/M_AXIS_TREADY]

# M2S and S2MM to PS
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat xlconcat_0
set_property IN0_WIDTH 1 [get_bd_ports pl_ps_irq0]
connect_bd_net -net pl_reset_out [get_bd_pins zynq_ultra_ps_e_0/pl_reset_out_n] [get_bd_pins proc_sys_reset_0/peripheral_aresetn]
connect_bd_intf_net -intf_net mm2s_mm2s_s_axi [get_bd_intf_pins v_axis_interconnect_0/M00_ACLK] [get_bd_intf_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_intf_net -intf_net s2mm_s2mm_s_axi [get_bd_intf_pins v_axis_interconnect_0/M01_ACLK] [get_bd_intf_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_intf_net -intf_net mm2s_mm2s_m_axi [get_bd_ports M_AXI_HPM0_FPD] [get_bd_intf_pins v_axis_interconnect_0/M00_M_ACLK] [get_bd_intf_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_intf_net -intf_net s2mm_s2mm_m_axi [get_bd_ports M_AXI_HPM1_FPD] [get_bd_intf_pins v_axis_interconnect_0/M01_M_ACLK] [get_bd_intf_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_intf_net -intf_net mm2s_mm2s_s_axi [get_bd_ports S_AXI_HP0_FPD] [get_bd_intf_pins v_axis_interconnect_0/S00_ACLK] [get_bd_intf_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_intf_net -intf_net s2mm_s2mm_s_axi [get_bd_ports S_AXI_HP1_FPD] [get_bd_intf_pins v_axis_interconnect_0/M01_ARESETN] [get_bd_pins proc_sys_reset_0/peripheral_aresetn]

# Validate Design
validate_bd_design

# Assign Addresses and Validate
assign_bd_address
validate_bd_design -quiet

# Run IP Validation Script
set ip_repo_path "path/to/your/ip_repo"
source $ip_repo_path/hardware/tcl/validation.tcl
