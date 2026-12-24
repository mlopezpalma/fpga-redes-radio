// 35b-rgmii-tx en la Colorlight i5: cada milisegundo, una trama UDP con 512
// muestras de 16 bits de un contador (big-endian) por el PHY 0 (B50612D,
// RGMII a 1 Gb/s). El PLL pasa de 25 a 125 MHz; los ODDRX1F sacan los dos
// nibbles por flanco y TXC sin desfase (el retardo lo pone el PHY, como en
// LiteX con tx_delay = 0: comprobar en la placa).
module top_colorlight_i5 (
    input  wire       clk25,
    output wire       eth_txc,
    output wire [3:0] eth_txd,
    output wire       eth_tx_ctl,
    output wire       eth_rst_n,
    output wire       eth_mdc,
    output wire       led_n
);
    localparam LONG = 1024, AW = 10, PERIODO = 125000;   // 1 ms a 125 MHz
    wire clk, fijo;
    pll125 pll (.clkin(clk25), .clkout0(clk), .locked(fijo));

    // reset del PHY: unos 8 ms a nivel bajo tras configurar; reset del diseño
    reg [20:0] espera = 0;
    always @(posedge clk) if (!espera[20]) espera <= espera + 1'b1;
    assign eth_rst_n = espera[20];
    assign eth_mdc = 1'b0;
    wire rst = !fijo || !espera[20];

    // generador de muestras: llena la RAM cuando no hay trama y la pide
    // cada milisegundo
    reg [AW-1:0] dir = 0;
    reg [15:0]   muestra = 0;
    reg [16:0]   reloj_ms = 0;
    reg          llenando = 1'b0, lleno = 1'b0, envia = 1'b0;
    wire         ocupado;
    wire [7:0]   dato = dir[0] ? muestra[7:0] : muestra[15:8];
    always @(posedge clk) begin
        envia <= 1'b0;
        reloj_ms <= (reloj_ms == PERIODO - 1) ? 17'd0 : reloj_ms + 1'b1;
        if (rst) begin
            llenando <= 1'b0;
            lleno <= 1'b0;
            dir <= 0;
        end else if (llenando) begin
            dir <= dir + 1'b1;
            if (dir[0]) muestra <= muestra + 1'b1;
            if (dir == LONG - 1) begin
                llenando <= 1'b0;
                lleno <= 1'b1;
            end
        end else if (lleno) begin
            if (reloj_ms == 0 && !ocupado) begin
                envia <= 1'b1;
                lleno <= 1'b0;
            end
        end else if (!ocupado && !envia)
            llenando <= 1'b1;     // la trama anterior ya ha leído la RAM
    end

    wire [3:0] d_sub, d_baj;
    wire       c_sub, c_baj;
    udp_rgmii #(.LONG(LONG), .AW(AW)) nucleo (
        .clk(clk), .rst(rst), .escribe(llenando), .dir(dir),
        .dato(dato), .envia(envia), .ocupado(ocupado),
        .d_sub(d_sub), .d_baj(d_baj), .ctl_sub(c_sub), .ctl_baj(c_baj));

    // salidas DDR: D0 en la subida, D1 en la bajada
    genvar i;
    generate for (i = 0; i < 4; i = i + 1) begin : ddr
        ODDRX1F o (.SCLK(clk), .RST(1'b0), .D0(d_sub[i]), .D1(d_baj[i]),
                   .Q(eth_txd[i]));
    end endgenerate
    ODDRX1F octl (.SCLK(clk), .RST(1'b0), .D0(c_sub), .D1(c_baj),
                  .Q(eth_tx_ctl));
    ODDRX1F otxc (.SCLK(clk), .RST(1'b0), .D0(1'b1), .D1(1'b0), .Q(eth_txc));

    // LED: cambia cada 512 tramas (medio segundo)
    reg [9:0] tramas = 0;
    always @(posedge clk) if (envia) tramas <= tramas + 1'b1;
    assign led_n = ~tramas[9];
endmodule
