if {[llength $argv] == 2} {
    set_param general.maxThreads [expr [lindex $argv 1]]
    set ip_dir [file dirname [lindex $argv 0]]

    # Cargar la placa
    create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

    # Agregar la IP del libro
    add_files [glob -nocomplain -directory $ip_dir/ip/* .tcl]

    # Abrir el diseño de bloques
    open_bd design_1

    # Crear los relojes y procesos de reset
    create_bd_clock -name pclk -period 10000 ps
    create_bd_clock -name pl_clk0 -period 1000000 ps
    create_bd_logic -name processor_system_reset_pclk -type Reset 1
    create_bd_logic -name processor_system_reset_pl_clk0 -type Reset 1

    # Agregar las IP al diseño de bloques
    add_bd_cell -type ip -vlnv libro-fpga:libro:captura_dvp_axi:1.0 capture_dvp_axi_0 -path /kv260_design/design_1/capture_dvp_axi_0
    add_bd_cell -type ip -vlnv libro-fpga:libro:ecualizacion_axi:1.0 ecualizacion_axi_0 -path /kv260_design/design_1/ecualizacion_axi_0
    add_bd_cell -type ip -vlnv libro-fpga:libro:convolucion_axi:1.0 convolucion_axi_0 -path /kv260_design/design_1/convolucion_axi_0
    add_bd_cell -type ip -vlnv libro-fpga:libro:morfologia_axi:1.0 morfologia_axi_0 -path /kv260_design/design_1/morfologia_axi_0
    add_bd_cell -type ip -vlnv libro-fpga:libro:morfologia_axi:1.0 morfologia_axi_1 -path /kv260_design/design_1/morfologia_axi_1
    add_bd_cell -type ip -vlnv libro-fpga:libro:centroide_axi:1.0 centroide_axi_0 -path /kv260_design/design_1/centroide_axi_0

    # Conectar los relojes y procesos de reset a las IP
    connect_bd_intf_net -net pclk [get_bd_pins capture_dvp_axi_0/aclk] [get_bd_pins ecualizacion_axi_0/aclk]
    connect_bd_intf_net -net pl_clk0 [get_bd_pins convolucion_axi_0/m_axis_aclk] [get_bd_pins morfologia_axi_0/m_axis_aclk]
    connect_bd_intf_net -net pclk [get_bd_pins centroide_axi_0/aclk]

    # Conectar los flujos de datos entre las IP
    connect_bd_intf_net -net capture_dvp_axi_0/m_axis_y [get_bd_intf_pins ecualizacion_axi_0/s_axis_x]
    connect_bd_intf_net -net ecualizacion_axi_0/m_axis_y [get_bd_intf_pins convolucion_axi_0/s_axis_x]
    connect_bd_intf_net -net convolucion_axi_0/m_axis_y [get_bd_intf_pins morfologia_axi_0/s_axis_x]
    connect_bd_intf_net -net morfologia_axi_0/m_axis_y [get_bd_intf_pins centroide_axi_0/s_axis_x]

    # Conectar los flujos de datos con el axis_data_fifo
    create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_rtl:2.1.13 axis_data_fifo_0 -path /kv260_design/design_1/axis_data_fifo_0
    connect_bd_intf_net -net capture_dvp_axi_0/m_axis_y [get_bd_intf_pins axis_data_fifo_0/s_axis_aclk]
    connect_bd_intf_net -net axis_data_fifo_0/m_axis_aclk [get_bd_intf_pins ecualizacion_axi_0/s_axis_x]

    # Conectar las interrupciones
    create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1.13 xlconcat_0 -path /kv260_design/design_1/xlconcat_0
    connect_bd_intf_net -net ecualizacion_axi_0/irq [get_bd_pins xlconcat_0/i0]
    connect_bd_intf_net -net centroide_axi_0/irq [get_bd_pins xlconcat_0/i1]

    # Conectar los puertos externos
    make_bd_intf_pins_external capture_dvp_axi_0/m_axis_y -freq_hz 24000000
    make_bd_intf_pins_external ecualizacion_axi_0/m_axis_y -freq_hz 24000000
    make_bd_intf_pins_external convolucion_axi_0/m_axis_y -freq_hz 10000000
    make_bd_intf_pins_external morfologia_axi_0/m_axis_y -freq_hz 10000000
    make_bd_intf_pins_external centroide_axi_0/m_axis_res -freq_hz 24000000

    # Conectar los conduits
    make_bd_pins_external capture_dvp_axi_0/vsync
    make_bd_pins_external capture_dvp_axi_0/href
    make_bd_pins_external capture_dvp_axi_0/d[7:0]

    # Asignar la dirección de memoria a cada IP
    assign_bd_address -interface m_axis_hpm0_fpd capture_dvp_axi_0/m_axis_y 0x00000000
    assign_bd_address -interface m_axis_hpm0_fpd ecualizacion_axi_0/m_axis_y 0x00010000
    assign_bd_address -interface m_axis_hpm0_fpd convolucion_axi_0/m_axis_y 0x00020000
    assign_bd_address -interface m_axis_hpm0_fpd morfologia_axi_0/m_axis_y 0x00030000
    assign_bd_address -interface m_axis_hpm0_fpd centroide_axi_0/m_axis_res 0x00040000

    # Validar el diseño de bloques
    validate_bd_design

    # Aplicar el preset de la placa
    apply_bd_automation -flow {Part: xck26-sfvc784-2LV-c} -interface ps7_sysreset_rst -name auto_user_ps7_sysreset_rst 1

    # Agregar el PS y el AXI SmartConnect
    add_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7 zynq_ultra_ps_e_0 -path /kv260_design/design_1/zynq_ultra_ps_e_0
    add_bd_intf_pin -if_name M_AXI_HPM0_FPD -of_object [get_bd_cells zynq_ultra_ps_e_0] 32
    set_property -dict [list CONFIG.M00_AXI_DATA_WIDTH {32} CONFIG.M00_AXI_ID_WIDTH {1}] [get_bd_intf_pins zynq_ultra_ps_e_0/M00_AXI]
    add_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:2.1.13 axi_smartconnect_0 -path /kv260_design/design_1/axi_smartconnect_0
    connect_bd_intf_net -net zynq_ultra_ps_e_0/M00_AXI [get_bd_intf_pins axi_smartconnect_0/s_axi]

    # Conectar el PS y el AXI SmartConnect a las IP
    connect_bd_intf_net -net capture_dvp_axi_0/m_axis_y [get_bd_intf_pins zynq_ultra_ps_e_0/S00_AAXI]
    connect_bd_intf_net -net ecualizacion_axi_0/m_axis_y [get_bd_intf_pins zynq_ultra_ps_e_0/M00_AXI]

    # Finalmente, exportar el diseño de bloques
    write_bd_tcl /kv260_design/design_1/design.tcl

} else {
    puts "Error: Debes pasar los argumentos al script Tcl"
}
