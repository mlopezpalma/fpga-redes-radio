set_param general.maxThreads 4
if {[info exists argv] && [llength $argv] >= 2} {
    set repo_ip_dir [lindex $argv 0]
    if {![file exist $repo_ip_dir]} {
        puts "Error: La carpeta de IP no existe."
        exit
    }
    set out_dir [lindex $argv 1]
} else {
    puts "Error: Debe proporcionar dos argumentos: la carpeta del repositorio de IP y la carpeta de salida."
    exit
}

create_project kv260_design -part xck26-sfvc784-2LV-c -force

add_files -norecurse -fileset sources_1 [glob -nocomplain ${repo_ip_dir}/kv260/design/kv260.xci]

update_compile_order -fileset sources_1

make_wrapper -files [get_files -of_objects [get_filesets sources_1]] -top kv260 -prefix ip_kv260

create_bd_design -name kv260
add_files -norecurse -fileset sources_1 [glob -nocomplain ${repo_ip_dir}/kv260/design/zynq_ultra_ps_e.v]

apply_board_part -board xilinx.com:kv260_som:part0:1.4

make_bd_hw_tcl_src kv260 -force
update_compile_order -fileset sources_1

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.7.0 proc_sys_reset_0
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.4 smartconnect_0

apply_bd_automation -interface clk -name auto Enable_clk_wiz_0 -filter CTRL_NAME == "clk_wiz_0" [get_bd_cells clk_wiz_0]
apply_bd_automation -interface clk -name auto_pl_clk0 -filter CTRL_NAME == "pl_clk0" [get_bd_cells pl_clk0]

create_bd_cell -type ip -vlnv xilinx.com:ip:block_memory_controller:2.1 fifo_sinc_0
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32} CONFIG.S_AXIS_DATA_WIDTH {32}] [get_bd_cells fifo_sinc_0]

apply_bd_automation -interface clk -name auto_fifo_sinc_0 -filter CTRL_NAME == "fifo_sinc_0" [get_bd_cells fifo_sinc_0]
set_property -dict [list CONFIG.pl_clk0 {100} CONFIG.peripheral_aresetn {1}] [get_bd_cells pl_clk0]

apply_bd_automation -interface clk -name auto_fifo_sinc_0 -filter CTRL_NAME == "fifo_sinc_0" [get_bd_cells fifo_sinc_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:block_memory_controller:2.1 axis_data_fifo_0
set_property -dict [list CONFIG.M_AXIS_DATA_WIDTH {32} CONFIG.S_AXIS_DATA_WIDTH {32}] [get_bd_cells axis_data_fifo_0]
set_property -dict [list CONFIG.M_AXIS {fifo_sinc_0/M_AXIS} CONFIG.S_AXIS {axis_data_fifo_0/S_AXIS}] [get_bd_cells fifo_sinc_0]
set_property -dict [list CONFIG.M_AXIS {axis_data_fifo_0/M_AXIS} CONFIG.S_AXIS {fifo_sinc_0/S_AXIS}] [get_bd_cells axis_data_fifo_0]

assign_bd_address

validate_bd_design
save_bd_design
