set_param general.maxThreads 4

# Create the project and block design
create_project -name kv260_design -force -dir [pwd]
update_ip_catalog
create_bd_design -name kv260_bdg
current_bd_design [get_bd_designs kv260_bdg]

# Create Zynq UltraPS E instance
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.5 xps_zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PCW_FPGA1_PERIPHERAL_FREQMHZ {100} CONFIG.PCW_PL2PL_ENABLE {FALSE} CONFIG.PCWSMARTCONNECT interface_type {AXI4LITE}] [get_bd_cells xps_zynq_ultra_ps_e_0]

# Create clock and interrupt pins
create_bd_pin -dir O -type clk pl_clk0
create_bd_pin -dir O -type interrupt pl_ps_irq0

# Create proc_sys_reset instance
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 sys_reset

# Create smartconnect for M_AXI_HPM0_FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 sc_m_axi_hpm0_fpd
set_property -dict [list CONFIG.ABusWidth {32} CONFIG.MasterIdWidth {4}] [get_bd_cells sc_m_axi_hpm0_fpd]

# Create mlp_axi instance
create_bd_cell -type ip -vlnv libro-fpga.com:libro:mlp_axi:1.0 mlp_axi_0
set_property -dict [list CONFIG.S_AXIS_IMG_WIDTH {64} CONFIG.M_AXIS_C_WIDTH {40}] [get_ips mlp_axi_0]

# Create axi_dma instance
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.2 axi_dma_0
set_property -dict [list CONFIG.SIMPLE_DMA_MODE {1} CONFIG.MM2S_DATA_WIDTH {64} CONFIG.S2MM_DATA_WIDTH {64}] [get_ips axi_dma_0]

# Create axis_subset_converter instance
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:2.1 subset_converter_0
set_property -dict [list CONFIG.TDATA_NUM_BYTES {5} S_CONFIG.TDATA_NUM_BYTES {8}] [get_bd_cells subset_converter_0]

# Create pins for mlp_axi
create_bd_pin -dir O m_axis_c_tvalid
create_bd_pin -dir O m_axis_c_tdata
create_bd_pin -dir O m_axis_c_tlast
create_bd_pin -dir O s_axis_img_tready

# Create smartconnect for M_AXI_MM2S and S2MM
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 sc_m_axi_mm2s_s2mm
set_property -dict [list CONFIG.ABusWidth {32} CONFIG.MasterIdWidth {4}] [get_bd_cells sc_m_axi_mm2s_s2mm]

# Create pins for M_AXI_MM2S and S2MM
create_bd_pin -dir O M_AXI_MM2S
create_bd_pin -dir I S_AXI_HP0_FPD

# Create xlconcat instance
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xl_concat_0
set_property -dict [list CONFIG.NUM_PORTS {3} CONFIG.IN0_WIDTH {64} CONFIG.IN1_WIDTH {8}] [get_bd_cells xl_concat_0]

# Create interrupt pins
create_bd_pin -dir O mm2s_introut
create_bd_pin -dir O s2mm_introut
create_bd_pin -dir O irq

# Connect signals
set_property -dict [list S_AXIS_C_TVALID m_axis_c_tvalid S_AXIS_C_TDATA m_axis_c_tdata S_AXIS_C_TLAST m_axis_c_tlast M_AXIS_IMG_TREADY s_axis_img_tready MM2S_Introut mm2s_introut S2MM_Introut s2mm_introut Out0 irq] [get_bd_cells xl_concat_0]

# Assign addresses
assign_bd_address -offset 0x40000000 -range 16M -offsetAddress 0x40000000 -slave {sc_m_axi_hpm0_fpd}

# Validate the design
validate_bd_design

# Run JUDGE tool to validate IP
jUDGE validate_bd_design -ip [glob tools/ip_vivado.py]
