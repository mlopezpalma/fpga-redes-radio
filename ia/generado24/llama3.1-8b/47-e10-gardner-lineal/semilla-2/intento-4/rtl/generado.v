// Módulo gardner_lineal con interpolador lineal
module gardner_lineal (
  input clk, rst,
  input [W-1:0] ent,
  output reg signed [W+3:0] sal,
  output reg signed [F-1:0] paso,
  output reg signed [GI:0] err,
  output reg signed [GP:0] sal_val
);

// Parámetros
localparam W = 12, F = 16, MU = 12, GP = 11, GI = 18;

// Registros
reg signed [W+3:0] x_m;
reg signed [W-1:0] x_m1;

// Interpolador lineal
wire signed [W+2:0] interpolante;

assign interpolante = x_m + MU * (x_m1 - x_m);

// Detector de Gardner
reg signed [GI:0] e_sum;

// Lazo PI
reg signed [GP:0] e, e_int;

always @(posedge clk) begin
  if (rst) begin
    e_sum <= #1 0;
    e <= #1 0;
    x_m <= #1 ent[ W-1:0 ];
    x_m1 <= #1 ent[ W-2:0 ];
    paso <= #1 F'('d0);
  end else begin
    // Interpolador lineal
    sal_val <= #1 interpolante[W+3:W];
    
    // Detector de Gardner
    e <= #1 ent - x_m;
    e_int <= #1 e_sum + e;
    e_sum <= #1 e_int;
    
    // Lazo PI
    if (e_int < 10'd0) begin // Cambiado a una expresión numérica
      x_m <= #1 x_m1;
      x_m1 <= #1 ent[ W-2:0 ];
    end
    
    // Salida
    sal[W+3:W] <= #1 {x_m[W], interpolante[W+3:W]};
  end
end

// Modelo de salida
assign err = e_sum;

endmodule
