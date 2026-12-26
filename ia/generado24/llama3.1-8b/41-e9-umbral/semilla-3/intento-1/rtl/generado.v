// estereo_umbral.v
module estereo_umbral #(
  parameter ANCHO = 160,
  parameter D = 16,
  parameter DW = $clog2(D),
  parameter UMBRAL = 300
) (
  input  wire clk,
  input  wire rst,
  input  wire val_e,
  input  wire sof_e,
  input  wire [7:0] izq_e,
  input  wire [7:0] der_e,
  output reg [DW-1:0] disp_s,
  output reg fiable_s,
  output reg sad_s[11:0],
  output reg val_s,
  output reg sof_s
);

reg [DW-1:0] min_sad;
reg [DW-1:0] min_idx;

always @(posedge clk) begin
  if (rst) begin
    fiable_s <= 0;
    disp_s <= 0;
    sad_s <= 0;
    val_s <= 0;
    sof_s <= 0;
    min_sad <= 0;
    min_idx <= 0;
  end else begin
    if (val_e) begin
      // calcular SAD para cada píxel y encontrar el mínimo
      for (int i = 0; i < ANCHO; i++) begin
        reg [D-1:0] sad_i;
        assign sad_i = estereo_sad #(
          .ANCHO(ANCHO),
          .D(D)
        ) (
          .clk(clk),
          .rst(rst),
          .val_e(val_e),
          .sof_e(sof_e),
          .izq_e({8'd0, izq_e}),
          .der_e({8'd0, der_e}),
          .sad_s(sad_i)
        );
        
        // actualizar mínimo si necesario
        if (sad_i < min_sad) begin
          min_sad <= sad_i;
          min_idx <= i;
        end
      end
      
      // calcular fiable y disp según el umbral
      if (min_sad > UMBRAL) begin
        fiable_s <= 0;
        disp_s <= 0;
      end else begin
        fiable_s <= 1;
        disp_s <= min_idx;
      end

      // actualizar señales de salida
      val_s <= 1;
      sof_s <= (min_idx == ANCHO-1);
    end
  end
end

// módulo estereo_sad
module estereo_sad #(
  parameter ANCHO = 160,
  parameter D = 16
) (
  input  wire clk,
  input  wire rst,
  input  wire val_e,
  input  wire sof_e,
  input  wire [7:0] izq_e,
  input  wire [7:0] der_e,
  output reg [D-1:0] sad_s
);

reg [D-1:0] w_izq[D-1:0];
reg [D-1:0] w_der[D-1:0];

always @(posedge clk) begin
  if (rst) begin
    for (int i = 0; i < D; i++) begin
      w_izq[i] <= 0;
      w_der[i] <= 0;
    end
  end else begin
    if (val_e) begin
      // calcular ventana izquierda y derecha
      for (int i = 0; i < D; i++) begin
        w_izq[i] <= izq_e[(i+D-1)%D];
        w_der[i] <= der_e[(i+D-1)%D];
      end
      
      // calcular SAD
      sad_s <= $sum(w_izq, w_der);
    end
  end
end

endmodule
