// Modulador QPSK con filtro de raíz de coseno alzado (41a), Verilog-2005.
// La misma entidad que rtl/mod_qpsk.v; el FIR es el de hdl/21a-fir/rtl/fir_ts.vhd.

module mod_qpsk(
  input wire clk,
  input wire rst,
  input wire [1:0] d,
  output reg pide,
  output reg signed [15:0] i,
  output reg signed [15:0] q
);

  parameter L = 4;           // muestras por símbolo

  reg run, xv, toma;
  reg [3:0] ph = 0;
  reg signed [1:0] xi, xq;

  function signed mapa(input logic b);
    if (b == 1) begin
      return -1;
    end else begin
      return 1;
    end
  endfunction

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      run <= 0;
      ph <= 0;
      xv <= 0;
      pide <= 0;
      i <= 0;
      q <= 0;
    end else begin
      run <= 1;
      xv <= run;
      if (run == 1 && toma == 1) begin
        ph <= 0;
      end else if (ph < L-1) begin
        ph <= ph + 1;
      end

      xi <= mapa(d[1]) ? -1 : 0;
      xq <= mapa(d[0]) ? -1 : 0;

      toma <= run & (ph == 0);
      pide <= toma;

      // mapeo Gray en el ciclo del símbolo; ceros en los L-1 siguientes
    end
  end

  fir_ts #(
    .N(25), .WX(2), .WC(18), .FRAC(4), .WA(21), .WO(16),
    .SIMETRICO(1), .COEF("rrc_tx.hex")
  ) u_i (
    .clk(clk), .rst(rst), .x(xi), .x_val(xv), .y(i)
  );

  fir_ts #(
    .N(25), .WX(2), .WC(18), .FRAC(4), .WA(21), .WO(16),
    .SIMETRICO(1), .COEF("rrc_tx.hex")
  ) u_q (
    .clk(clk), .rst(rst), .x(xq), .x_val(xv), .y(q)
  );

endmodule
