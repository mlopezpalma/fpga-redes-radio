// 35b-rgmii-tx: el emisor de 35a-udp seguido del adaptador RGMII. Es el
// núcleo que la placa rodea de ODDRX1F (placas/top_colorlight_i5.v).
module udp_rgmii #(
    parameter LONG = 64,
    parameter AW   = 6,
    parameter REG_RAM = 1
) (
    input  wire          clk,
    input  wire          rst,
    input  wire          escribe,
    input  wire [AW-1:0] dir,
    input  wire [7:0]    dato,
    input  wire          envia,
    output wire          ocupado,
    output wire [3:0]    d_sub,
    output wire [3:0]    d_baj,
    output wire          ctl_sub,
    output wire          ctl_baj
);
    wire [7:0] txd;
    wire       tx_en;
    udp_tx #(.LONG(LONG), .AW(AW), .REG_RAM(REG_RAM)) emisor (
        .clk(clk), .rst(rst), .escribe(escribe), .dir(dir), .dato(dato),
        .envia(envia), .ocupado(ocupado), .txd(txd), .tx_en(tx_en));
    rgmii_tx adaptador (
        .clk(clk), .rst(rst), .txd(txd), .tx_en(tx_en), .tx_er(1'b0),
        .d_sub(d_sub), .d_baj(d_baj), .ctl_sub(ctl_sub), .ctl_baj(ctl_baj));
endmodule
