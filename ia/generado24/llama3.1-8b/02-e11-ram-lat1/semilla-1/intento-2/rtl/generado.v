module ram #(parameter AW = 10, parameter W = 16) (
  input clk,
  input rst,
  input [AW-1:0] waddr,
  input [W-1:0] wdata,
  output reg [W-1:0] rdata,
  output reg rval
);

reg [AW-1:0] addr;
reg [W-1:0] data;

always @(posedge clk)
begin
  if (rst)
    addr <= 0;
  else if (waddr != addr)
    begin
      addr <= waddr;
      data <= wdata;
    end
end

always @(posedge clk)
begin
  rval <= 1'b0;
  rdata <= data;
end

endmodule
