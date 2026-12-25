set_param general.maxThreads 4

create_ip_run [get_files -of_objects [get_ips zynq_ultra_ps_e_0] -filter {FILE_TYPE == "xsa"}]

# Zynq Ultra PS E with preset board settings
set_property CONFIG.Parts {xck26-sfvc784-2LV-c} [get_ips zynq_ultra_ps_e_0]
set_property CONFIG.Presets {kv260_som} [get_ips zynq_ultra_ps_e_0]

# M_AXI_HPM0_FPD
create_bd_port -dir O -type axi -vlnv xilinx.com:ip:axi_interconnect:2.1 hpm0_fpd

# PL Clk and IRQ
set_property CONFIG.ACLK_FREQUENCY 100 [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
create_bd_pin -dir O -type interrupt ps_irq0

# Proc Sys Reset
create_ip -name proc_sys_reset -version 5.0 -vendor xilinx.com -library ip -module_name rst_0
create_bd_cell -type ip [get_ips rst_0]

# SmartConnect
create_ip -name smartconnect -version 1.0 -vendor xilinx.com -library ip -module_name sc_0
create_bd_cell -type ip [get_ips sc_0]
set_property CONFIG.MasterID {M_AXI_HPM0_FPD} [get_bd_cells sc_0]

# HLS MLP IP
create_ip -name mlp_hls4ml_axi -version 1.0 -vendor libro.fpga.com -library ip -module_name mlp_hls4ml_axi_0
set_property CONFIG.S_AXIS_X_DataWidth {320} [get_ips mlp_hls4ml_axi_0]
set_property CONFIG.M.Axis_Z_DataWidth {216} [get_ips mlp_hls4ml_axi_0]

# AXI DMA
create_ip -name axi_dma -version 7.2 -vendor xilinx.com -library ip -module_name axi_dma_0
set_property CONFIG.MM2S_DATA_WIDTH {64} [get_ips axi_dma_0]
set_property CONFIG.S2MM_DATA_WIDTH {64} [get_ips axi_dma_0]

# Axis Dwidth Converters
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:1.1 conv_x_to_z_0
create_bd_pin -dir I -type axis s_axis_x [get_bd_cells mlp_hls4ml_axi_0]
create_bd_pin -dir O -type axis m_axis_z [get_bd_cells mlp_hls4ml_axi_0]
set_property CONFIG.DataWidth {32} [get_bd_cells conv_x_to_z_0]
set_property CONFIG.SourceDataWidth {80} [get_bd_cells conv_x_to_z_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:1.1 conv_z_to_x_0
create_bd_pin -dir I -type axis s_axis_x [get_bd_cells axi_dma_0]
create_bd_pin -dir O -type axis m_axis_z [get_bd_cells axi_dma_0]
set_property CONFIG.DataWidth {8} [get_bd_cells conv_z_to_x_0]
set_property CONFIG.SourceDataWidth {27} [get_bd_cells conv_z_to_x_0]

# AXI DMA Connections
connect_bd_intf_net -intfnet [get_bd_intf_nets S_AXIS_MLP_HLS4ML_AXI] -master [get_bd_intf_pins mlp_hls4ml_axi_0/s_axis_x]
connect_bd_intf_net -intfnet [get_bd_intf_nets M_AXIS_MLP_HLS4ML_AXI] -slave [get_bd_intf_pins mlp_hls4ml_axi_0/m_axis_z]

connect_bd_intf_net -intfnet [get_bd_intf_nets S_AXIS_MM2S] -master [get_bd_intf_pins axi_dma_0/smm2s_m_axis]
connect_bd_intf_net -intfnet [get_bd_intf_nets M_AXIS_S2MM] -slave [get_bd_intf_pins axi_dma_0/mm2ss_s_axis]

# MM2S and S2MM to HP0_FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 hpd_mm2s_s2mm
set_property CONFIG.NUM_SI 1 [get_bd_cells hpd_mm2s_s2mm]
set_property CONFIG.NUM_MI 2 [get_bd_cells hpd_mm2s_s2mm]

create_bd_pin -dir O -type axi m00_axi [get_bd_cells hpd_mm2s_s2mm]
connect_bd_intf_net -intfnet [get_bd_intf_nets S_AXI_HP0_FPD] -slave [get_bd_intf_pins hpd_mm2s_s2mm/m00_axi]

create_bd_pin -dir O -type axi m01_axi [get_bd_cells hpd_mm2s_s2mm]
connect_bd_intf_net -intfnet [get_bd_intf_nets M_AXI_MM2S] -master [get_bd_intf_pins hpd_mm2s_s2mm/m01_axi]

create_bd_pin -dir O -type axi m02_axi [get_bd_cells hpd_mm2s_s2mm]
connect_bd_intf_net -intfnet [get_bd_intf_nets M_AXI_S2MM] -master [get_bd_intf_pins hpd_mm2s_s2mm/m02_axi]

# IRQ Handling
create_ip -name xlconcat -version 2.1 -vendor xilinx.com -library ip -module_name concat_irq_0
set_property CONFIG.Inputs {2} [get_ips concat_irq_0]
connect_bd_intf_net -intfnet [get_bd_intf_nets S_AXI_HP0_FPD] -slave [get_bd_intf_pins rst_0/peripheral_aresetn]
connect_bd_intf_net -intfnet [get_bd_intf_nets S_AXI_HP0_FPD] -master [get_bd_intf_pins concat_irq_0/dout]

# Assign and Validate
assign_bd_address

validate_bd_design

# Open the project to ensure Juez validation runs correctly
open_project <path_to_your_project>.xpr

# Juez: validate_bd_design with IP already packed in the repository
set_property IP_REPO_PATHS [list <path_to_ip_repo>] [current_project]
ipx::package_project -force kv260_kria.xpr
ipx::check_integrity -quiet kv260_kria.xpr

# Run Juez validation
set juez_executable [file join $env(VIVADO_INSTALL_DIR) tools ip_vivado.py]
exec python3 $juez_executable validate_bd_design -project kv260_kria.xpr -design_name kv260_kria -validate_bd_design -quiet

# Close the project after validation
close_project
