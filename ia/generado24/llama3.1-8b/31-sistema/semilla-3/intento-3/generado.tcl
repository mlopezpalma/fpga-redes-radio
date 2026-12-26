# Establece el número máximo de hilos a 4
set_param general.maxThreads 4

# Carga la plataforma xck26-sfvc784-2LV-c
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Define la ruta al repositorio de IP y la carpeta del proyecto
set ip_repo [file normalize [concat $env(HOME)/Documents/curso-fpga/ip-repo/]]
set project_dir [file dirname [info script]]

# Verifica si el repositorio de IP existe
if {[file exists $ip_repo]} {
    # Agrega las IP al diseño
    add_files -norecurse [glob -nocomplain $ip_repo/libro-fpga/libro/pdm_pcm_axi/1.0/*.xci]
    add_files -norecurse [glob -nocomplain $ip_repo/libro-fpga/libro/fir_axi/1.0/*.xci]
    add_files -norecurse [glob -nocomplain $ip_repo/libro-fpga/libro/eco_axi/1.0/*.xci]
    add_files -norecurse [glob -nocomplain $ip_repo/libro-fpga/libro/sonometro_axi/1.0/*.xci]

    # Carga la placa KV260
    set_property platform.xilinx.com:kv260_som:part0:1.4 [current_project]

    # Crea el diseño de bloques
    create_bd_design -name kv260_design

    # Agrega el PS zynq_ultra_ps_e con el preset de la placa
    apply_bd_automation -interface clk -name auto_rst_zynq_ultra_ps_e_0 [get_bd_intf_pins ps7/S_AXI_ACLK]

    # Agrega M_AXI_HPM0_FPD de 32 bits y pl_clk0 a 100 MHz
    create_bd_intfipel -name M_AXI_HPM0_FPD -type axi_hp -interface aximm [get_bd_cells processing_system7]
    set_property -dict [list CONFIG.AXIM_WIDTH {32} CONFIG.FREQ_HZ {100000000}] $M_AXI_HPM0_FPD

    # Agrega el Processor System Reset
    create_bd_cell -name psrst [get_bd_intf_pins ps7/S_AXI_ARESETN]

    # Agrega el AXI SmartConnect con una salida por IP hacia su s_axi
    create_bd_intfipel -name M_AXI_SMARTCONNECT -type axi_hp -interface aximm [get_bd_cells processing_system7]
    set_property -dict [list CONFIG.AXIM_WIDTH {32} CONFIG.FREQ_HZ {100000000}] $M_AXI_SMARTCONNECT

    # Conecta las IP al PS
    connect_bd_intf_net -net pdm_pcm_axi_m_axis_y [get_bd_intf_pins pdm_pcm_axi/m_axis_y] [get_bd_intf_pins ps7/S_AXIS]
    connect_bd_intf_net -net fir_axi_s_axis_x [get_bd_intf_pins fir_axi/s_axis_x] [get_bd_intf_pins ps7/S_AXIS]
    connect_bd_intf_net -net eco_axi_s_axis_x [get_bd_intf_pins eco_axi/s_axis_x] [get_bd_intf_pins ps7/S_AXIS]
    connect_bd_intf_net -net sonometro_axi_s_axis_x [get_bd_intf_pins sonometro_axi/s_axis_x] [get_bd_intf_pins ps7/S_AXIS]

    # Conecta los flujos entre las IP
    connect_bd_intf_net -net pdm_pcm_axi_m_axis_y [get_bd_intf_pins fir_axi/s_axis_x]
    connect_bd_intf_net -net fir_axi_m_axis_y [get_bd_intf_pins eco_axi/s_axis_x]
    connect_bd_intf_net -net eco_axi_m_axis_y [get_bd_intf_pins sonometro_axi/s_axis_x]

    # Conecta las interrupciones
    create_bd_cell -name xlconcat [get_bd_intf_pins ps7/IRQ]
    connect_bd_intf_net -net pdm_pcm_axi_irq [get_bd_intf_pins pdm_pcm_axi/irq] [get_bd_intf_pins xlconcat/I0]
    connect_bd_intf_net -net sonometro_axi_irq [get_bd_intf_pins sonometro_axi/irq] [get_bd_intf_pins xlconcat/I1]

    # Conecta los conduits
    create_bd_cell -name pdm_clk_conduit [get_bd_intf_pins pdm_pcm_axi/pdm_clk]
    create_bd_cell -name pdm_dat_conduit [get_bd_intf_pins pdm_pcm_axi/pdm_dat]
    connect_bd_net -net pdm_clk_conduit [get_bd_pins ps7/PL_PDM_CLK]
    connect_bd_net -net pdm_dat_conduit [get_bd_pins ps7/PL_PDM_DAT]

    # Hace los puertos externos
    make_bd_intf_pins_external -intf_pins [get_bd_intf_pins ps7/S_AXIS]
    make_bd_intf_pins_external -intf_pins [get_bd_intf_pins ps7/M_AXIS]
    make_bd_intf_pins_external -intf_pins [get_bd_intf_pins ps7/IRQ]
    make_bd_pins_external -pins [get_bd_pins pdm_clk_conduit]
    make_bd_pins_external -pins [get_bd_pins pdm_dat_conduit]

    # Asigna la dirección a cada IP
    assign_bd_address -net pdm_pcm_axi_s_axi [get_bd_intf_pins pdm_pcm_axi/s_axi] [get_bd_intf_pins M_AXI_HPM0_FPD]
    assign_bd_address -net fir_axi_s_axi [get_bd_intf_pins fir_axi/s_axi] [get_bd_intf_pins M_AXI_HPM0_FPD]
    assign_bd_address -net eco_axi_s_axi [get_bd_intf_pins eco_axi/s_axi] [get_bd_intf_pins M_AXI_HPM0_FPD]
    assign_bd_address -net sonometro_axi_s_axi [get_bd_intf_pins sonometro_axi/s_axi] [get_bd_intf_pins M_AXI_HPM0_FPD]

    # Valida el diseño
    validate_bd_design

    # Exporta el diseño
    export_design -action write_bitstream -file kv260_design.bit
} else {
    puts "Error: El repositorio de IP no existe."
}
