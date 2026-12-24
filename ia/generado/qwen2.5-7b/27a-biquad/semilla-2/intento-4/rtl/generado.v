module biquad #(parameter W=16, parameter C=18) (input clk, input rst, input val_ent, input [W-1:0] x, output reg [C-2:0] y, output reg desb);
  localparam WpC = W + C + 3;
  reg [WpC-1:0] e, acc;
  reg [C-2:0] b0, b1, b2, a1, a2;

  // Señales de control
  input [C-2:0] modo; // Modo de redondeo
  input [C-2:0] sat;  // Saturación
  input re;           // Realimentación del error

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      e <= 0;
      acc <= 0;
      y <= 0;
      desb <= 0;
    end else if (val_ent) begin
      e <= {1'b0, x} - a1 * y - a2 * y;
      acc <= b0 * e + b1 * e >> 1 + b2 * e >> 2 - a1 * acc - a2 * acc;
      y <= acc[W+C-3:C];
      if (sat) begin
        if (acc[W+C:W] > (1 << W)) desb <= 1;
        else if (acc[W+C:W] < -(1 << W)) desb <= 1;
        else desb <= 0;
      end else begin
        y <= acc[W+C-3:C];
      end
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      modo <= 0;
      sat <= 0;
      re <= 0;
    end else begin
      modo <= 1; // Modo de redondeo, reemplazar con entrada real
      sat <= 1;  // Saturación, reemplazar con entrada real
      re <= 0;   // Realimentación del error, reemplazar con entrada real
    end
  end

  assign b0 = 16'd1; // Ejemplo de coeficiente, reemplazar con entradas reales
  assign b1 = 16'd2; // Ejemplo de coeficiente, reemplazar con entradas reales
  assign b2 = 16'd3; // Ejemplo de coeficiente, reemplazar con entradas reales
  assign a1 = 16'd4; // Ejemplo de coeficiente, reemplazar con entradas reales
  assign a2 = 16'd5; // Ejemplo de coeficiente, reemplazar con entradas reales
endmodule
