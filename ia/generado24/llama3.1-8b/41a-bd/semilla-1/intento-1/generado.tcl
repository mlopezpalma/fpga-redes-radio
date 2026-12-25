set_param general.maxThreads 4

open_project -reset kria_kv260.xpr

add_files -cflags "-fselinux" libro-fpga/libro/estereo_sad_axi/1.0/hw/estereo_sad_axi.hdf

update_compile_order -fileset sources_1

create_bd_design -name kv260_design

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

add_bd_interface -interface axi4 stream axis_data_fifo_in

add_bd_interface -interface axi4 stream axis_data_fifo_out

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets s_axis_par] } -of { axis_data_fifo_in } -intf_name axis_data_fifo_in

make_bd_pins_external [get_bd_pins estereo_sad_axi/s_axis_par]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
apply_bd_automation -interface PS7 -name master_xbar -type interrupt

add_bd_intf_port -where { [get_bd_nets m_axis_disp] } -of { axis_data_fifo_out } -intf_name axis_data_fifo_out

make_bd_pins_external [get_bd_pins estereo_sad_axi/m_axis_disp]

apply_bd_automation -interface PS7 -name slave_xbar -type interrupt
