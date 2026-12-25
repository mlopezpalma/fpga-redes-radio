set_param general.maxThreads 4

# Crear el proyecto Vivado
create_project kv260_som kv260_som -part xck26-sfvc784-2LV-c

# Configurar zynq_ultra_ps_e_0
create_ip -name zynq_ultra_ps_e -version 3.5 -module_name zynq_ultra_ps_e_0
set_property preset kria_kv260_som [get_ips zynq_ultra_ps_e_0]
set_property CONFIG.AxiPerfMonOff "1" [get_ips zynq_ultra_ps_e_0]
set_property CONFIG.AxiPMAxMaster "32" [get_ips zynq_ultra_ps_e_0]
set_property CONFIG.PeripheralClockFrequency 100000000 [get_ips zynq_ultra_ps_e_0]

# Configurar proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 sys_rst_0

# Configurar smartconnect para la conexión PS a esclavos AXI4-Lite
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 sc_0

# Configurar libro-fpga IP
create_ip -name libro-fpga -version 1.0 -module_name libro_fpga_0
set_property CONFIG.axi_ab_tuser_width 1 [get_ips libro_fpga_0]
set_property CONFIG.axi_ab_tlast_width 1 [get_ips libro_fpga_0]
set_property CONFIG.axi_c_data_width 384 [get_ips libro_fpga_0]

# Configurar axi_dma IP
create_ip -name axi_dma -version 7.2 -module_name axi_dma_0
set_property CONFIG.SGEnable "0" [get_ips axi_dma_0]
set_property CONFIG.MemBaseAddr 0x43C00000 [get_ips axi_dma_0] ;# Dirección base de memoria, ajustar según sea necesario
set_property CONFIG.MemDataWidth 64 [get_ips axi_dma_0]

# Configurar axis_dwidth_converter IP
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:1.2 axis_dwidth_conv_0
set_property CONFIG.InDataWidth 384 [get_bd_cells axis_dwidth_conv_0]
set_property CONFIG.OutDataWidth 64 [get_bd_cells axis_dwidth_conv_0]

# Configurar smartconnect para la conexión de datos
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 sc_data_0

# Configurar xlconcat para conectar los interrupciones
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xl_concat_0
add_instance_port {mm2s_introut} [get_bd_pins axi_dma_0/m_axi_mm2s_aruser] -dir O -type Signal
add_instance_port {s2mm_introut} [get_bd_pins axi_dma_0/m_axi_s2mm_aruser] -dir O -type Signal
add_instance_port {irq} [get_bd_pins sys_rst_0/peripheral_aresetn] -dir I -type Signal

# Configurar assign_bd_address
create_bd_cell -type ip -vlnv xilinx.com:ip:assign_bd_address:3.0 assign_bd_addr_0

set_property CONFIG.AxiAddrWidth 28 [get_bd_cells sc_data_0]
set_property CONFIG.AxiDataWidth 64 [get_bd_cells sc_data_0]

# Conectar interfaces
connect_bd_intf_net -intfnet [get_bd_intf_nets axi_dma_0/m_axis_mm2s] -src [get_bd_pins axis_dwidth_conv_0/dout] -dst [get_bd_pins sc_data_0/S_AXI]
connect_bd_intf_net -intfnet [get_bd_intf_nets sc_data_0/M_AXI] -src [get_bd_pins axi_dma_0/s_axis_s2mm] -dst [get_bd_pins axis_dwidth_conv_0/in]

# Conectar interrupciones
connect_bd_signal [get_bd_pins sys_rst_0/peripheral_aresetn] [get_bd_pins xl_concat_0/dout]
connect_bd_signal [get_bd_pins sc_data_0/m_axi_aruser] [get_bd_pins xl_concat_0/din0]
connect_bd_signal [get_bd_pins sc_data_0/m_axi_awuser] [get_bd_pins xl_concat_0/din1]

# Validar diseño
validate_bd_design -force

# Paquetizar y validar IP
set_property ip_repo_paths {<path_to_repo>} [current_project]
update_ip_catalog
ipx::package_project -root_dir <path_to_repo>/kv260_som -vendor xilinx.com -library kv260_som -taxonomy /UserIP -import_files -set_current true

# Ejecutar el juez para validar el diseño
tools::ip_vivado.py validate_bd_design
