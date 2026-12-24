module mod_qpsk (
  input clk,
  input rst,
  output reg pide,
  output reg [1:0] d,
  output reg iq_val,
  output reg signed [15:0] i,
  output reg signed [15:0] q
);

reg [4:0] cnt;
reg [3:0] d_gray;

always @(posedge clk) begin
  if (rst) begin
    pide <= 'b1;
    d <= 'b0;
    iq_val <= 'b0;
    i <= 'b0;
    q <= 'b0;
    cnt <= 'b0;
  end else begin
    case (cnt)
      5'd3: begin
        pide <= 'b1;
        d_gray <= d[1:0];
        iq_val <= 'b0;
      end
      default: begin
        if (pide) begin
          iq_val <= 'b1;
          i <= signed'(fir_ts(iq_val, {d_gray[3], d_gray[2]}, 4'd4));
          q <= signed'(fir_ts(iq_val, {d_gray[1], d_gray[0]}, 4'd4));
        end else begin
          iq_val <= 'b0;
        end
      end
    endcase
  end

  if (pide) begin
    cnt <= 5'd3;
  end else begin
    cnt <= cnt + 5'd1;
  end

end

wire signed [15:0] i_fir, q_fir;

fir_ts #(
  .N(25),
  .WX(2),
  .WC(18),
  .FRAC(4),
  .WA(21),
  .WO(16),
  .SIMETRICO(1),
  .COEF("rrc_tx.hex")
) fir_ts_inst (
  .clk(clk),
  .rst(rst),
  .iq_val(iq_val),
  .i(d[3:2]),
  .q(d[1:0]),
  .i_fir(i_fir),
  .q_fir(q_fir)
);

assign i = i_fir;
assign q = q_fir;

endmodule
