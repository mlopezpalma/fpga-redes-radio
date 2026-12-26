# Establece el número máximo de hilos a 4
set_param general.maxThreads 4

# Crea un nuevo proyecto en la carpeta especificada
create_project -name design_1 -part xck26-sfvc784-2LV-c -force [lindex $argv 1]

# Agrega las IP al proyecto
add_files -norecurse [lindex $argv 0]/libro-fpga/libro/mod_qpsk_axi/1.0/mod_qpsk_axi.xci
add_files -norecurse [lindex $argv 0]/libro-fpga/libro/demod_qpsk_axi/1.0/demod_qpsk_axi.xci

# Crea el bloque de diseño
create_bd_design -name design_1

# Agrega el PS zynq_ultra_ps_e con el preset de la placa
make_bd_pin ps7_FCLK_CLK0 [get_bd_pins ps7/FCLK_CLK0]
apply_bd_automation -interface clk -name auto_generated_mig7s_clk_wiz_fclk0_clk_out~1 -instance mig7s_clk_wiz_fclk0/clk_out1 -filter {CELL IS Mig7sClkWiz}
create_bd_intf_pin -interface AXI4 -name FPD_M_AXI_HPM0_FPD -type slave
connect_bd_intf_net [get_bd_intf_pins ps7/FPD_M_AXI_HPM0_FPD] [get_bd_intf_pins mig7s_clk_wiz_fclk0/FPD_M_AXI_HPM0_FPD]

# Agrega el M_AXI_HPM0_FPD de 32 bits
make_bd_pin pl_clk0_100MHz [get_bd_pins ps7/pl_clk0]
create_bd_intf_pin -interface AXI4 -name FPD_M_AXI_HPM0_FPD -type slave

# Agrega un Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.1 proc_sys_reset_0
connect_bd_net [get_bd_pins ps7/ps7_aresetn] [get_bd_pins proc_sys_reset_0/ext_resetin]

# Agrega un AXI SmartConnect con una salida por IP hacia su s_axi
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartaconnect:2.1 axi_smartconnect_0
connect_bd_intf_net [get_bd_intf_pins ps7/s_axi] [get_bd_intf_pins axi_smartconnect_0/M00_AXI]
connect_bd_intf_net [get_bd_intf_pins demod_qpsk_axi/AXI] [get_bd_intf_pins axi_smartconnect_0/S00_AXI]

# Conecta los flujos de la lista
connect_bd_intf_net [get_bd_intf_pins mod_qpsk_axi/M_AXIS_IQ] [get_bd_intf_pins demod_qpsk_axi/S_AXIS_IQ]
make_bd_intf_pins_external -intf_obj [get_bd_intf_pins demod_qpsk_axi/M_AXIS_Z]

# Conecta las interrupciones
connect_bd_net [get_bd_pins mod_qpsk_axi/tuser] [get_bd_pins demod_qpsk_axi/tuser]
connect_bd_net [get_bd_pins demod_qpsk_axi/aresetn] [get_bd_pins ps7/aresetn]

# Asigna la dirección de memoria a cada IP
assign_bd_address -interface AXI4 -addr 0x00000000 mod_qpsk_axi/S_AXI
assign_bd_address -interface AXI4 -addr 0x10000000 demod_qpsk_axi/S_AXI

# Valida el diseño sin errores
validate_bd_design

# Exporta el diseño al archivo HDL
write_bd_tcl design_1.tcl
