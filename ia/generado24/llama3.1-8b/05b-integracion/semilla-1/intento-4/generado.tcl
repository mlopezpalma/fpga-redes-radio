set_param general.maxThreads 4

# Obtener la cantidad de argumentos
set argc [info commands]

if { $argc != 3 } {
    puts "Error: debe proporcionar tres argumentos, el nombre del proyecto, la ruta del repositorio IP y la ruta de salida."
    exit 1
}

# Obtener los parámetros del proyecto
set project_name kv260_design
set repo_ip [lindex $argv 1]
set output_dir [lindex $argv 2]

create_project $project_name -part xck26-sfvc784-2LV-c -board_part xilinx.com:kv260_som:part0:1.4

add_files -norecurse -fileset sources_1 { \
    [get_property repository_paths $project_name]/zynq_ultra_ps_e.v \
    [get_property repository_paths $project_name]/proc_sys_reset.v \
    [get_property repository_paths $project_name]/SmartConnect.v \
}

add_files -norecurse -fileset ip_files { \
    $repo_ip/libro-fpga:libro:fifo_sinc_axi:1.0/fifo_sinc_0.xci \
}

make_bd_design

current_bd_design $project_name

apply_bd_automation -interface clk -name auto_clk_wiz -filter IBCLK~pl_clk0 -param "clk_name pl_clk0" -view bd
apply_bd_automation -interface reset -name auto_reset_wiz -filter IBRESET~peripheral_aresetn -param "reset_name peripheral_aresetn" -view bd

make_bd_pins_and_site_tieoffs $project_name

create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:9.1 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32} CONFIG.pl_clk0 {100MHz}] [get_bd_cells zynq_ultra_ps_e_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

create_bd_cell -type ip -vlnv xilinx.com:ip:SmartConnect:1.1 SmartConnect_0
set_property -dict [list CONFIG.M_AXI_HPM0_FPD {zynq_ultra_ps_e_0/M_AXI_HPM0_FPD}] [get_bd_cells SmartConnect_0]

apply_bd_automation -interface s_axi -name auto_fifo_sinc -filter IBFIFO~fifo_sinc_0 -param "s_axi_name M_AXI_HPM0_FPD" -view bd
set_property -dict [list CONFIG.s_axis_x {zynq_ultra_ps_e_0/M_AXI_HPM0_FPD}] [get_bd_cells fifo_sinc_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo:2.1 axis_data_fifo_0
set_property -dict [list CONFIG.M_AXIS {fifo_sinc_0/s_axis_x}] [get_bd_cells axis_data_fifo_0]
connect_bd_net -net fifo_sinc_0/m_axis_y[get_pins {fifo_sinc_0/m_axis_y}]
connect_bd_net -net axis_data_fifo_0/M_AXIS[get_pins {axis_data_fifo_0/M_AXIS}]

assign_bd_address
validate_bd_design
save_bd_design

exit
