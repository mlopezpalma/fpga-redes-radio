module ram #(parameter AW=10, W=16) (
    input wire clk,
    input wire rst,
    input wire we,
    input wire [AW-1:0] waddr,
    input wire [W-1:0] wdata,
    input wire re,
    input wire [AW-1:0] raddr,
    output reg [W-1:0] rdata,
    output reg rval
);

reg [W-1:0] mem [2**AW-1:0];

always @(posedge clk or posedge rst) begin
    if (rst) begin
        rdata <= 0;
        rval <= 0;
    end else begin
        if (we) begin
            mem[waddr] <= wdata;
        end
        if (re) begin
            rdata <= mem[raddr];
            rval <= 1;
        end else begin
            rval <= 0;
        end
    end
end

endmodule
