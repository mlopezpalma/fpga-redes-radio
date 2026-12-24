module mod_qpsk #(
  parameter L = 4,
  parameter WX = 2,
  parameter WC = 18,
  parameter FRAC = 4,
  parameter WA = 21,
  parameter WO = 16
) (
  input clk,
  input rst,
  output reg pide,
  output reg [WX-1:0] d,
  output reg iq_val,
  output reg signed [WO-1:0] i,
  output reg signed [WO-1:0] q
);

reg [WA-1:0] c;
reg [$clog2(L)-1:0] k;

initial begin
  c = {<WC-1'd0, <FRAC-1'd0};
end

always @(posedge clk) begin
  if (rst == 1'b1) begin
    pide <= 1'b0;
    d <= 2'b0;
    iq_val <= 1'b0;
  end else begin
    pide <= 1'b0;
    if (k < L) begin
      pide <= 1'b1;
      casez ({d[WX-1:0], k})
        3'd0:  d <= 2'd0; // I = +1, Q = +1
        3'd1:  d <= 2'd1; // I = -1, Q = -1
        3'd3:  d <= 2'd2; // I = +1, Q = -1
        3'd2:  d <= 2'd3; // I = -1, Q = +1
      endcase
    end else begin
      c <= {<FRAC-1'd0, <WC-1'd0};
      iq_val <= 1'b0;
    end
  end

  if (k >= L) begin
    k <= $clog2(L)-1'd0;
    c <= {<FRAC-1'd0, <WC-1'd0};
  end else begin
    k <= k + 1;
  end

  casez ({d[WX-1:0], k})
    3'd0:  i <= fir_ts(iq_val, c, FRAC, WO);
    3'd1:  i <= -fir_ts(iq_val, c, FRAC, WO); // I = -1
    3'd3:  q <= fir_ts(iq_val, c, FRAC, WO);
    3'd2:  q <= -fir_ts(iq_val, c, FRAC, WO); // Q = -1
  endcase

end

wire signed [WO-1:0] iq_out;
assign iq_out = fir_ts(iq_val, c, FRAC, WO);

wire signed [WO-1:0] i_out;
wire signed [WO-1:0] q_out;

assign i = (iq_val == 1'b1) ? iq_out : i_out;
assign q = (iq_val == 1'b1) ? -iq_out : q_out;

endmodule

module fir_ts #(
  parameter N = 25,
  parameter WX = 2,
  parameter WC = 18,
  parameter FRAC = 4,
  parameter WA = 21,
  parameter WO = 16,
  parameter SIMETRICO = 1,
  parameter COEF = "rrc_tx.hex"
) (
  input clk,
  input rst,
  output reg iq_val,
  input signed [WX-1:0] x,
  output signed [WO-1:0] y
);

reg [$clog2(N)-1:0] k;
reg [$clog2(WC)-1:0] c;

initial begin
  if (SIMETRICO == 1) begin
    c = {<WC-1'd0, <FRAC-1'd0};
  end else begin
    c = {<WC-1'd0};
  end
end

always @(posedge clk) begin
  if (rst == 1'b1) begin
    iq_val <= 1'b0;
  end else begin
    y <= {<WO-1'd0};
    for (k = 0; k < N; k++) begin
      casez ({x[WX-1:0], k})
        3'd0:  y[k] <= c[k];
        3'd1:  y[k] <= -c[N-k-1]; // I = -1
        3'd2:  y[k] <= -c[N-k-1]; // Q = -1
        3'd3:  y[k] <= c[N-k-1];
      endcase
    end

    if (k >= N) begin
      k <= $clog2(N)-1'd0;
    end else begin
      k <= k + 1;
    end

    iq_val <= (k == N-1) ? 1'b1 : 1'b0;
  end
end

endmodule
