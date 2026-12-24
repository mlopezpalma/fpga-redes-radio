// Solución 48.9: la red de 53a con P = 4 (envoltorio; mlp.v es el de 53a)
module mlp_p4 (
  input  wire               clk,
  input  wire               rst,
  input  wire               ent_val,
  input  wire        [63:0] ent_dato,
  output wire               listo,
  output wire               val_sal,
  output wire        [3:0]  clase,
  output wire signed [31:0] punt
);
  mlp #(.P(4)) u (.clk(clk), .rst(rst), .ent_val(ent_val), .ent_dato(ent_dato),
                  .listo(listo), .val_sal(val_sal), .clase(clase), .punt(punt));
endmodule
