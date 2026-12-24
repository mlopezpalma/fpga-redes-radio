// Radio cognitiva (60b): detecta los canales ocupados de una banda y clasifica la
// señal de cada uno (= modelo.py). Instancia por su ruta, sin copiarlos:
// espectrómetro de 28-e10 (FFT de 28a), CFAR de 60a, DDC de 44a y red de 53a.
module radio_cognitiva #(
  parameter C = 15                        // canales de fs/32
) (
  input  wire               clk,
  input  wire               rst,
  input  wire               barre,        // pulso: un barrido de la banda
  input  wire signed [11:0] x,            // ADC: una muestra por ciclo
  output reg                ocu_val,      // un ciclo: máscara de ocupación
  output reg  [C-1:0]       ocu_mask,     // bit c-1: canal c ocupado
  output reg                cls_val,      // un ciclo: un canal clasificado
  output reg  [3:0]         cls_canal,
  output reg  [3:0]         cls_clase,    // 0 AM, 1 FM, 2 QPSK, 3 OFDM, 4 LoRa
  output reg  signed [31:0] cls_punt,     // logit de la clase
  output reg  [23:0]        cls_t,        // muestra (desde barre) en que arrancó su DDC
  output reg  [63:0]        cls_rasgos,   // los ocho rasgos de 8 bits
  output reg                fin           // un ciclo: barrido terminado
);
  // ---- detección: espectro de 8 tramas de 128 puntos y CA-CFAR
  wire        e_val;
  wire [6:0]  e_k;
  wire [34:0] e_pot;
  espectrometro #(.N(128), .W(16), .L(3)) u_esp (.clk(clk), .rst(rst), .ent_val(1'b1),
    .ent_re({x, 4'b0}), .ent_im(16'sd0), .sal_val(e_val), .sal_k(e_k), .sal_pot(e_pot));
  wire          o_val;
  wire [C-1:0]  o_mask;
  cfar #(.C(C)) u_cfar (.clk(clk), .rst(rst), .ent_val(e_val), .ent_k(e_k), .ent_pot(e_pot),
    .det_val(), .det_k(), .det(), .ocu_val(o_val), .ocu_mask(o_mask), .ocupado());

  // ---- clasificación: DDC al canal, rasgos y red 8-16-5
  reg  [31:0] fcw;
  reg         ddc_rst;
  wire signed [17:0] yi, yq;
  wire        y_val;
  ddc u_ddc (.clk(clk), .rst(rst || ddc_rst), .fcw(fcw), .x(x),
             .y_i(yi), .y_q(yq), .y_val(y_val));
  wire        f_val;
  wire [63:0] f;
  rasgos u_ras (.clk(clk), .rst(rst), .ini(ddc_rst), .y_val(y_val), .y_i(yi), .y_q(yq),
                .f_val(f_val), .f(f));
  wire        r_val;
  wire [3:0]  r_clase;
  wire signed [31:0] r_punt;
  mlp #(.N0(8), .N1(16), .N2(5), .P(8)) u_red (.clk(clk), .rst(rst), .ent_val(f_val),
    .ent_dato(f), .listo(), .val_sal(r_val), .clase(r_clase), .punt(r_punt));

  // ---- control del barrido
  localparam REPOSO = 2'd0, ESPERA = 2'd1, ARRANCA = 2'd2, CLASIFICA = 2'd3;
  reg [1:0]   est;
  reg [23:0]  cnt, t_ini;
  reg [C-1:0] pend;
  reg [63:0]  f_ult;
  reg [3:0]   j;
  integer i;
  always @(*) begin                         // el canal pendiente más bajo
    j = 0;
    for (i = C; i >= 1; i = i - 1)
      if (pend[i-1]) j = i;
  end
  always @(posedge clk) begin
    cnt     <= barre ? 24'd0 : cnt + 1'b1;
    ddc_rst <= 1'b0;
    ocu_val <= 1'b0;
    cls_val <= 1'b0;
    fin     <= 1'b0;
    if (f_val) f_ult <= f;
    if (rst) begin
      est <= REPOSO;  fcw <= 0;
    end else case (est)
      REPOSO: if (barre) est <= ESPERA;
      ESPERA: if (o_val) begin
        ocu_val <= 1'b1;  ocu_mask <= o_mask;  pend <= o_mask;  est <= ARRANCA;
      end
      ARRANCA: if (pend == 0) begin
        fin <= 1'b1;  est <= REPOSO;
      end else begin                        // DDC al centro de j: FCW = j·2^27
        fcw <= {1'b0, j, 27'd0};
        ddc_rst <= 1'b1;
        t_ini <= cnt + 24'd3;               // la 1.ª muestra del DDC tras su reset
        pend[j-1] <= 1'b0;
        cls_canal <= j;
        est <= CLASIFICA;
      end
      default: if (r_val) begin             // CLASIFICA: espera la red
        cls_val <= 1'b1;  cls_clase <= r_clase;  cls_punt <= r_punt;
        cls_t <= t_ini;  cls_rasgos <= f_ult;
        est <= ARRANCA;
      end
    endcase
  end
endmodule
