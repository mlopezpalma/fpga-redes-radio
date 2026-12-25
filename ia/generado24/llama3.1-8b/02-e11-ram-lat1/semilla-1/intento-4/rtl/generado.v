module ram #(parameter AW = 10, parameter W = 16) (
  input clk,
  input rst,
  input we,
  input [AW-1:0] waddr,
  input [W-1:0] wdata,
  output reg [W-1:0] rdata,
  output reg rval,
  input re,
  input [AW-1:0] raddr
);

reg [AW-1:0] addr;
reg [W-1:0] data;
reg [W-1:0] mem [0: (2**AW)-1];

always @(posedge clk)
begin
  if (rst)
    begin
      for (int i = 0; i < (2**AW); i++)
        mem[i] <= 0;
    end
  else if (we && waddr != addr)
    begin
      addr <= waddr;
      data <= wdata;
    end
end

always @(posedge clk)
begin
  rval <= 1'b0;
  rdata <= (re && addr == raddr) ? mem[raddr] : data;
end

endmodule
