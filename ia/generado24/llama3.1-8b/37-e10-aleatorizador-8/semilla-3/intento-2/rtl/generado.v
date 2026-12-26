module aleatorizador8(
  input clk,
  input rst_n, // sincrono, alto; registro a 7'h7F
  input carga,
  input [6:0] semilla,
  input autosinc,
  input deshacer,
  output reg x_val,
  output wire [7:0] x,
  output wire [7:0] y,
  output reg y_val
);

reg [7:0] r;
reg [7:0] t;

function bit paso(
  input [7:0] r,
  input [7:0] x,
  input autosinc,
  input deshacer
);
  bit t = ((r >> 3) ^ (r >> 6)) & 1;
  bit y = x[0] ^ t;
  paso_entra = (x if deshacer else y) if autosinc else t;
  return { {paso_entra, r[7:1]}, t };
endfunction

always @(posedge clk or posedge rst_n)
  if (!rst_n)
    begin
      r <= 7'h7F;
      x_val <= 0;
      y_val <= 0;
    end
  else
    begin
      {r[7:1], t} = paso({r, 8'b0}, x, autosinc, deshacer);
      x_val <= carga ? !t : x[0];
      y <= {t, r[7:1]};
      y_val <= (x_val && !carga) || y_val;
    end

endmodule
