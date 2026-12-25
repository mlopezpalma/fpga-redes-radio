module axi_lite_ciclos #(
    parameter AW = 5
) (
    input wire clk,
    input wire rst,
    input wire [AW-1:0] s_axi_awaddr,
    input wire [31:0] s_axi_wdata,
    input wire [3:0] s_axi_wstrb,
    output wire [1:0] s_axi_bresp,
    input wire s_axi_bvalid,
    output wire s_axi_bready,
    input wire [AW-1:0] s_axi_araddr,
    output wire [31:0] s_axi_rdata,
    output wire [1:0] s_axi_rresp,
    input wire s_axi_rvalid,
    output wire s_axi_rready
);

reg [31:0] cycles;
always @(posedge clk) begin
    if (rst) cycles <= 32'h0;
    else cycles <= cycles + 1;
end

reg [AW-1:0] addr_reg;
wire [AW-1:0] addr_eq_ar = s_axi_araddr == addr_reg;
reg [31:0] data_out;

always @(posedge clk) begin
    if (rst) begin
        data_out <= 32'h13A00100;
        addr_reg <= 5'b00000;
    end else if (addr_eq_ar && s_axi_rready) begin
        case(addr_reg)
            8: data_out[31:24] <= cycles[7:0];
            9: data_out[31:24] <= cycles[15:8];
            10: data_out[31:24] <= cycles[23:16];
            11: data_out[31:24] <= cycles[31:24];
        endcase
    end else if (s_axi_awaddr == addr_reg && s_axi_bvalid) begin
        s_axi_bresp <= 2'b0;
    end
end

assign s_axi_rdata = data_out;
assign s_axi_bready = 1'b1;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        addr_reg <= 5'b00000;
        s_axi_rresp <= 2'b0;
        s_axi_rvalid <= 1'b0;
    end else if (addr_eq_ar && s_axi_rready) begin
        s_axi_rresp <= 2'b0;
        s_axi_rvalid <= 1'b1;
    end else if (s_axi_awaddr == addr_reg && s_axi_bvalid) begin
        s_axi_rvalid <= 1'b0;
    end else begin
        s_axi_rvalid <= 1'b0;
    end
end

endmodule
