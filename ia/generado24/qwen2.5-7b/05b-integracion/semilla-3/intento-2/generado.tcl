set_param general.maxThreads 4
set repo_ip [lindex $argv 0]
set out_dir [lindex $argv 1]

create_project kv260 ${out_dir}/kv260 -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_ip_catalog -rebuild

# Asegurarse de que el archivo .xci exista antes de leerlo
if {[file exists ${repo_ip}/libro-fpga/libro/fifo_sinc_axi_0.xci]} {
    read_ip ${repo_ip}/libro-fpga/libro/fifo_sinc_axi_0.xci
} else {
    puts "El archivo ${repo_ip}/libro-fpga/libro/fifo_sinc_axi_0.xci no existe. Asegúrate de que la ruta sea correcta."
    exit 1
}

create_bd_design kv260
apply_bd_automation -rule xilinx.com:bd_rule:zynq -config {use_single_instance 1 enable_pl_dpm "Use default settings" master_apm "Auto" } [get_bd_designs kv260]
set zynq [get_bd_cells zynq processing_system7_0]
set_property -dict [list CONFIG.PCW_FPGA0_PERIPHERAL_BASE {0x40000000} CONFIG.PCW_FPGA1_PERIPHERAL_BASE {0x80000000} CONFIG.PCW_USE_M_AXI_GP0 1 CONFIG.M_AXI_GPP_DATA_WIDTH {32} CONFIG.M_AXI_GPP_ADDR_WIDTH {32}] $zynq
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0
create_bd_pin [list -name s_axi_aclk]
set_property -dict [list CONFIG.clk0 {100} CONFIG.en_trig 1] $zynq
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.2 smart_connect_0
create_bd_pin [list -name s_axi_aclk]
set_property -dict [list CONFIG.c_include_reset_signal "true" CONFIG.c_num_of_output_ports {1} CONFIG.c_num_of_input_ports {1}] $zynq
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {s00_reg {R_Wr_Data_WIDTH 32 R_Rd_Data_WIDTH 32 R_Wr_ABus 8 R_Rd_ABus 8 R_Wr_SAbus 8 R_Rd_SAbus 8} s01_reg { } s02_reg { } s03_reg { }} [get_bd_intf_pins smart_connect_0/M_AXI_HPM0_FPD]
create_bd_cell -type ip -vlnv xilinx.com:ip:fifo_generator:13.2 fifo_sinc_0
set_property -dict [list CONFIG.C_APPLICATION_TYPE {Synchronous} CONFIG.C_FIFO_WRITE_DEPTH {16} CONFIG.C_USE_ADV_FEATURES {1} CONFIG.C_SYNCHRONIZATION_STAGES {4}] $fifo_sinc_0
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {s00_reg {R_Wr_Data_WIDTH 32 R_Rd_Data_WIDTH 32 R_Wr_ABus 8 R_Rd_ABus 8 R_Wr_SAbus 8 R_Rd_SAbus 8} s01_reg { } s02_reg { } s03_reg { }} [get_bd_intf_pins fifo_sinc_0/M_AXIS]
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo:2.0 axis_data_fifo_0
set_property -dict [list CONFIG.TDATA_NUM_BYTES {2} CONFIG.C_FIFO_DEPTH 16] $axis_data_fifo_0
connect_bd_intf_net [get_bd_intf_pins smart_connect_0/M_AXIS] [get_bd_intf_pins axis_data_fifo_0/S_AXIS]
connect_bd_intf_net [get_bd_intf_pins axis_data_fifo_0/M_AXIS] [get_bd_intf_pins fifo_sinc_0/s_axis]
set_property -dict [list CONFIG.aclk $zynq/s_axi_aclk CONFIG.arstn [get_bd_pins proc_sys_reset_0/peripheral_aresetn]] $zynq
validate_bd_design
save_project_as ${out_dir}/kv260.xpr
