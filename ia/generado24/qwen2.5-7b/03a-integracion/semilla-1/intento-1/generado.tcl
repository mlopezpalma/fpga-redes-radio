set_param general.maxThreads 4

set ip_repo [lindex $argv 0]
set output_dir [lindex $argv 1]

create_project -force kv260 ${output_dir} -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_ip_catalog

create_bd_design kv260

# Add Zynq UltraPS E
add_ip -name zynq_ultra_ps_e -vendor xilinx.com -library ip -version 3.5
set_property -dict [list CONFIG.PSU_VERSION "1.4" CONFIG.PSU想找一下zynq_ultra_ps_e的正确配置参数，应该是要设置M_AXI_HPM0_FPD为32位宽、pl_clk0为100MHz、pl_ps_irq0启用等。
