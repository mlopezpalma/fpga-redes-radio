puts "Creating design for XCK26-SFVC784-2LV-C on KV260"
set_param general.maxThreads 4
create_project kv260_design kv260_design -part xck26-sfvc784-2lv-c

# Read the constraint file with the correct path
read_xdc [file normalize /home/manuel/proyectos/fabrica-agentes/80-Productos/Libro-024/repo/.construccion/ia24/vivado/qwen2.5-7b/19b-soc-picorv32-integracion/s1-k3/kv260.xdc]

# Create Zynq Ultra PS E
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
apply_board_preset zynq_ultra_ps_e_0 [get_files /home/manuel/proyectos/fabrica-agentes/80-Productos/Libro-024/repo/.construccion/ia24/vivado/qwen2.5-7b/19b-soc-picorv32-integracion/s1-k3/kv260.xdc]
set_property -dict [list CONFIG.PSU_USE {1}] [get_bd_cells zynq_ultra_ps_e_0]

# Create AXI SmartConnect for SoC PicoRV32
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property C_S00_AXI_ID_WIDTH 4 [get_bd_cells axi_interconnect_0]
set_property C_NUM_SI 1 [get_bd_cells axi_interconnect_0]

# Create SoC PicoRV32 IP from the repository
create_ip -name soc_pico_rv32 -version 1.0 -vendor libro-fpga.com -library livro-fpga -module_name soc_pico_rv32_0 -dir ip_dir
set_property ip_repo_paths [list $ip_dir] [current_project]
generate_target all [get_files soc_pico_rv32_0.srcs/sources_1/ip/soc_pico_rv32_0]

# Connect SoC PicoRV32 to AXI SmartConnect
connect_bd_intf_net -intf_net s00_axi [get_bd_intf_pins axi_interconnect_0/S00_AXI] [get_bd_intf_pins soc_pico_rv32_0/s_axi]
set_property clock {pl_clk0} [get_bd_ports aclk]

# Create AXI4-Stream Data FIFO
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo:1.1 axis_data_fifo_0
set_property C_TDATA_WIDTH 32 [get_bd_cells axis_data_fifo_0]
connect_bd_intf_net -intf_net s_axis [get_bd_intf_pins axi_interconnect_0/M00_AXIS] [get_bd_intf_pins axis_data_fifo_0/s_axis]
connect_bd_intf_net -intf_net m_axis [get_bd_intf_pins axis_data_fifo_0/m_axis] [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]

# Create AXI4-Stream Data FIFO with 512 words
set_property C_DEPTH 512 [get_bd_cells axis_data_fifo_0]
set_property C_USE_DOUT_REG 0 [get_bd_cells axis_data_fifo_0]

# Connect to external port
connect_bd_port -s -name m_axis_salida [get_bd_intf_pins axis_data_fifo_0/m_axis]

# IRQ connection
create_bd_pin -dir O -type ap_int_1 -from 0 -to 0 interrupt_pl_ps_irq0
connect_bd_net -net interrupt_pl_ps_irq0 [get_bd_pins soc_pico_rv32_0/pl_ps_irq0] [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0]

# Validate BD Design
apply_bd_automation -rule xilinx.com:bd_templating:addr_map:1.0 -config {addr_offset 0x40000000 addr_width 32 is_auto_calc true} [get_bd_addr_segs zynq_ultra_ps_e_0/M_AXI_HPM0_FPD/Reg]
validate_bd_design
