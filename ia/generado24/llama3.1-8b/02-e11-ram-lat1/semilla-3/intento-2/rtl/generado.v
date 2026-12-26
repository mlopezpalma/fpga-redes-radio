module ram(
  input  wire clk,
  input  wire rst,

  output reg [15:0] rval,
  output reg [15:0] rdata,

  input  wire we,
  input  wire [9:0] waddr,
  input  wire [15:0] wdata,

  input  wire re,
  input  wire [9:0] raddr
);

reg [15:0] mem[1023:0];

initial begin
  for (int i = 0; i < 1024; i++) begin
    mem[i] = 16'd0;
  end
end

always @(posedge clk) begin
  if (rst) begin
    rval <= 16'd0;
    rdata <= 16'd0;
  end else begin
    if (we && !re) begin
      mem[waddr] <= wdata;
    end

    if (re) begin
      rval <= mem[raddr];
      rdata <= mem[raddr];
    end
  end
end

endmodule
