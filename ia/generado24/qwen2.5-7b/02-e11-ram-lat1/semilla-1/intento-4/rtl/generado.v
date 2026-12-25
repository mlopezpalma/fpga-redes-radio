module ram #(parameter AW=10, parameter W=16) (
    input logic clk,
    input logic rst,
    input logic we,
    input logic [AW-1:0] waddr,
    input logic [W-1:0] wdata,
    input logic re,
    input logic [AW-1:0] raddr,
    output logic [W-1:0] rdata,
    output logic rval
);

logic [W-1:0] mem[2**AW-1:0];
logic [W-1:0] rdata_int;
logic        rval_int;

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        for (integer i = 0; i < 2**AW; i = i + 1) begin
            mem[i] <= 0;
        end
        rdata_int <= 0;
        rval_int <= 0;
    end else begin
        // Write operation
        if (we) begin
            mem[waddr] <= wdata;
        end

        // Read operation with one cycle latency
        if (re) begin
            rdata_int <= mem[raddr];
            rval_int <= 1;
        end else begin
            rdata_int <= 0;
            rval_int <= 0;
        end
    end
end

assign rdata = rdata_int;
assign rval = rval_int;

endmodule
