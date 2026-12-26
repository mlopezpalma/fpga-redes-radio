module axi_mem_solapado #(
    parameter DW = 32,
    parameter AW = 16,
    parameter IDW = 4,
    parameter PAL = 256
) (
    input wire clk,
    input wire rst_n,
    input wire [IDW-1:0] awid,
    output wire [IDW-1:0] bvalid,
    output wire [IDW-1:0] bid,
    output wire [1:0] bresp,
    input wire [AW-1:0] awaddr,
    input wire [3:0] awlen,
    input wire [2:0] awburst,
    input wire wvalid,
    input wire [DW-1:0] wdata,
    input wire [DW/8-1:0] wstrb,
    output wire wready,
    input wire wlast,
    output wire [IDW-1:0] arid,
    output wire rvalid,
    output wire [DW-1:0] rdata,
    output wire [1:0] rresp,
    output wire rlast,
    input wire [AW-1:0] araddr,
    input wire [3:0] arlen,
    input wire [2:0] arburst
);
    // Internal signals and logic here
endmodule
