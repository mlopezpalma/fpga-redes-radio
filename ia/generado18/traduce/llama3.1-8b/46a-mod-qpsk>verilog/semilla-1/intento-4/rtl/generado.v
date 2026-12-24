module mod_qpsk (
  clk,
  rst,
  d,
  pide,
  i,
  q,
  iq_val
);

parameter L = 4; // muestras por símbolo

input  clk;
input  rst;
input  [1:0] d;

output logic pide;
output signed [15:0] i, q;
output logic iq_val;

reg run, xv, toma;
reg [3:0] ph;
reg_signed [1:0] xi, xq;

function mapa(b);
input b;
begin
  if (b == 1'b1)
    return -2'd1;
  else
    return 2'd1;
end

assign pide = toma;

always @(posedge clk)
begin
  if (rst == 1'b1)
  begin
    run <= 1'b0; ph <= 4'd0; xv <= 1'b0;
  end
  else
  begin
    run <= 1'b1; xv <= run;
    if (run == 1'b1)
      ph <= (ph == L-1) ? 4'd0 : ph + 1;
  end

  // mapeo Gray en el ciclo del símbolo; ceros en los L-1 siguientes
  xi <= mapa(d[1]) & toma else {2{1'b0}};
  xq <= mapa(d[0]) & toma else {2{1'b0}};

end

reg [17:0] u_i_coeff, u_q_coeff;
integer i;

initial begin
  $readmemh("rrc_tx.hex", u_i_coeff);
  for (i = 17; i >= 0; i--)
    u_q_coeff[i] = u_i_coeff[i];
end

module fir_ts (
  input clk,
  input rst,
  input [1:0] x,
  output reg signed [15:0] y
);

parameter N = 25;
parameter WX = 2;
parameter WC = 18;
parameter FRAC = 4;
parameter WA = 21;
parameter WO = 16;

reg_signed [WA-1:0] coeff;

always @(posedge clk)
begin
  if (rst == 1'b1)
    y <= {15{1'b0}};
  else
  begin
    for (i = N-1; i >= 0; i--)
      y[i] = coeff[i]*x + y[i+1];
  end
end

initial begin
  $readmemh("rrc_tx.hex", coeff);
end

fir_ts u_i (
  .clk(clk),
  .rst(rst),
  .x(d),
  .y(i)
);

fir_ts u_q (
  .clk(clk),
  .rst(rst),
  .x({2'b0, d}),
  .y(q)
);

assign iq_val = 1'b1;

endmodule
