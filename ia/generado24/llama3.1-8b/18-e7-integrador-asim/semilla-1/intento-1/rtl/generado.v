module integrador_asim #(
  parameter W = 16,
  parameter A = 20
) (
  input clk,
  input rst_sync,
  input [W-1:0] x_signed, // signo
  input x_val,
  input resta,
  output reg signed [A-1:0] y_signed, // signo
  output sat
);

reg [W-1:0] x;
reg [A-1:0] s;
reg [A-1:0] y;

always @ (posedge clk) begin
  if (rst_sync == 1'b1) begin
    y <= 'b0;
    sat <= 'b0;
  end else begin
    if (x_val == 1'b1) begin
      s <= y - x_signed; // resta
      if (s > [(A-1){1'b1}]) begin
        y <= [(A-1){1'b1}];
        sat <= 1'b1;
      end else if (s < [-(A-1){1'b1}]) begin
        y <= [-(A-1){1'b1}];
        sat <= 1'b1;
      end else begin
        y <= s;
        sat <= 1'b0;
      end
    end
  end
end

always @ (posedge clk) begin
  x <= x_signed;
end

endmodule
