set_param general.maxThreads 4
set repo_ip [lindex $argv 0]
set out_dir [lindex $argv 1]

create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

add_files -norecurse -fileset sources_1 {[get_property repository_path [get_filesets sources_1]]/system_bd/system.bd}

read_bd -library xilinx.com -interchange_verify off { \
    [get_property repository_path [get_filesets sources_1]]/system_bd/system.bd \
}

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

add_xilinx_board_part -board_part xilinx.com:kv260_som:part0:1.4

create_bd_design -name kv260_design -project_name kv260_design -part xck26-sfvc784-2LV-c

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

add_files -norecurse -fileset sources_1 {[get_property repository_path [get_filesets sources_1]]/zynq_ultra_ps_e/zynq_ultra_ps_e.v}

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

add_bd_interface -bdname kv260_design -interface clk_wiz_clk0 -bus_name pl_clk0
add_bd_interface -bdname kv260_design -interface rst_ps_clkgen_smg125 -bus_name peripheral_aresetn

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

add_files -norecurse -fileset sources_1 {[get_property repository_path [get_filesets sources_1]]/smartconnect/smartconnect.v}

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

apply_bd_automation -interface clk_wiz_clk0 -name auto_pl_clk0_source -type fixed -variant xck26-sfvc784-2LV-c -ref_name pl_clk0
apply_bd_automation -interface rst_ps_clkgen_smg125 -name auto_rst_ps_clkgen_smg125_instance -type simple -variant xck26-sfvc784-2LV-c -ref_name peripheral_aresetn

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

add_bd_interface -bdname kv260_design -interface axi_dma -bus_name M_AXIS_MM2S
add_bd_interface -bdname kv260_design -interface axi_dma -bus_name S_AXIS_S2MM

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

apply_bd_automation -interface SmartConnect -name auto_smartconnect_0 -type simple -variant xck26-sfvc784-2LV-c -ref_name M_AXI_HPM0_FPD
apply_bd_automation -interface SmartConnect -name auto_smartconnect_1 -type simple -variant xck26-sfvc784-2LV-c -ref_name S_AXI_HP0_FPD

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

add_files -norecurse -fileset sources_1 {[get_property repository_path [get_filesets sources_1]]/libro_fpga/suma_ventana_sv_axi/suma_ventana_sv_0.v}

apply_bd_automation -interface SmartConnect -name auto_smartconnect_2 -type simple -variant xck26-sfvc784-2LV-c -ref_name suma_ventana_sv_0

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

add_files -norecurse -fileset sources_1 {[get_property repository_path [get_filesets sources_1]]/xlconcat/xlconcat.v}

apply_bd_automation -interface SmartConnect -name auto_smartconnect_3 -type simple -variant xck26-sfvc784-2LV-c -ref_name pl_ps_irq0

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

add_files -norecurse -fileset sources_1 {[get_property repository_path [get_filesets sources_1]]/axi_dma/axi_dma.v}

apply_bd_automation -interface SmartConnect -name auto_smartconnect_4 -type simple -variant xck26-sfvc784-2LV-c -ref_name S_AXI_LITE

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

add_files -norecurse -fileset sources_1 {[get_property repository_path [get_filesets sources_1]]/proc_sys_reset/proc_sys_reset.v}

apply_bd_automation -interface SmartConnect -name auto_smartconnect_5 -type simple -variant xck26-sfvc784-2LV-c -ref_name S_AXI_HP0_FPD

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

add_files -norecurse -fileset sources_1 {[get_property repository_path [get_filesets sources_1]]/smartconnect/smartconnect.v}

apply_bd_automation -interface SmartConnect -name auto_smartconnect_6 -type simple -variant xck26-sfvc784-2LV-c -ref_name M_AXI_HPM0_FPD

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

add_files -norecurse -fileset sources_1 {[get_property repository_path [get_filesets sources_1]]/axi_dma/axi_dma.v}

apply_bd_automation -interface SmartConnect -name auto_smartconnect_7 -type simple -variant xck26-sfvc784-2LV-c -ref_name S_AXI_LITE

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

assign_bd_address -tree [get_bd_cells/axi_dma] -interface M_AXIS_MM2S -vlnv 32
assign_bd_address -tree [get_bd_cells/suma_ventana_sv_0] -interface s_axi -vlnv 32
assign_bd_address -tree [get_bd_cells/proc_sys_reset] -interface rst_ps_clkgen_smg125 -vlnv 1

make_elaboration_options -elaborate true
update_compile_order -fileset sources_1

validate_bd_design
save_bd_design

report bd
