set_param general.maxThreads 4
create_project -force kv260_pwm_axi kv260_pwm_axi -part xck26-sfvc784-2LV-c
read_ip [lindex $argv 0]
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_fileset]
update_compile_order -fileset sources_1

create_bd_design "design_1"
apply_bd_stitch -stitch_bd_addr -source {M_AXI_HPM0_FPD s_axis_v} -dest {s_axi_control m_axis_c} [get_bd_intf_pins design_1/axi_fifo_mm_s]
set_property PRESET_NAME zynq_ultra_ps_e [get_bd_cells ps7]
set_property CONFIG.ACLK_FREQ_HZ 100000000 [get_bd_cells ps7]
connect_bd_net [get_bd_pins ps7/pl_clk0] -net sysclk_1
connect_bd_net [get_bd_pins design_1/design_1/pl_ps_irq0] -net interrupt_1

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_fifo_mm_s axi_fifo_mm_s
set_property CONFIG.FIFO_DEPTH 512 [get_bd_cells axi_fifo_mm_s]
connect_bd_intf_net -intf_net s_axis_v [get_bd_intf_pins axi_fifo_mm_s/s_axis] [get_bd_intf_pins design_1/design_1/s_axis_v]
connect_bd_intf_net -intf_net m_axis_c [get_bd_intf_pins axi_fifo_mm_s/m_axis] [get_bd_intf_pins design_1/design_1/m_axis_c]

create_bd_cell -type ip -vlnv libro-fpga:libro:svpwm_axi svpwm_axi
set_property CONFIG.M_AXI_ADDR_WIDTH 32 [get_bd_cells svpwm_axi]
connect_bd_intf_net -intf_net M_AXI_HPM0_FPD [get_bd_intf_pins svpwm_axi/M_AXI] [get_bd_intf_pins design_1/design_1/M_AXI_HPM0_FPD]

create_bd_pin -dir O -from 2 -to 0 pwm_a
create_bd_pin -dir O -from 2 -to 0 pwm_b
create_bd_pin -dir O -from 2 -to 0 pwm_c
connect_bd_net [get_bd_pins pwm_a] -net pwm_out_1
connect_bd_net [get_bd_pins pwm_b] -net pwm_out_2
connect_bd_net [get_bd_pins pwm_c] -net pwm_out_3

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat xlconcat
set_property CONFIG.NUM_PORTS 2 [get_bd_cells xlconcat]
connect_bd_intf_net -intf_net interrupt_1 [get_bd_intf_pins xlconcat/In0] [get_bd_pins svpwm_axi/pl_ps_irq0]
connect_bd_intf_net -intf_net interrupt_2 [get_bd_intf_pins xlconcat/In1] [get_bd_pins axi_fifo_mm_s/s_axis_tlast]
connect_bd_net [get_bd_pins design_1/design_1/pl_ps_irq0] -net interrupt_concat_out

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset proc_sys_reset
set_property CONFIG.C_AUX_RST_WIDTH 1 [get_bd_cells proc_sys_reset]
apply_bd_automation -rule xilinx.com:bd_rule:proc_sys [get_bd_pins design_1/design_1/pl_reset_out_n]

validate_bd_design
