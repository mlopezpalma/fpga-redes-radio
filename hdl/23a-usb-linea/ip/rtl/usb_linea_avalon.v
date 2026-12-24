// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 23a-usb-linea: «Línea USB de velocidad completa» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module usb_linea_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [7:0]    asi_tx_data,
    input  wire          asi_tx_valid,
    output wire          asi_tx_ready,
    input  wire          asi_tx_startofpacket,
    input  wire          asi_tx_endofpacket,
    input  wire          asi_tx_channel,
    output wire [7:0]    aso_rx_data,
    output wire          aso_rx_valid,
    input  wire          aso_rx_ready,
    output wire          ins_irq_irq,
    output wire          coe_dp_o,
    output wire          coe_dn_o,
    output wire          coe_oe,
    input  wire          coe_dp_i,
    input  wire          coe_dn_i
);
    wire clk_i = clk;
    wire rst_i = reset;
    wire          wr_en, wr_err, rd_err;
    wire [1:0]    wr_idx, rd_idx;
    wire [31:0]   wr_data, rd_data;
    wire [3:0]    wr_strb;
    assign wr_en = avs_write;
    assign wr_idx = avs_address;
    assign wr_data = avs_writedata;
    assign wr_strb = avs_byteenable;
    assign rd_idx = avs_address;
    // fuera del mapa: se lee 0 y la escritura no hace nada (sin señal response)
    always @(posedge clk)
        if (avs_read) avs_readdata <= rd_data;
    usb_linea_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_tx_valid(asi_tx_valid), .s_tx_ready(asi_tx_ready), .s_tx_data(asi_tx_data),
        .s_tx_last(asi_tx_endofpacket), .s_tx_user(asi_tx_channel), .m_rx_valid(aso_rx_valid),
        .m_rx_ready(aso_rx_ready), .m_rx_data(aso_rx_data), .irq(ins_irq_irq), .dp_o(coe_dp_o),
        .dn_o(coe_dn_o), .oe(coe_oe), .dp_i(coe_dp_i), .dn_i(coe_dn_i)
    );
endmodule
