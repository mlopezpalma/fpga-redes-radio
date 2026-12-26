# Configurar parámetros generales
set_param general.maxThreads 4

# Crear un nuevo proyecto
create_project -name sistema_radio_qpsk -dir /home/manuel/proyectos/fabrica-agentes/80-Productos/Libro-024/repo/.construccion/ia24/vivado/llama3.1-8b/46-sistema/s1-k2/

# Agregar bloques al diseño
add_files -cflags {-include_dirs {/path/to/repo/libro-fpga/libro/include}} \
          /path/to/repo/libro-fpga/libro/mod_qpsk_axi.xo

add_files -cflags {-include_dirs {/path/to/repo/libro-fpga/libro/include}} \
          /path/to/repo/libro-fpga/libro/demod_qpsk_axi.xo

# Agregar bloque de PS
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:rfs2_0 zynq_ultra_ps_e \
               apply_bd_automation -import_files [get_files /path/to/repo/xilinx.com:kv260_som:part0:1.4/zynq_ultra_ps_e.rbf]

# Agregar bloque de AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect_rtl:2.1 axi_smartconnect_rtl

# Conectar bloques
connect_bd_intf_net -net m_axis_iq_0 [get_bd_intf_pins mod_qpsk_axi/m_axis_iq] [get_bd_intf_pins demod_qpsk_axi/s_axis_iq]

# Agregar interrupciones
create_bd_interruption_processor_system_reset

# Conectar interrupciones
connect_bd_intf_net -net aresetn_0 [get_bd_intf_pins zynq_ultra_ps_e/aresetn] [get_bd_intf_pins demod_qpsk_axi/m_axis_z]

# Agregar reloj y conectarlo a los bloques
create_bd_clock -name pl_clk0 -period 10.000000

connect_bd_intf_net -net aclk_0 [get_bd_intf_pins mod_qpsk_axi/aclk] [get_bd_intf_pins demod_qpsk_axi/aclk]

# Agregar puertos externos para los flujos
make_bd_intf_pins_external -intf m_axis_iq_0
make_bd_intf_pins_external -intf s_axis_iq_0

# Conectar puertos a reloj y conectarlos a los bloques
connect_bd_intf_net -net m_axis_iq_0 [get_bd_intf_pins mod_qpsk_axi/m_axis_iq] [get_bd_intf_pins demod_qpsk_axi/s_axis_iq]

# Asignar direcciones de memoria a las IP
assign_bd_address -interface M_AXI_HPM0_FPD -addr 0x00000000 mod_qpsk_axi
assign_bd_address -interface M_AXI_HPM0_FPD -addr 0x10000000 demod_qpsk_axi

# Agregar bloques de reloj y conectarlos a los bloques
create_bd_clock -name peripheral_aresetn_0 -period 10.000000
connect_bd_intf_net -net peripheral_aresetn_0 [get_bd_intf_pins mod_qpsk_axi/peripheral_aresetn] [get_bd_intf_pins demod_qpsk_axi/m_axis_z]

# Validar diseño sin errores
validate_bd_design

# Exportar diseño a un archivo de proyecto
export_design -action write_coregen_files -fileset project_1 -dir /home/manuel/proyectos/fabrica-agentes/80-Productos/Libro-024/repo/.construccion/ia24/vivado/llama3.1-8b/46-sistema/s1-k2/
