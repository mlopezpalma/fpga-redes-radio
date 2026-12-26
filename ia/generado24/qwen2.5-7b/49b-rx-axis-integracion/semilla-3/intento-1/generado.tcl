set_param general.maxThreads 4
create_project kv260_dsgn kv260_dsgn -part xck26-sfvc784-2LV-c
add_files [glob tools/ip_vivado.py]
update_compile_order -fileset sim_1

# Create Zynq Ultra PS with preset board design
create_bd_design zynq_ultra_ps_e_0
set_propertypreset zynq_ultra_ps_e_0 xilinx.com:zynq_ultra_ps_e:1.4
set_property CONFIG.PSU_VERSION "2024.2" [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.C_USE_M_AXI_HPM0_FPD 1 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.C_M_AXI_HPM0_FPD_ADDR_WIDTH.VALUE_SRC USER [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.C_M_AXI_HPM0_FPD_ADDR_WIDTH(VALUE) 32 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.C_FAMILY "kv260_som" [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_VERSION "1.4" [get_bd_cells zynq_ultra_ps_e_0]

# Create AXI Interconnects and IP Integrator
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 axi_interconnect_0

# Create proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 rst_0

# Create rx_axis_axi IP
create_bd_cell -type ip -vlnv book-fpga:libro:rx_axis_axi:1.0 rx_axis_axi_0
set_property CONFIG.PARALLEL_CLOCKS 4 [get_bd_cells rx_axis_axi_0]
set_property CONFIG.NUM_OF_CHANNELS 2 [get_bd_cells rx_axis_axi_0]
set_property CONFIG.C_M_AXIS_DATA_WIDTH.VALUE_SRC USER [get_bd_cells rx_axis_axi_0]
set_property CONFIG.C_M_AXIS_DATA_WIDTH(VALUE) 32 [get_bd_cells rx_axis_axi_0]
set_property CONFIG.C_TLAST幅度 [get_bd_cells rx_axis_axi_0]
set_property CONFIG.C_TLAST幅度 1 [get_bd_cells rx_axis_axi_0]
set_property CONFIG.C_NUM_OF_PARGS 49 [get_bd_cells rx_axis_axi_0]

# Create axi_dma IP
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property CONFIG.S2MM_SCATTER_GATHER_DISABLE 1 [get_bd_cells axi_dma_0]
set_property CONFIG.M_AXI_S2MM_ADDR_WIDTH.VALUE_SRC USER [get_bd_cells axi_dma_0]
set_property CONFIG.M_AXI_S2MM_ADDR_WIDTH.VALUE 32 [get_bd_cells axi_dma_0]
set_property CONFIG.S_AXIS_S2MM_TDATA_NUM_BYTES.VALUE_SRC USER [get_bd_cells axi_dma_0]
set_property CONFIG.S_AXIS_S2MM_TDATA_NUM_BYTES.VALUE {4} [get_bd_cells axi_dma_0]

# Connect IP to BD
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_interconnect_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXI_S2MM] [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD]
connect_bd_intf_net [get_bd_intf_pins rx_axis_axi_0/S_AXIS] [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]

# Connect interrupts and control buses
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xl_concat_0
set_property CONFIG.NUM_PORTS 2 [get_bd_cells xl_concat_0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/s2mm_introut] [get_bd_intf_pins xl_concat_0/in_0]
connect_bd_intf_net [get_bd_intf_pins rst_0/peripheral_aresetn] [get_bd_intf_pins xl_concat_0/in_1]

# Connect interrupts to PS
connect_bd_intf_net [get_bd_intf_pins xl_concat_0/concat_data] [get_bd_intf_pins zynq_ultra_ps_e_0/pl_ps_irq0]

# Export ports and validate design
make_wrapper -files [get_files kv260_dsgn.srcs/sources_1/bd/kv260_dsgn/kv260_dsgn.bd] -top
add_files [list [get_property FILE_NAME [get_files kv260_dsgn.srcs/sources_1/bd/kv260_dsgn/hdl/kv260_dsgn_wrapper.v]]]
update_compile_order -fileset sim_1

# Assign addresses and validate design
assign_bd_address
validate_bd_design

puts "Design created successfully"
