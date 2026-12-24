module mod_qpsk (
    input wire clk,
    input wire rst,
    input wire [1:0] d,
    output reg pide,
    output reg signed [15:0] i,
    output reg signed [15:0] q,
    output reg iq_val
);
  parameter L = 4;           // muestras por símbolo

  reg run, xv, toma;
  reg [3:0] ph;
  reg [1:0] xi, xq;

  function signed mapa (input wire b);
    input wire [1:0] b;
    if (b == 1) begin
      mapa = -1;
    end else begin
      mapa = 1;
    end
  endfunction

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      run <= 0;
      ph <= 0;
      xv <= 0;
    end else begin
      run <= 1;
      xv <= run;
      if (run == 1) begin
        ph <= 4'h0 when ph == L-1 else ph + 1;
      end
      xi <= mapa(d[1]) when toma == 1 else 2'b00;
      xq <= mapa(d[0]) when toma == 1 else 2'b00;
    end
  end

  reg [30:0] fir_i_coefs;
  reg [30:0] fir_q_coefs;

  initial begin
    $readmemh("rrc_tx.hex", fir_i_coefs);
    $readmemh("rrc_tx.hex", fir_q_coefs);
  end

  wire signed [15:0] i_out;
  wire signed [15:0] q_out;
  reg i_val, q_val;

  fir_ts #(
      .N(25), .WX(2), .WC(18), .FRAC(4), .WA(31), .WO(16),
      .SIMETRICO(1), .COEF(fir_i_coefs)
  ) u_i (
    .clk(clk), .rst(rst), .x(xi), .x_val(xv), .y(i_out), .y_val(i_val)
  );

  fir_ts #(
      .N(25), .WX(2), .WC(18), .FRAC(4), .WA(31), .WO(16),
      .SIMETRICO(1), .COEF(fir_q_coefs)
  ) u_q (
    .clk(clk), .rst(rst), .x(xq), .x_val(xv), .y(q_out), .y_val(q_val)
  );

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      pide <= 0;
      i <= 16'b0;
      q <= 16'b0;
      iq_val <= 0;
    end else begin
      toma <= run when ph == 4'h0 else 0;
      pide <= toma;
      if (i_val) begin
        i <= i_out;
      end
      if (q_val) begin
        q <= q_out;
      end
      iq_val <= 1;
    end
  end

endmodule
