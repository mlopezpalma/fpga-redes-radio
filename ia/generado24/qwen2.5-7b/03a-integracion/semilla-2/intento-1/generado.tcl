set_param general.maxThreads 4
set repo_ip [lindex $argv 0]
set out_dir [lindex $argv 1]

create_project kv260 ${out_dir}/kv260 -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_compile_order -fileset sources_1

# Add kv260 block design with zynq_ultra_ps_e
create_bd_design "kv260"
add_bd_instance zynq_ultra_ps_e 0
config_ip_cache -export [list {IP Cache Tier} all] libro-fpga:libro:horner_axi:1.0 horner_0
set_property -dict [list CONFIG.Preset {KV260}] [get_bd_cells zynq_ultra_ps_e]
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_0_DATA_WIDTH {32} CONFIG.PL_CLK0_FREQ {100000000} CONFIG.PL_PSIRQ_ENABLE {true}] [get_bd_cells zynq_ultra_ps_e]
add_bd_instance_param proc_sys_reset reset_scheme PERIPHERAL
add_bd_instance SmartConnect 0
apply_bd_automation -rule xilinx.com:bd_templ:smartconnect:1.0 [get_bd_intf_pins zynq_ultra_ps_e/S_AXI_HP0_FPD]

# Add horner_0 instance and connect it to M_AXI_HPM0_FPD
create_bd_cell -type ip -vlnv libro-fpga:libro:horner_axi:1.0 horner_0
set_property -dict [list CONFIG.S_AXI {M_AXI_HPM0_FPD}] [get_bd_cells horner_0]

# Add axi_dma instance and configure it
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma axi_dma_0
set_property -dict [list CONFIG.SCATTER_GATHER {false} CONFIG.M_AXIS_MM2S_DATA_WIDTH {16} CONFIG.S_AXIS_S2MM_DATA_WIDTH {16}] [get_bd_cells axi_dma_0]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e/S_AXI_HP0_FPD] [get_bd_intf_pins axi_dma_0/S_AXI_LITE]
connect_bd_intf_net [get_bd_intf_pins horner_0/s_axi] [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM] [get_bd_intf_net [get_bd_nets m_axis_y]]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e/S_AXI_HP0_FPD] [get_bd_intf_pins axi_dma_0/M_AXI_MM2S]
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e/S_AXI_HP0_FPD] [get_bd_intf_pins axi_dma_0/M_AXI_S2MM]

# Connect interrupts
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat xl_concat_0
add_bd_port concat_out
set_property -dict [list CONFIG.NUM_PORTS {2}] [get_bd_cells xl_concat_0]
connect_bd_intf_net [get_bd_pins axi_dma_0/interrupt] [get_bd_pins xl_concat_0/In0]
connect_bd_intf_net [get_bd_pins zynq_ultra_ps_e/pl_ps_irq0] [get_bd_pins xl_concat_0/Out]

# Connect to pl_clk0 and peripheral_aresetn
connect_bd_net [get_bd_pins zynq_ultra_ps_e/pl_clk0] [get_bd_pins axi_dma_0/s_axi_aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e/peripheral_aresetn] [get_bd_pins axi_dma_0/aresetn]

# Validate and save
validate_bd_design
save_bd_design
