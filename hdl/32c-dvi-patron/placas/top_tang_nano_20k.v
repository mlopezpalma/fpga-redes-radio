// 32c en la Tang Nano 20K: salida DVI por el conector HDMI. PLL de 27 MHz
// al reloj de bit (FCLK, 5 x píxel porque OSER10 saca dos bits por ciclo),
// CLKDIV entre 5 para el reloj de píxel, tres OSER10 de datos y uno para
// el reloj (0000011111), y cuatro salidas diferenciales TLVDS_OBUF.
// `define MODO_720P: 1280 x 720 a 60 Hz (74,25 MHz); si no, 640 x 480.
module top_tang_nano_20k (
  input  wire       clk,           // 27 MHz
  input  wire       s1,            // patilla 88: reset
  input  wire       s2,            // patilla 87: cambia de patrón
  output wire       tmds_clk_p, tmds_clk_n,
  output wire [2:0] tmds_d_p, tmds_d_n,
  output wire [5:0] leds_n
);
  wire fclk, pclk, bloqueo, rst;
`ifdef MODO_720P
  localparam IDIV = 3, FBDIV = 54, ODIV = 2;     // 27·55/4 = 371,25 MHz
`else
  localparam IDIV = 2, FBDIV = 13, ODIV = 4;     // 27·14/3 = 126 MHz
`endif
  rPLL #(.FCLKIN("27"), .IDIV_SEL(IDIV), .FBDIV_SEL(FBDIV), .ODIV_SEL(ODIV),
         .DEVICE("GW2AR-18C"))
    pll (.CLKIN(clk), .CLKOUT(fclk), .LOCK(bloqueo), .CLKOUTP(), .CLKOUTD(),
         .CLKOUTD3(), .RESET(1'b0), .RESET_P(1'b0), .CLKFB(1'b0),
         .FBDSEL(6'b0), .IDSEL(6'b0), .ODSEL(6'b0), .PSDA(4'b0),
         .DUTYDA(4'b0), .FDLY(4'b0));
  CLKDIV #(.DIV_MODE("5")) div (.HCLKIN(fclk), .RESETN(bloqueo),
                                .CALIB(1'b0), .CLKOUT(pclk));
  arranque a (.clk(pclk), .pulsado(s1 | !bloqueo), .rst(rst));

  // botón s2 muestreado cada 2^18 ciclos (antirrebote) y flanco de subida
  reg [17:0] lento = 0;
  reg [1:0]  boton = 0;
  reg [1:0]  sel = 0;
  always @(posedge pclk) begin
    lento <= lento + 1'b1;
    if (lento == 0) boton <= {boton[0], s2};
    if (lento == 0 && boton == 2'b01) sel <= sel + 1'b1;
  end

  wire [9:0] q0, q1, q2;
`ifdef MODO_720P
  dvi_patron #(.H_ACT(1280), .H_FP(110), .H_SYNC(40), .H_BP(220),
               .V_ACT(720), .V_FP(5), .V_SYNC(5), .V_BP(20),
               .H_POL(1), .V_POL(1))
`else
  dvi_patron
`endif
    u (.clk(pclk), .rst(rst), .sel(sel), .tmds0(q0), .tmds1(q1), .tmds2(q2));

  // serializadores 10:1; D0 sale primero (q[0], como pide DVI 1.0)
  wire [39:0] pal = {10'b0000011111, q2, q1, q0};
  wire [3:0]  ser;
  genvar i;
  generate
    for (i = 0; i < 4; i = i + 1) begin : canal
      OSER10 s (.PCLK(pclk), .FCLK(fclk), .RESET(rst), .Q(ser[i]),
        .D0(pal[10*i]),   .D1(pal[10*i+1]), .D2(pal[10*i+2]), .D3(pal[10*i+3]),
        .D4(pal[10*i+4]), .D5(pal[10*i+5]), .D6(pal[10*i+6]), .D7(pal[10*i+7]),
        .D8(pal[10*i+8]), .D9(pal[10*i+9]));
    end
  endgenerate
  TLVDS_OBUF salida [3:0] (.I(ser), .O({tmds_clk_p, tmds_d_p}),
                           .OB({tmds_clk_n, tmds_d_n}));

  // LED (se encienden a 0): patrón elegido y latido del reloj de píxel
  reg [24:0] latido = 0;
  always @(posedge pclk) latido <= latido + 1'b1;
  assign leds_n = ~{latido[24], bloqueo, 2'b00, sel};
endmodule
