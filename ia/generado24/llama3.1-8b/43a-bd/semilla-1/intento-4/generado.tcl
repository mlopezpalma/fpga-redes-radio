# Configurar parámetros generales
set_param general.maxThreads 4

# Obtener la ruta del repositorio desde los argumentos
if { $argc != 2 } {
    puts "Error: Debe proporcionar la ruta del repositorio como argumento"
    exit 1
}
set REPO_PATH [lindex $argv 0]

# Crear un nuevo diseño de bloques
create_bd_design -name design_1

# Agregar PS zynq_ultra_ps_e con preset de la placa KV260
create_bd_cell -type ip -vlnv xilinx.com:zynq_ultra_ps_e:1.4 {ps_zynq_ultra_ps_e_0}
apply_bd_automation -interface ps7_simpledds -name auto_enable_bd_tcl PS7 SimpleDDS IP -filter PS7 SimpleDDS [get_bd_cells ps_zynq_ultra_ps_e_0] -context 1
set_property -dict [list CONFIG.PS7_SIMPLEDDS_HAS_AXI {1} CONFIG.PS7_SIMPLEDDS_HAS_FPD {1}] [get_bd_cells ps_zynq_ultra_ps_e_0]

# Agregar M_AXI_HPM0_FPD de 32 bits y pl_clk0 a 100 MHz
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio_rtl:2.1 {m_axi_hpm0_fpd_0}
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32} CONFIG.M_AXI_HPM0_FPD_FREQ {100}] [get_bd_cells m_axi_hpm0_fpd_0]

# Agregar AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:2.1 {axi_smartconnect_0}

# Agregar Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 {processor_system_reset_0}

# Crear xlslice para tomar bits 15:8 del conduit seno y sacarlos a un puerto externo dac[7:0]
create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:2.1 {xlslice_0}
set_property -dict [list CONFIG.DIN_PORT {seno_conduit_0} CONFIG.DIN_PARTSELECT {15:8}] [get_bd_cells xlslice_0]
create_bd_port -name dac[7:0] -dir O

# Crear puerto externo para coseno
create_bd_port -name coseno -dir O

# Agregar repositorios necesarios al diseño
set_property bd_repo_references {[file normalize $REPO_PATH/libro-fpga/libro/nco_axi/1.0]} [current_bd_design]

# Asignar direcciones de memoria a las IPs
assign_bd_address -interface axi -offset 0x40000000 -range 0x10000000 m_axi_hpm0_fpd_0/M_AXI_HPM0_FPD

# Validar diseño sin errores
validate_bd_design -design $::env(DESIGN_NAME) -lint only
