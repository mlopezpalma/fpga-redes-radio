// 41b-estereo-axis: 41a con AXI-Stream de entrada y salida y registros
// AXI4-Lite, para conectarlo a un DMA en la Kria.
//   s_axis: tdata = {der, izq}, un par de píxeles por palabra
//   m_axis: tdata = {sad, disp}; tlast en el último píxel de la imagen
// La contrapresión se resuelve con créditos: se acepta un píxel si la FIFO
// de salida tiene sitio para él y para todos los que van por dentro.
// Registros (desplazamiento en bytes):
//   0x00 ID        0x36B00100
//   0x04 CTRL      escritura: bit 0 vuelve al primer píxel de la imagen
//   0x08 IMAGENES  imágenes completas enviadas
//   0x0C PARADAS   ciclos con m_axis_tvalid = 1 y m_axis_tready = 0
//   0x10 ESPERAS   ciclos con s_axis_tready = 1 y s_axis_tvalid = 0
//   0x14 GEOMETRIA {ALTO, ANCHO}, 16 bits cada uno
//   0x18 DISPARIDADES  D
//   0x1C           sin registro: responde SLVERR
module estereo_axis #(
  parameter ANCHO = 160,
  parameter ALTO  = 120,
  parameter D     = 16,
  parameter FW    = 5              // FIFO de 2^FW palabras
) (
  (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axi:s_axis:m_axis, ASSOCIATED_RESET rst" *)
  input  wire        clk,
  (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_HIGH" *)
  input  wire        rst,
  // AXI-Stream de entrada
  input  wire [15:0] s_axis_tdata,
  input  wire        s_axis_tvalid,
  output wire        s_axis_tready,
  input  wire        s_axis_tlast,
  // AXI-Stream de salida
  output wire [15:0] m_axis_tdata,
  output wire        m_axis_tvalid,
  input  wire        m_axis_tready,
  output wire        m_axis_tlast,
  // AXI4-Lite
  input  wire [4:0]  s_axi_awaddr,
  input  wire        s_axi_awvalid,
  output wire        s_axi_awready,
  input  wire [31:0] s_axi_wdata,
  input  wire [3:0]  s_axi_wstrb,
  input  wire        s_axi_wvalid,
  output wire        s_axi_wready,
  output reg  [1:0]  s_axi_bresp,
  output reg         s_axi_bvalid,
  input  wire        s_axi_bready,
  input  wire [4:0]  s_axi_araddr,
  input  wire        s_axi_arvalid,
  output wire        s_axi_arready,
  output reg  [31:0] s_axi_rdata,
  output reg  [1:0]  s_axi_rresp,
  output reg         s_axi_rvalid,
  input  wire        s_axi_rready
);
  localparam DW = $clog2(D);
  localparam N = ANCHO * ALTO;               // píxeles por imagen
  localparam NW = $clog2(N);
  localparam LAT = 6 + DW;                   // latencia de 41a
  localparam PROF = 1 << FW;
  localparam [15:0] AN = ANCHO, AL = ALTO;

  // ---- entrada: créditos, cuenta de píxeles y sof
  reg  [FW:0]   pe, pl;                      // punteros de la FIFO
  wire [FW:0]   ocup = pe - pl;
  reg  [FW:0]   vuelo;                       // píxeles dentro de 41a
  assign s_axis_tready = (ocup + vuelo) < PROF;
  wire entra = s_axis_tvalid & s_axis_tready;
  reg  [NW-1:0] n_e;                         // píxel que entra
  reg           reinicio;                    // CTRL bit 0
  always @(posedge clk)
    if (rst | reinicio) n_e <= 0;
    else if (entra) n_e <= (n_e == N - 1) ? 0 : n_e + 1'b1;

  wire          val_s, sof_s, dentro_s;
  wire [DW-1:0] disp_s;
  wire [11:0]   sad_s;
  estereo_sad #(.ANCHO(ANCHO), .BPP(8), .D(D)) u_sad (
    .clk(clk), .rst(rst), .val_e(entra), .sof_e(entra && n_e == 0),
    .izq_e(s_axis_tdata[7:0]), .der_e(s_axis_tdata[15:8]),
    .val_s(val_s), .sof_s(sof_s), .dentro_s(dentro_s),
    .disp_s(disp_s), .sad_s(sad_s));
  always @(posedge clk)
    if (rst) vuelo <= 0;
    else vuelo <= vuelo + entra - val_s;

  // ---- salida: FIFO con la primera palabra a la vista (memoria de LUT)
  reg  [NW-1:0] n_s;                         // píxel que sale de 41a
  reg  [16:0]   mem [0:PROF-1];              // {tlast, tdata}
  wire          sale = m_axis_tvalid & m_axis_tready;
  wire [15:0]   dato = (sad_s << 4) | disp_s;   // D <= 16
  always @(posedge clk) begin
    if (val_s)
      mem[pe[FW-1:0]] <= {n_s == N - 1, dato};
    if (rst | reinicio) n_s <= 0;
    else if (val_s) n_s <= (n_s == N - 1) ? 0 : n_s + 1'b1;
    if (rst) begin
      pe <= 0; pl <= 0;
    end else begin
      pe <= pe + val_s;
      pl <= pl + sale;
    end
  end
  assign m_axis_tvalid = (pe != pl);
  assign {m_axis_tlast, m_axis_tdata} = mem[pl[FW-1:0]];

  // ---- contadores que lee el procesador
  reg [31:0] imagenes, paradas, esperas;
  always @(posedge clk)
    if (rst) begin
      imagenes <= 0; paradas <= 0; esperas <= 0;
    end else begin
      imagenes <= imagenes + (sale & m_axis_tlast);
      paradas  <= paradas + (m_axis_tvalid & ~m_axis_tready);
      esperas  <= esperas + (s_axis_tready & ~s_axis_tvalid);
    end

  // ---- AXI4-Lite: el mismo apretón que 13a-axi-lite
  localparam OKAY = 2'b00, SLVERR = 2'b10;
  reg       aw_ok, w_ok;
  reg [2:0] aw_reg;
  reg [31:0] w_dato;
  assign s_axi_awready = ~aw_ok & ~s_axi_bvalid;
  assign s_axi_wready  = ~w_ok  & ~s_axi_bvalid;
  wire escribe = aw_ok & w_ok & ~s_axi_bvalid;
  always @(posedge clk) begin
    reinicio <= 1'b0;
    if (rst) begin
      aw_ok <= 1'b0; w_ok <= 1'b0; s_axi_bvalid <= 1'b0;
      s_axi_bresp <= OKAY;
    end else begin
      if (s_axi_awvalid & s_axi_awready) begin
        aw_ok <= 1'b1; aw_reg <= s_axi_awaddr[4:2];
      end
      if (s_axi_wvalid & s_axi_wready) begin
        w_ok <= 1'b1; w_dato <= s_axi_wdata;
      end
      if (escribe) begin
        aw_ok <= 1'b0; w_ok <= 1'b0;
        s_axi_bvalid <= 1'b1;
        s_axi_bresp  <= (aw_reg == 3'd7) ? SLVERR : OKAY;
        reinicio     <= (aw_reg == 3'd1) & w_dato[0];
      end else if (s_axi_bvalid & s_axi_bready)
        s_axi_bvalid <= 1'b0;
    end
  end
  assign s_axi_arready = ~s_axi_rvalid;
  always @(posedge clk)
    if (rst) begin
      s_axi_rvalid <= 1'b0; s_axi_rdata <= 0; s_axi_rresp <= OKAY;
    end else if (s_axi_arvalid & s_axi_arready) begin
      s_axi_rvalid <= 1'b1;
      s_axi_rresp  <= OKAY;
      case (s_axi_araddr[4:2])
        3'd0: s_axi_rdata <= 32'h36B0_0100;
        3'd1: s_axi_rdata <= 0;
        3'd2: s_axi_rdata <= imagenes;
        3'd3: s_axi_rdata <= paradas;
        3'd4: s_axi_rdata <= esperas;
        3'd5: s_axi_rdata <= {AL, AN};
        3'd6: s_axi_rdata <= D;
        default: begin
          s_axi_rdata <= 0; s_axi_rresp <= SLVERR;
        end
      endcase
    end else if (s_axi_rready)
      s_axi_rvalid <= 1'b0;
endmodule
