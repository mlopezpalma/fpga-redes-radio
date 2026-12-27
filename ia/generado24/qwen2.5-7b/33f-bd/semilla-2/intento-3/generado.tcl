set_param general.maxThreads 4
create_project kv260_morphology KV260_morphology -part xck26-sfvc784-2LV-c
read_ip [lindex $argv 0]
update_compile_order -fileset sources_1
apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 -config {make_external "No" master "Auto" slave "Auto"} -dir / -mode Hardware -instance_name ps_zynq_ultra_ps_e -second_instance_name ""
set_property preset_device zc706 zybo_z7_20 xcku040-ffva1156-2-e xcku060-ffvb1210-2-e [get_bd_cells ps_zynq_ultra_ps_e]
set_property M_AXI_HPM0_FPD_addr_width 32 [get_bd_intf_pins ps_zynq_ultra_ps_e/M_AXI_HPM0_FPD]
set_property clock {pl_clk0} [get_bd_pins ps_zynq_ultra_ps_e/pl_clk0]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect axi_sc
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma axi_dma_0 {AXI_LITE {S_AXI_HP0_FPD} DMA_TLAST_IN {M_AXIS_MM2S TDATA} DMA_TREADY {M_AXIS_S2MM TVALID}}
create_bd_cell -type ip -vlnv libro-fpga:libro:morfologia_axi:1.0 erosion
create_bd_cell -type ip -vlnv libro-fpga:libro:morfologia_axi:1.0 dilation
connect_bd_intf_net [get_bd_intf_pins ps_zynq_ultra_ps_e/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_dma_0/M_AXI]
connect_bd_intf_net [get_bd_intf_pins erosion/S_AXIS_X] [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S]
connect_bd_intf_net [get_bd_intf_pins dilation/S_AXIS_X] [get_bd_intf_net [get_bd_intf_pins erosion/M_AXIS_Y]]
connect_bd_intf_net [get_bd_intf_pins dilation/M_AXIS_Y] [get_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_S2MM]]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXI_HP0_FPD] [get_bd_intf_pins ps_zynq_ultra_ps_e/S_AXI_HP0]
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat xl_concat
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/interrupt] [get_bd_intf_pin [get_bd_cells xl_concat/In0]]
connect_bd_intf_net [get_bd_intf_pins ps_zynq_ultra_ps_e/pl_resetn] [get_bd_pin [get_bd_cells xl_concat/In1]]
set_property name interrupt [get_bd_pins xl_concat/Out]
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset proc_sys_reset_0
connect_bd_net [get_bd_pins ps_zynq_ultra_ps_e/pl_clk0] [get_bd_pins axi_dma_0/s_axi_aclk]
connect_bd_net [get_bd_pins ps_zynq_ultra_ps_e/peripheral_aresetn] [get_bd_pins axi_dma_0/s_axi_aresetn]
connect_bd_net [get_bd_pins xl_concat/Out] [get_bd_pins proc_sys_reset_0/peripheral_reset]
assign_bd_address -offset 0x40000000 -size 16M -basetype auto [get_bd_addr_segs ps_zynq_ultra_ps_e/M_AXI_HPM0_FPD/Reg]
validate_bd_design
