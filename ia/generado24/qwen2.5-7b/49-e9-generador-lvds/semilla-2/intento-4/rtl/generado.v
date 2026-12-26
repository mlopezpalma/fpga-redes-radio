module generador_lvds (
  input clk,
  input rst,
  input modo2r,
  input [11:0] i0,
  input [11:0] q0,
  input [11:0] i1,
  input [11:0] q1,
  output reg toma,
  output reg [5:0] d_r,
  output reg [5:0] d_f
);
  parameter TAKA = 6;
  reg [23:0] samples;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      toma <= 1'b0;
      d_r <= 6'b0;
      d_f <= 6'b0;
    end else begin
      case (modo2r)
        1'b0: samples = {i0, q0};
        1'b1: samples = {i1[11], i1[10:7], i1[6], i1[5:3], q1[11], q1[10:7], q1[6], q1[5:3]};
      endcase
      if (toma) begin
        d_r <= {samples[24], samples[23:18]};
        d_f <= {samples[23], samples[17:12]};
      end else begin
        toma <= ~toma;
        d_r <= 6'b0;
        d_f <= 6'b0;
      end
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      fr_r <= 1'b0;
      fr_f <= 1'b0;
    end else begin
      fr_r <= samples[24];
      fr_f <= samples[23];
    end
  end

endmodule
