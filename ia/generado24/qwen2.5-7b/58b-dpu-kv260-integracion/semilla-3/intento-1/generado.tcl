set_param general.maxThreads 4
create_project kv260_dpu_example kv260_dpu_example -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]

# IP Catalog
read_ip -quiet ip_dir/book-fpga/book/dpu_axi/1.0

# Zynq UltraPS E
create_bd_design "zynq_ultra_ps_e_0"
apply_board_preset zynq_ultra_ps_e_0

# Clocking Wizard
create_bd_cell -type ip -vlnv xilinx.com:ip:clocking_wizard clock_gen_0
set_property -dict [list CONFIG.FREQ_IN_HZ {100000000} CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {300.0} CONFIG.CLKOUT2_REQUESTED_OUT_FREQ {600.0}] clock_gen_0

# AXI Interconnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect s_axi_interconnect_0
set_property -dict [list S_AXI_HP0_ADDR_WIDTH {32} S_AXI_HP1_ADDR_WIDTH {32} S_AXI_HPC0_ADDR_WIDTH {32}] s_axi_interconnect_0

# DPU AXI Interface
create_bd_cell -type ip -vlnv book-fpga:book:dpu_axi:1.0 dpu_axi_0
set_property -dict [list CONFIG.M_AXI_ADDR_WIDTH {32} CONFIG.HP0_ADDR_WIDTH {128} CONFIG.HPC0_ADDR_WIDTH {128}] dpu_axi_0

# Processor System and AXI Interconnect Connections
make_bd_pins_external dpu_axi_0/HPS_DDR3_ADDR
make_bd_pins_external dpu_axi_0/HPS_DDR3_BA
make_bd_pins_external dpu_axi_0/HPS_DDR3_CAS_N
make_bd_pins_external dpu_axi_0/HPS_DDR3_CKE
make_bd_pins_external dpu_axi_0/HPS_DDR3_CLKN
make_bd_pins_external dpu_axi_0/HPS_DDR3_CLKP
make_bd_pins_external dpu_axi_0/HPS_DDR3_CS_N
make_bd_pins_external dpu_axi_0/HPS_DDR3_DQ
make_bd_pins_external dpu_axi_0/HPS_DDR3_DQS_N
make_bd_pins_external dpu_axi_0/HPS_DDR3_DQS_P
make_bd_pins_external dpu_axi_0/HPS_DDR3_ODT
make_bd_pins_external dpu_axi_0/HPS_DDR3_RAS_N
make_bd_pins_external dpu_axi_0/HPS_DDR3_RESET_N
make_bd_pins_external dpu_axi_0/HPS_DDR3_WE_N

# Connect Clocks and Interconnect
connect_bd_net [get_bd_pins clock_gen_0/clk_out1] [get_bd_pins s_axi_interconnect_0/s00_axis_aclk]
connect_bd_net [get_bd_pins clock_gen_0/clk_out2] [get_bd_pins dpu_axi_0/dpu_DPU0_M_AXI_DATA0_ACLK] [get_bd_pins dpu_axi_0/dpu_DPU0_M_AXI_DATA1_ACLK] [get_bd_pins dpu_axi_0/dpu_DPU0_M_AXI_INSTR_ACLK]

# Connect DPU AXI to Interconnect
connect_bd_intf_net -intf_net s_axi_interconnect_0/M00_AXIS -master dpu_axi_0/HPS_DDR3_AWUSER
connect_bd_intf_net -intf_net s_axi_interconnect_0/S01_AXIS -master dpu_axi_0/HPS_DDR3_WUSER
connect_bd_intf_net -intf_net s_axi_interconnect_0/M02_AXIS -master dpu_axi_0/HPS_DDR3_ARUSER

# Connect DPU AXI to Processor System
connect_bd_intf_net -intf_net s_axi_interconnect_0/S00_AXI_HP0 -slave [get_bd_pins zynq_ultra_ps_e_0/S_AXI_HP0]
connect_bd_intf_net -intf_net s_axi_interconnect_0/S01_AXI_HPC0 -slave [get_bd_pins zynq_ultra_ps_e_0/S_AXI_HPC0]

# Connect IRQ
create_bd_pin -dir O -type ap signals/ps_irq0
connect_bd_net [get_bd_pins dpu_axi_0/dpu_DPU0_M_AXI_INSTR_ACLK] [get_bd_pins s_axi_interconnect_0/s02_axis_aclk]
connect_bd_net [get_bd_pins dpu_axi_0/interrupt] signals/ps_irq0

# Connect DDR Address to Interconnect
make_bd_pins_external [get_bd_pins dpu_axi_0/HPS_DDR3_ADDR]
make_bd_pins_external [get_bd_pins dpu_axi_0/HPS_DDR3_BA]
make_bd_pins_external [get_bd_pins dpu_axi_0/HPS_DDR3_CAS_N]
make_bd_pins_external [get_bd_pins dpu_axi_0/HPS_DDR3_CKE]
make_bd_pins_external [get_bd_pins dpu_axi_0/HPS_DDR3_CLKN]
make_bd_pins_external [get_bd_pins dpu_axi_0/HPS_DDR3_CLKP]
make_bd_pins_external [get_bd_pins dpu_axi_0/HPS_DDR3_CS_N]
make_bd_pins_external [get_bd_pins dpu_axi_0/HPS_DDR3_DQ]
make_bd_pins_external [get_bd_pins dpu_axi_0/HPS_DDR3_DQS_N]
make_bd_pins_external [get_bd_pins dpu_axi_0/HPS_DDR3_DQS_P]
make_bd_pins_external [get_bd_pins dpu_axi_0/HPS_DDR3_ODT]
make_bd_pins_external [get_bd_pins dpu_axi_0/HPS_DDR3_RAS_N]
make_bd_pins_external [get_bd_pins dpu_axi_0/HPS_DDR3_RESET_N]
make_bd_pins_external [get_bd_pins dpu_axi_0/HPS_DDR3_WE_N]

# Validate Design
validate_bd_design

# Synthesize and Export
synth_design -top zynq_ultra_ps_e_0 -part xck26-sfvc784-2LV-c
write_checkpoint -force design_1.dcp
export_ip_user_files -of_objects [all_ip] -no_script -sync -force -quiet
file copy -force design_1.dcp ip_user_files/dcp/design_1.dcp

# Juzgar con herramientas/ip_vivado.py
analyze_run -tool vivado 2024.2 -script_file ip_vivado.py
