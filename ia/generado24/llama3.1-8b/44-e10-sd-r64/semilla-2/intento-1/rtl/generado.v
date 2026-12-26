module sd_lvds_r64(
  input clk,
  input rst,
  input comp,
  output reg [12:0] y_val,
  output fb
);

// Módulo sd_lvds (modelo.py)
wire [17:0] bits;
reg [2:0] B;

always @(posedge clk) begin
  if (rst) begin
    B <= '0;
  end else begin
    // Calcula la escala y los bits internos B
    B <= $signed(comp) ? ($signed(comp) << 6) + 2 : 0;
  end
end

// Módulo sd_lvds (modelo.py)
assign fb = tension_esperada;

// Módulo sd_lvds (modelo.py)
wire [17:0] bits_out;
reg [12:0] y_val_int;

always @(posedge clk) begin
  if (rst) begin
    y_val <= '0;
    y_val_int <= '0;
  end else begin
    // Calcula la salida para el 100% de unos
    y_val <= salida(B);
    y_val_int <= y_val;
  end
end

// Módulo sd_lvds (modelo.py)
assign fb = tension_esperada;

// Módulo sd_lvds (modelo.py)
wire [17:0] bits_out;
reg [12:0] y_val_int;

always @(posedge clk) begin
  if (rst) begin
    y_val <= '0;
    y_val_int <= '0;
  end else begin
    // Calcula la salida para el 100% de unos
    y_val <= salida(B);
    y_val_int <= y_val;
  end
end

// Módulo sd_lvds (modelo.py)
assign fb = tension_esperada;

endmodule
