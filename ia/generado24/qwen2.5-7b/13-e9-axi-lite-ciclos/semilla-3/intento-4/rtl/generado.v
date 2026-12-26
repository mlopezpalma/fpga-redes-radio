module axi_lite_ciclos #(
    parameter AW = 5
) (
    input wire clk,
    input wire rst,
    input wire [AW-1:0] s_axi_awaddr,
    input wire [31:0] s_axi_wdata,
    input wire [3:0] s_axi_wstrb,
    output reg [1:0] s_axi_bresp,
    input wire s_axi_bvalid,
    output wire s_axi_bready,
    input wire [AW-1:0] s_axi_araddr,
    output reg [31:0] s_axi_rdata,
    output reg [1:0] s_axi_rresp,
    input wire s_axi_rvalid,
    output wire s_axi_rready,
    output reg [31:0] ciclos
);

reg [31:0] count;
always @(posedge clk or posedge rst) begin
    if (rst) begin
        count <= 0;
    end else begin
        count <= count + 1;
    end
end

assign s_axi_bresp = '0; // OKAY
assign ciclos = count;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        s_axi_rdata <= 0;
        s_axi_rresp <= '0; // OKAY
    end else if (s_axi_araddr == 16'h1C && s_axi_rvalid) begin
        s_axi_rdata <= count;
        s_axi_rresp <= '1; // SLVERR
    end else if ((s_axi_awaddr >= 8'h08 && s_axi_awaddr < 8'h10) || (s_axi_araddr >= 8'h08 && s_axi_araddr < 8'h10)) begin
        s_axi_rdata <= {2{32'b0}};
    end else if ((s_axi_awaddr == 8'h1C || s_axi_araddr == 8'h1C) && s_axi_rvalid) begin
        s_axi_rdata <= count;
        s_axi_rresp <= '0; // OKAY
    end
end

assign s_axi_bready = 1;
assign s_axi_rready = 1;

endmodule
