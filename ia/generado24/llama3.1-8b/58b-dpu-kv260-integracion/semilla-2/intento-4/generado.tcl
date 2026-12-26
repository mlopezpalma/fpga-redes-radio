# Establecer parámetros generales
set_param general.maxThreads 4

# Abrir proyecto y crear uno nuevo si no existe
if {[file exist kria_kv260_design.xpr]} {
    open_project -reset kria_kv260_design
} else {
    create_project -name kria_kv260_design -part xck26-sfvc784-2LV-c -force
}

# Agregar repositorio de IPs
add_files -norecurse {ip_dir/libro-fpga/libro/dpu_axi/dpu_axi.srcs/xilinx_compatible/xilinx_vivado/ip/axi_dpu_0/dpu_axi_0.xci}
set_property ip_repo_paths [list $dir] [current_fileset]

# Agregar IP Zynq Ultra PS
add_ip -nodefault -location 0 [get_ips zynq_ultra_ps_e]

# Configurar la placa Xilinx KV260
set_property platform xilinx.com:kv260_som:part0:1.4 [current_project]
apply_board_preset -board xilinx.com:kv260_som:part0:1.4

# Agregar reloj de 100 MHz
create_clock -name pl_clk0 -period 10.000 -waveform {0 5} [get_ports pl_clk0]

# Agregar Clocking Wizard para obtener relojes de 300 y 600 MHz
create_clocking -name clk_wiz_0 -source [get_clocks pl_clk0] -divide_by 3 -period 10.667 -waveform {0 5} -name clk_wiz_0_out1
create_clocking -name clk_wiz_0 -source [get_clocks pl_clk0] -divide_by 6 -period 17.333 -waveform {0 5} -name clk_wiz_0_out2

# Agregar Processor System Reset por dominio
create_reset -name rst_ps -type synchronous -reset_active high -active_assert true -active_deassert false [get_clocks pl_clk0]

# Agregar AXI SmartConnect para conectar la IP al PS
add_axi_smartconnect -master [get_ports M_AXI_HPM0_FPD] -slave [get_ports s_axi] -clock [get_clocks pl_clk0]

# Agregar SmartConnect para conectar los maestros a sus puertos HP o HPC
add_axi_smartconnect -master [get_ports dpu_DPU0_M_AXI_DATA0] -slave [get_ports S_AXI_HP0_FPD] -clock [get_clocks clk_wiz_0_out1]
add_axi_smartconnect -master [get_ports dpu_DPU0_M_AXI_DATA1] -slave [get_ports S_AXI_HPC0_FPD] -clock [get_clocks clk_wiz_0_out2]
add_axi_smartconnect -master [get_ports dpu_DPU0_INSTR] -slave [get_ports S_AXI_HP1_FPD] -clock [get_clocks pl_clk0]

# Agregar IRQ a la placa Xilinx KV260
create_irq -name irq_pl_ps -source [get_clocks pl_clk0] -priority 0 -assert true -deassert false [get_ports pl_ps_irq0]

# Asignar direcciones a los maestros que ven la DDR
assign_bd_address -addr 0x00000000 -size 1024 [get_pins dpu_DPU0_M_AXI_DATA0]
assign_bd_address -addr 0x10000000 -size 1024 [get_pins dpu_DPU0_M_AXI_DATA1]

# Validar diseño sin avisos críticos
validate_bd_design -fix_naming [get_filesets sources_1] -nocrITICAL_WARNINGS_ONLY

close_project
