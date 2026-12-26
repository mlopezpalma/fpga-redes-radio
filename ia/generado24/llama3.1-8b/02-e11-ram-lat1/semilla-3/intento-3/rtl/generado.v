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
reg [15:0] prev_data;

initial begin
  for (int i = 0; i < 1024; i++) begin
    mem[i] = 16'd0;
  end
end

always @(posedge clk) begin
  if (rst) begin
    rval <= 16'd0;
    rdata <= 16'd0;
    prev_data <= 16'd0;
  end else begin
    if (we && waddr != raddr) begin
      mem[waddr] <= wdata;
    end

    if (re) begin
      rval <= mem[raddr];
      rdata <= mem[raddr];
      prev_data <= mem[raddr];
    end
  end
end

endmodule
