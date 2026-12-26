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
reg [17:0] tension_esperada; // Definimos una variable con ese nombre

always @(posedge clk) begin
  if (rst) begin
    tension_esperada <= '0;
  end else begin
    // Calcula la escala y los bits internos B
    tension_esperada <= $signed(comp) ? ($signed(comp) << 6) + 2 : 0;
  end
end

// Módulo sd_lvds (modelo.py)
reg [17:0] salida_internal; // Definimos una variable con ese nombre

always @(posedge clk) begin
  if (rst) begin
    y_val <= '0;
    salida_internal <= '0;
  end else begin
    // Calcula la salida para el 100% de unos
    salida_internal <= $signed(comp) ? ($signed(comp) << 6) + 2 : 0;
    y_val <= {salida_internal[12], salida_internal[11], salida_internal[10], salida_internal[9], salida_internal[8], salida_internal[7], salida_internal[6], salida_internal[5], salida_internal[4], salida_internal[3], salida_internal[2], salida_internal[1], salida_internal[0]};
  end
end

// Módulo sd_lvds (modelo.py)
assign fb = tension_esperada;

endmodule
