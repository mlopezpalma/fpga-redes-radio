module axi_mem_solapado #(parameter DW=32, parameter AW=16, parameter IDW=4, parameter PAL=256) (input clk, input rst, output reg [IDW-1:0] awvalid, output reg [AW-1:0] awaddr, output reg [3:0] awlen, output reg [2:0] awburst, output reg wvalid, output reg [DW-1:0] wdata, output reg [DW/8-1:0] wstrb, input wready, output reg wlast, input bvalid, output reg bready, output reg [1:0] bresp, output reg arvalid, output reg [AW-1:0] araddr, output reg [3:0] arlen, output reg [2:0] arburst, input rvalid, output reg rready, input [DW-1:0] rdata, input [1:0] rresp, input rlast);
    reg [IDW-1:0] awaddr_reg;
    reg [AW-1:0] awlen_reg;
    reg [2:0] awburst_reg;
    reg [DW/8-1:0] wstrb_reg;
    reg [3:0] arlen_reg;
    reg [2:0] arburst_reg;

    always @(posedge clk) begin
        if (rst) begin
            awvalid <= 0;
            awaddr <= 0;
            awlen <= 0;
            awburst <= 0;
            wvalid <= 0;
            wdata <= 0;
            wstrb <= 0;
            wlast <= 0;
            bready <= 0;
            arvalid <= 0;
            araddr <= 0;
            arlen <= 0;
            arburst <= 0;
            rready <= 0;
        end else begin
            // Aw valid and ready logic
            if (awvalid && awready) begin
                awaddr_reg <= awaddr;
                awlen_reg <= awlen;
                awburst_reg <= awburst;
                wvalid <= 1;
                wdata <= {DW{wdata[31]}};
                wstrb_reg <= wstrb;
                if (awlen == 0) begin
                    wlast <= 1;
                end else begin
                    wlast <= 0;
                end
            end else begin
                wvalid <= 0;
                wlast <= 0;
            end

            // W ready and valid logic
            if (wready && wvalid) begin
                awvalid <= 0;
                if (awlen_reg > 1) begin
                    awlen_reg <= awlen_reg - 1;
                end
                if (awlen_reg == 0) begin
                    bready <= 1;
                    if (bvalid) begin
                        bresp <= {2{bresp[1]}}; // Simulamos BRESP OKAY o SLVERR
                    end
                end
            end

            // Ar valid and ready logic
            if (arvalid && arready) begin
                araddr_reg <= araddr;
                arlen_reg <= arlen;
                arburst_reg <= arburst;
                rready <= 1;
            end else begin
                rready <= 0;
            end

            // R valid and ready logic
            if (rvalid && rready) begin
                // Simulamos la respuesta RDATA y RLAST
                wdata <= {DW{wdata[31]}};
                bresp <= {2{bresp[1]}}; // Simulamos BRESP OKAY o SLVERR
                rlast <= 0;
            end

            if (rlast && rvalid) begin
                rready <= 0;
            end
        end
    end
endmodule
