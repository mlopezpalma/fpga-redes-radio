# Configurar el número máximo de hilos
set_param general.maxThreads 4

# Cargar la plataforma KV260
create_project -name kv260_design -part xck26-sfvc784-2LV-c

# Obtener los argumentos de línea de comandos
set repo_path [get_args -nargs 1]

# Comprobar si se proporcionó el repositorio como argumento
if {[string length $repo_path] == 0} {
    puts "Error: Debe proporcionar la ruta del repositorio como argumento"
    exit 1
}

# Cargar las IP del repositorio
load_ip [file join $repo_path libro-fpga/libro/uart_axi/1.0]
load_ip [file join $repo_path libro-fpga/libro/crc_axi/1.0]

# Crear el diseño de bloques
create_bd_design -name kv260_design

# Agregar la PS Zynq UltraPS E con el preset de la placa
apply_bd_automation -interface ps7_ll_debug_port -name auto_pl_ps7_debug_ports -type embedded -variant vivado -behavioral ps7

# Agregar la PS Zynq UltraPS E
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:2.0 zynq_ultra_ps_e_0

# Conectar el reloj y los reset de la PS a las IP
connect_bd_intf_net [get_bd_nets pl_clk0] [get_bd_pins zynq_ultra_ps_e_0/clk50]
connect_bd_intf_net [get_bd_nets peripheral_aresetn] [get_bd_pins zynq_ultra_ps_e_0/peripheral_aresetn]

# Agregar M_AXI_HPM0_FPD de 32 bits
create_bd_intf_port -mode AXIMASTER -vlnv xilinx.com:interface:aximm_rtl:1.0 M_AXI_HPM0_FPD

# Conectar el reloj y los reset de la PS a M_AXI_HPM0_FPD
connect_bd_intf_net [get_bd_nets pl_clk0] [get_bd_pins M_AXI_HPM0_FPD/aclk]
connect_bd_intf_net [get_bd_nets peripheral_aresetn] [get_bd_pins M_AXI_HPM0_FPD/aresetn]

# Agregar el Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 psu_reset_ports

# Conectar el reloj y los reset de la PS a el Processor System Reset
connect_bd_intf_net [get_bd_nets pl_clk0] [get_bd_pins psu_reset_ports/clk]
connect_bd_intf_net [get_bd_nets peripheral_aresetn] [get_bd_pins psu_reset_ports/peripheral_aresetn]

# Agregar el AXI SmartConnect con una salida por IP hacia su s_axi
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_bridge:2.1 axi_smartconnect_0

# Conectar la salida por IP del AXI SmartConnect a M_AXI_HPM0_FPD
connect_bd_intf_net [get_bd_nets s_axi] [get_bd_pins M_AXI_HPM0_FPD/m_axis]

# Agregar las IP al diseño de bloques
create_bd_cell -type ip -vlnv libro-fpga:libro:uart_axi:1.0 uart_axi_0
create_bd_cell -type ip -vlnv libro-fpga:libro:crc_axi:1.0 crc_axi_0

# Conectar las IP al diseño de bloques
connect_bd_intf_net [get_bd_nets m_axis_rx] [get_bd_pins uart_axi_0/m_axis_rx]
connect_bd_intf_net [get_bd_nets s_axis_tx] [get_bd_pins uart_axi_0/s_axis_tx]
connect_bd_intf_net [get_bd_nets irq] [get_bd_pins psu_reset_ports/interrupt]

# Conectar los conduits
make_bd_pins_external txd
make_bd_pins_external rxd

# Asignar la dirección de cada IP en M_AXI_HPM0_FPD
assign_bd_address -interface m_axi -addr 0x00000000 [get_bd_intf_pins M_AXI_HPM0_FPD/m_axis]
assign_bd_address -interface m_axi -addr 0x10000000 [get_bd_intf_pins uart_axi_0/s_axi]
assign_bd_address -interface m_axi -addr 0x20000000 [get_bd_intf_pins crc_axi_0/s_axi]

# Validar el diseño
validate_bd_design

# Salir del modo batch de Vivado
exit
