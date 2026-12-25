module axi_lite_ciclos #(parameter AW=5) (
    input clk,
    input rst,
    input [AW-1:0] s_axi_awaddr,
    input s_axi_awvalid,
    output reg s_axi_awready,
    input [31:0] s_axi_wdata,
    input [3:0] s_axi_wstrb,
    input s_axi_wvalid,
    output reg s_axi_wready,
    output reg [1:0] s_axi_bresp,
    output reg s_axi_bvalid,
    input s_axi_bready,
    input [AW-1:0] s_axi_araddr,
    input s_axi_arvalid,
    output reg s_axi_arready,
    output reg [31:0] s_axi_rdata,
    output reg [1:0] s_axi_rresp,
    output reg s_axi_rvalid,
    input s_axi_rready
);

reg [31:0] cycles;
reg [32-1:0] id, ctrl, a, b, prod, acc, n;

initial begin
    cycles = 0;
    id = 13'd13A00;
    ctrl = 4'b0001;
    a = 32'd0;
    b = 32'd0;
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        cycles <= 0;
        id <= 13'd13A00;
        ctrl <= 4'b0001;
        a <= 32'd0;
        b <= 32'd0;
    end else if (s_axi_awvalid && s_axi_awready) begin
        case (s_axi_awaddr)
            8'h0: id <= {id[29:5], s_axi_wdata[4:0]};
            8'h4: ctrl <= s_axi_wdata[3:0];
            8'h8: a <= s_axi_wdata;
            8'hC: b <= s_axi_wdata;
        endcase
    end else if (s_axi_arvalid && s_axi_arready) begin
        case (s_axi_araddr)
            8'h0: ;
            8'h4: ;
            8'h8: ;
            8'hC: ;
            8'h10: prod <= a * b;
            8'h14: acc <= prod / n;
            8'h18: n <= s_axi_wdata[31:0];
        endcase
    end else if (s_axi_arvalid && s_axi_rready) begin
        case (s_axi_araddr)
            8'h0: ;
            8'h4: ;
            8'h8: ;
            8'hC: ;
            8'h10: s_axi_rdata <= prod;
            8'h14: s_axi_rdata <= acc;
            8'h18: s_axi_rdata <= n;
            8'h1C: begin
                if (s_axi_arready) s_axi_rdata <= cycles;
                else s_axi_bresp <= 2'b10; // SLVERR
            end
        endcase
    end
end

always @(posedge clk) begin
    if (!rst && !s_axi_awvalid && !s_axi_arvalid) begin
        cycles <= cycles + 1;
    end
end

assign s_axi_awready = (s_axi_awaddr == 8'h0 || s_axi_awaddr == 8'h4 || s_axi_awaddr == 8'h8 || s_axi_awaddr == 8'hC) && !rst;
assign s_axi_wready = (s_axi_awaddr == 8'h0 || s_axi_awaddr == 8'h4 || s_axi_awaddr == 8'h8 || s_axi_awaddr == 8'hC) && !rst;
assign s_axi_arready = (s_axi_araddr == 8'h0 || s_axi_araddr == 8'h4 || s_axi_araddr == 8'h8 || s_axi_araddr == 8'hC || s_axi_araddr == 8'h10 || s_axi_araddr == 8'h14 || s_axi_araddr == 8'h18) && !rst;
assign s_axi_bresp = (s_axi_awaddr == 8'h0 || s_axi_awaddr == 8'h4 || s_axi_awaddr == 8'h8 || s_axi_awaddr == 8'hC) ? 2'b00 : 2'b10;
assign s_axi_rresp = (s_axi_araddr == 8'h0 || s_axi_araddr == 8'h4 || s_axi_araddr == 8'h8 || s_axi_araddr == 8'hC) ? 2'b00 : 2'b10;

endmodule
