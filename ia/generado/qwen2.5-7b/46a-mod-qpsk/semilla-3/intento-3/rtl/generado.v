module mod_qpsk #(parameter L=4);
  input clk, rst;
  input [1:0] d;
  output reg i, q;
  output reg iq_val;

  localparam N = 25;
  localparam WX = 2;
  localparam WC = 18;
  localparam FRAC = 4;
  localparam WA = 21;
  localparam WO = 16;
  localparam SIMETRICO = 1;

  reg [WX-1:0] d_reg;
  wire [WO-1:0] i_val, q_val;
  reg pide;

  // Mapeo Gray
  always @(d) begin
    case (d)
      2'b00: d_reg = 2'b01; // I = +1, Q = -1
      2'b01: d_reg = 2'b11; // I = -1, Q = -1
      2'b10: d_reg = 2'b10; // I = -1, Q = +1
      2'b11: d_reg = 2'b00; // I = +1, Q = +1
    endcase
  end

  // Pide signal
  always @(posedge clk) begin
    if (rst) begin
      pide <= 0;
      i_val <= 16'd0;
      q_val <= 16'd0;
      iq_val <= 0;
    end else if (pide) begin
      i_val <= d_reg[1] ? -1 : 1;
      q_val <= d_reg[0] ? -1 : 1;
      iq_val <= 1;
    end else if (~pide) begin
      i_val <= 16'd0;
      q_val <= 16'd0;
      iq_val <= 0;
    end
  end

  // FIR filter instantiation
  fir_ts #(
    .N(N),
    .WX(WX),
    .WC(WC),
    .FRAC(FRAC),
    .WA(WA),
    .WO(WO),
    .SIMETRICO(SIMETRICO)
  ) fir (
    .clk(clk),
    .rst(rst),
    .d(d_reg[1:0]),
    .i(i_val),
    .q(q_val),
    .iq_val(iq_val),
    // Coefficients loaded from hex file
    .h({16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0, 16'd0})
  );

  // Pide signal generation
  always @(posedge clk) begin
    if (rst) pide <= 0;
    else if (pide && L > 1) pide <= 0;
    else if (~pide) pide <= 1;
  end

endmodule

// FIR filter module
module fir_ts #(
  parameter N=25,
  parameter WX=2,
  parameter WC=18,
  parameter FRAC=4,
  parameter WA=21,
  parameter WO=16,
  parameter SIMETRICO=1
) (
  input clk, rst,
  input [WX-1:0] d,
  output reg [WO-1:0] i_val,
  output reg [WO-1:0] q_val,
  output reg iq_val,
  // Coefficients loaded from hex file
  input [WC-1:0] h[N-1:0]
);
  localparam WACC = WA + FRAC;
  reg [WACC-1:0] acc_i, acc_q;

  always @(posedge clk) begin
    if (rst) begin
      i_val <= 16'd0;
      q_val <= 16'd0;
      iq_val <= 0;
    end else if (~iq_val) begin
      acc_i <= 32'd0;
      acc_q <= 32'd0;
    end else if (iq_val) begin
      for (int k = N-1; k >= 0; k--) begin
        acc_i <= {acc_i[WA-1:0], d * h[k] + acc_i[WA+FRAC:WACC]};
        acc_q <= {acc_q[WA-1:0], d * h[k] + acc_q[WA+FRAC:WACC]};
      end
      i_val <= (acc_i >> FRAC) - (1 << (WO-1));
      q_val <= (acc_q >> FRAC) - (1 << (WO-1));
      iq_val <= 1;
    end
  end

endmodule
