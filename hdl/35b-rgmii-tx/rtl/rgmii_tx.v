// 35b-rgmii-tx: de GMII (8 bits por ciclo) a RGMII (4 bits por flanco).
// Registra las dos mitades que entran en los ODDR de la placa: d_sub sale
// en el flanco de subida de TXC y d_baj en el de bajada. TX_CTL lleva TX_EN
// en la subida y TX_EN xor TX_ER en la bajada (RGMII 2.0, tabla 3).
module rgmii_tx (
    input  wire       clk,          // 125 MHz a 1 Gb/s
    input  wire       rst,
    input  wire [7:0] txd,
    input  wire       tx_en,
    input  wire       tx_er,
    output reg  [3:0] d_sub,        // TXD[3:0] en la subida
    output reg  [3:0] d_baj,        // TXD[7:4] en la bajada
    output reg        ctl_sub,      // TX_EN
    output reg        ctl_baj       // TX_EN ^ TX_ER
);
    always @(posedge clk) begin
        if (rst) begin
            ctl_sub <= 1'b0;
            ctl_baj <= 1'b0;
        end else begin
            ctl_sub <= tx_en;
            ctl_baj <= tx_en ^ tx_er;
        end
        d_sub <= txd[3:0];
        d_baj <= txd[7:4];
    end
endmodule
