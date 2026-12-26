set_param general.maxThreads 4
create_project kv260_dsgn . -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_design]

# Create Zynq UltraPS E
create_ip -name zynq_ultra_ps_e -version 3.5 -dir $::env(IPLIB_DIR) -module_name zynq_ultra_ps_e_0
apply_board_preset zynq_ultra_ps_e_0

# Create SoC PicoRV32 IP
create_ip -name libro_fpga -version 1.0 -vendor libro.fpga.org -library ip -module_name soc_pico_rv32_0 -ip_repo_dir $ip_dir
set_property -dict [list CONFIG.c_sys_clk_freq {100000000} CONFIG.c_sram_size {19b}] [get_ips soc_pico_rv32_0]

# Connect SoC PicoRV32 to Zynq UltraPS E
connect_bd_intf_net -intf_net s_axi_pico_rv32_0 [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_APU] [get_bd_intf_pins soc_pico_rv32_0/s_axi]
set_property clock {pl_clk0} [get_bd_ports aclk]

# Create AXI SmartConnect
create_ip -name smartconnect -version 1.0 -module_name sc_0
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.SI_CLK_FREQ {100000000}] [get_ips sc_0]
connect_bd_intf_net -intf_net s_axi_sc_0 [get_bd_intf_pins soc_pico_rv32_0/m_axi] [get_bd_intf_pins sc_0/aximm_target_0]

# Create AXI4-Stream Data FIFO
create_ip -name axis_data_fifo -version 1.1 -module_name fifo_0
set_property -dict [list CONFIG.TDATA_NUM_BYTES.VALUE_SRC USER CONFIG.TDATA_NUM_BYTES {4} CONFIG.FifoDepth {512}] [get_ips fifo_0]
connect_bd_intf_net -intf_net m_axis_sc_0 [get_bd_intf_pins sc_0/aximm_target_0/M_AXIS] [get_bd_intf_ports m_axis_salida]

# Connect FIFO to external port
create_bd_port -dir O -from 31 -to 0 m_axis_external

# Create Processor System Reset and connect to SoC PicoRV32
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 rst_0
connect_bd_net [get_bd_pins soc_pico_rv32_0/aresetn] [get_bd_pins rst_0/peripheral_aresetn]

# Connect IRQ to Zynq UltraPS E
create_bd_pin -dir O -from 0 -to 0 interrupt_0
connect_bd_net [get_bd_pins sc_0/irq] [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0]

# Validate BD Design
assign_bd_address
validate_bd_design
