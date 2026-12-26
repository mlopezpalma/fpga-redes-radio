# Establece el número máximo de hilos a 4
set_param general.maxThreads 4

# Crea un proyecto vacío con la placa xilinx.com:kv260_som:part0:1.4
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Agrega el libro-fpga como fuente de IP
set repo_path $argv[1]
if { [string length $repo_path] == 0 } {
   puts "Error: El repositorio no se ha proporcionado"
   exit 1
}
add_files -norecurse [glob -nocomplain ${repo_path}/libro-fpga/libro/estereo_sad_axi/v1_0/*]

# Crea el bloque PS con el preset de la placa y los puertos necesarios
create_bd_design -name kv260_ps -library ip -path /kv260_ps

add_bd_intf_port -interface m_axis_par -bd interconnect -ref ps_m_axis_par -ofinst ps_zynq_ultra_ps_e ps_m_axis_par

# Crea el bloque AXI4-Stream Data FIFO
create_bd_design -name kv260_fifo1 -library ip -path /kv260_fifo1

add_bd_intf_port -interface m_axis_disp -bd interconnect -ref fifo1_m_axis_disp -ofinst axis_data_fifo fifo1_m_axis_disp

# Crea el bloque AXI4-Stream Data FIFO
create_bd_design -name kv260_fifo2 -library ip -path /kv260_fifo2

add_bd_intf_port -interface s_axis_par -bd interconnect -ref ps_s_axis_par -ofinst axis_data_fifo ps_s_axis_par

# Aplica la automatización de diseño para los bloques SmartConnect y Processor System Reset
apply_bd_automation -flow {Part:axi_zynq_ultra_ps_e}  -interface s_axi -name auto_template_w1 -view pin1_w1 -language none

apply_bd_automation -flow {Part:axi_zynq_ultra_ps_e}  -interface m_axi -name auto_template_w2 -view pin1_w2 -language none

# Configura el puerto externo del AXI4-Stream Data FIFO
create_bd_intf_port -interface axi4stream -bd interconnect -ref fifo1_s_axis_par -ofinst axis_data_fifo ps_s_axis_par

set_property -dict [list CONFIG.FIFO_DEPTH {512} CONFIG.S_AXIS_PAR_WIDTH {32}] [get_bd_intf_pins axis_data_fifo/s_axis_par]

# Configura el puerto externo del AXI4-Stream Data FIFO
create_bd_intf_port -interface axi4stream -bd interconnect -ref fifo2_m_axis_disp -ofinst axis_data_fifo fifo1_m_axis_disp

set_property -dict [list CONFIG.M_AXIS_DISP_WIDTH {32}] [get_bd_intf_pins axis_data_fifo/m_axis_disp]

# Configura el reloj y reset de los bloques
set_property -dict [list CONFIG.FPCLK0_FREQ {100} CONFIG.PS_S_AXI_FPD {1}] [get_bd_cells ps_zynq_ultra_ps_e]
set_property -dict [list CONFIG.M00_AXIS_FPD {1}] [get_bd_intf_pins axis_data_fifo/m_axis_disp]

# Asigna la dirección de los puertos externos
assign_bd_address -tree [get_bd_addr_wrs /kv260_design/sys_axi/Reg] -range 0x00010000

# Valida el diseño sin errores
validate_bd_design -design kv260_design
