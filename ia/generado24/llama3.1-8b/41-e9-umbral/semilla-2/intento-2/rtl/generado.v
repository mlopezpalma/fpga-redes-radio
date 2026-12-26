// estereo_umbral.v
module estereo_umbral #(
  parameter ANCHO = 160,
  parameter D = 16,
  parameter DW = $clog2(D),
  parameter UMBRAL = 300
) (
  input clk,
  input rst,
  input val_e,
  input sof_e,
  input [7:0] izq_e,
  input [7:0] der_e,
  output reg val_s,
  output reg sof_s,
  output reg fiable_s,
  output reg [DW-1:0] disp_s,
  output wire [11:0] sad_s
);

  // registro para la latencia
  reg [14:0] sad_min;

  // señales intermedias
  reg dentro;
  reg ok;
  reg [D-1:0] disp;
  reg [11:0] s;

  // módulo estereo_sad
  wire [7:0] izq_dentro, der_dentro;

  assign izq_dentro = sad_min[14] ? izq_e : 'b'0;
  assign der_dentro = sad_min[14] ? der_e : 'b'0;

  estereo_sad #(
    .ANCHO(ANCHO),
    .D(D),
    .DW(DW)
  ) u_estereo_sad (
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .izq_e(izq_dentro),
    .der_e(der_dentro),
    .sad(sad_s)
  );

  // procesamiento de la SAD mínima
  always @(posedge clk) begin
    if (rst) begin
      sad_min <= 'b'0;
      val_s <= 1'b0;
      sof_s <= 1'b0;
      fiable_s <= 1'b0;
      disp_s <= 'b'0;
    end else begin
      if (val_e) begin
        // actualizar la SAD mínima
        sad_min[14:0] <= {sad_min[13:0], sad_s};
        dentro <= sad_min[14];
        ok <= sad_min[13];
        disp <= sad_min[12:D-1];
        s <= sad_min[D-1:0];

        // calcular fiable_s y disp_s
        if (ok) begin
          val_s <= 1'b1;
          sof_s <= sof_e;
          fiable_s <= ok && s <= UMBRAL;
          disp_s <= disp;
        end else begin
          val_s <= 1'b0;
          sof_s <= sof_e;
          fiable_s <= 1'b0;
          disp_s <= 'b'0;
        end
      end
    end
  end

endmodule
