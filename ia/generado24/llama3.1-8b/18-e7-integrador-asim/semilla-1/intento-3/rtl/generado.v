module integrador_asim #(
  parameter W = 16,
  parameter A = 20
) (
  input clk,
  input rst_sync,
  input signed [W-1:0] x_signed, // signo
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
    y_signed <= 'b0;
    sat <= 1'b0;
  end else begin
    if (x_val == 1'b1) begin
      s <= $signed({A{y_signed}} - x_signed); // resta
      if ($signed(s) > [(A-1){1'b1}] || $signed(s) < [-(A-1){1'b1}]) begin
        sat <= 1'b1;
        if ($signed(s) > [(A-1){1'b1}]) begin
          y_signed <= [(A-1){1'b1}];
        end else begin
          y_signed <= [-(A-1){1'b1}];
        end
      end else begin
        sat <= 1'b0;
        y_signed <= $signed({A{s}});
      end
    end
  end
end

always @ (posedge clk) begin
  x <= x_signed;
end

endmodule
