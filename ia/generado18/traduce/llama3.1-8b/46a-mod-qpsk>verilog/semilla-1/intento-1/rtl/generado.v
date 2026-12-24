// Modulador QPSK con filtro de raíz de coseno alzado (41a), VHDL-2008.
// La misma entidad que rtl/mod_qpsk.v; el FIR es el de hdl/21a-fir/rtl/fir_ts.vhd.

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

assign toma = run & (ph == 4'd0);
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

fir_ts u_i (
  .clk(clk),
  .rst(rst),
  .x(xi),
  .x_val(xv),
  .y(i),
  .y_val(iq_val)
);

fir_ts u_q (
  .clk(clk),
  .rst(rst),
  .x(xq),
  .x_val(xv),
  .y(q),
  .y_val(1'b0) // iq_val no se usa en este módulo
);

initial begin
  $readmemh("rrc_tx.hex", u_i.coeff);
end

endmodule
