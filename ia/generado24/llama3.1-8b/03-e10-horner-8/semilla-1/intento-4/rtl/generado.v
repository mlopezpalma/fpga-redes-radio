module horner8(
  input clk,
  input rst,
  input val_ent,
  input [15:0] x,
  output reg signed [15:0] c0,
  output reg signed [15:0] c1,
  output reg signed [15:0] c2,
  output reg signed [15:0] c3,
  output reg signed [15:0] c4,
  output val_sal,
  output reg signed [15:0] y
);

reg signed [31:0] producto;
reg signed [31:0] suma;
reg signed [31:0] registro1, registro2;

parameter W = 16;
parameter F = 15;
parameter ETAPAS = 8;

reg val_ent_reg; // Agregar una variable reg para almacenar la salida de val_ent

always @(posedge clk) begin
  if (rst) begin
    c0 <= 'd0;
    c1 <= 'd0;
    c2 <= 'd0;
    c3 <= 'd0;
    c4 <= 'd0;
    registro1 <= 'b0;
    registro2 <= 'b0;
    producto <= 'b0;
    suma <= 'b0;
  end
  else begin
    if (val_ent) begin
      producto = c4 * x + c3;
      registro1 = producto >> F;
    end
    else begin
      producto = registro2;
    end

    if (val_ent) begin
      suma = producto + c2;
      registro2 = suma >> F;
    end
    else begin
      suma = registro2;
    end

    if (val_ent) begin
      producto = suma * x + c1;
      registro1 = producto >> F;
    end
    else begin
      producto = registro1;
    end

    if (val_ent) begin
      suma = producto + c0;
      registro2 = suma >> F;
    end
    else begin
      suma = registro2;
    end

    if (val_ent) begin
      y <= suma * x;
    end
  end
end

always @(posedge clk) begin
  val_ent_reg <= val_ent; // Almacenar la salida de val_ent en una variable reg
end

assign val_sal = |registro1 & |registro2;

initial begin
  // Initialize registers to zero
  c0 <= 'd0;
  c1 <= 'd0;
  c2 <= 'd0;
  c3 <= 'd0;
  c4 <= 'd0;
  registro1 <= 'b0;
  registro2 <= 'b0;
end

endmodule
