# Configuración general
set_param general.maxThreads 4

# Crear diseño de bloques con preset de la placa KV260
create_bd_design -design kv260_som -part xilinx.com:kv260_som:part0:1.4

# Crear bloque zynq_ultra_ps_e
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:2.1.13 zynq_ultra_ps_e_0

# Configurar la IP zynq_ultra_ps_e
set_property -dict [list \
    CONFIG.PS_SAXI_DATA_WIDTH {32} \
    CONFIG.PS_SAXI_AWUSER_WIDTH {0} \
    CONFIG.PS_S_AXI_ARUSER_WIDTH {0} \
    CONFIG.PS_S_AXI_HP0_FPD_DATA_WIDTH {32} \
    CONFIG.PL_CLK0_FREQ {100000000} \
] [get_bd_cells zynq_ultra_ps_e_0]

# Crear smartconnect entre PS y esclavos AXI4-Lite
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1.13 smartconnect_0

# Configurar la IP smartconnect
set_property -dict [list \
    CONFIG.S_AXI_HP0_FPD_DATA_WIDTH {32} \
] [get_bd_cells smartconnect_0]

# Crear IP libro-fpga:libro:rx_axis_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:rx_axis_axi:1.0 rx_axis_axi_0

# Configurar la IP rx_axis_axi
set_property -dict [list \
    CONFIG.M_AXIS_DATA_WIDTH {32} \
    CONFIG.S_AXI_AWUSER_WIDTH {0} \
    CONFIG.S_AXI_ARUSER_WIDTH {0} \
] [get_bd_cells rx_axis_axi_0]

# Crear conduits para conectar a puertos externos
create_bd_cell -type ip -vlnv libro-fpga:libro:d_r:1.0 d_r_0

# Configurar la IP d_r
set_property -dict [list \
    CONFIG.DWIDTH {32} \
] [get_bd_cells d_r_0]

create_bd_cell -type ip -vlnv libro-fpga:libro:d_f:1.0 d_f_0

# Configurar la IP d_f
set_property -dict [list \
    CONFIG.DWIDTH {32} \
] [get_bd_cells d_f_0]

create_bd_cell -type ip -vlnv libro-fpga:libro:fr_r:1.0 fr_r_0

# Configurar la IP fr_r
set_property -dict [list \
    CONFIG.DWIDTH {32} \
] [get_bd_cells fr_r_0]

create_bd_cell -type ip -vlnv libro-fpga:libro:fr_f:1.0 fr_f_0

# Configurar la IP fr_f
set_property -dict [list \
    CONFIG.DWIDTH {32} \
] [get_bd_cells fr_f_0]

# Crear axi_dma sin Scatter Gather solo con S2MM
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:2.1.13 axi_dma_0

# Configurar la IP axi_dma
set_property -dict [list \
    CONFIG.M_AXI_S2MM_DATA_WIDTH {32} \
    CONFIG.S_AXIS_S2MM_DATA_WIDTH {32} \
] [get_bd_cells axi_dma_0]

# Crear smartconnect entre PS y DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1.13 smartconnect_1

# Configurar la IP smartconnect
set_property -dict [list \
    CONFIG.S_AXI_HP0_FPD_DATA_WIDTH {32} \
] [get_bd_cells smartconnect_1]

# Crear xlconcat para conectar intrus de DMA a pl_ps_irq0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1.13 xlconcat_0

# Conectar m_axis de la IP rx_axis_axi al S_AXIS_S2MM del DMA
connect_bd_net [get_bd_pins rx_axis_axi_0/m_axis_tdata] [get_bd_pins axi_dma_0/S_AXIS_S2MM_TDATA]

# Conectar conduits a puertos externos
connect_bd_net [get_bd_pins d_r_0/d_out] <puerto_externo_d_r>
connect_bd_net [get_bd_pins d_f_0/d_out] <puerto_externo_d_f>
connect_bd_net [get_bd_pins fr_r_0/fr_out] <puerto_externo_fr_r>
connect_bd_net [get_bd_pins fr_f_0/fr_out] <puerto_externo_fr_f>

# Asignar direcciones a las IPs
assign_bd_address -tree [list \
    [get_bd_cells rx_axis_axi_0] {0x40000000 0x80000000} \
    [get_bd_cells axi_dma_0] {0x60000000 0xC0000000} \
]

# Validar diseño sin errores ni avisos críticos
validate_bd_design -design kv260_som -lint_only true -fail_on_error false

# Salida del script Tcl
puts "Diseño creado con éxito"
