module axi_lite_mac #(parameter AW=5) (
    input wire clk,
    input wire rst,
    input wire [31:0] s_axi_awaddr,
    input wire [31:0] s_axi_wdata,
    input wire [3:0] s_axi_wstrb,
    output reg [1:0] s_axi_bresp,
    input wire s_axi_awvalid,
    output reg s_axi_awready,
    input wire s_axi_wvalid,
    output reg s_axi_wready,
    output reg [31:0] s_axi_bdata,
    output reg s_axi_bvalid,
    input wire [31:0] s_axi_araddr,
    input wire s_axi_arvalid,
    output reg s_axi_arready,
    input wire s_axi_rready,
    output reg [31:0] s_axi_rdata,
    output reg [1:0] s_axi_rresp
);
    localparam ID = 4278190080; // 16'h13A0_0100 in decimal
    reg [15:0] a, b;
    reg prod, acc, n;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            s_axi_awready <= 0;
            s_axi_wready <= 0;
            s_axi_bvalid <= 0;
            s_axi_arready <= 0;
            s_axi_rdata <= 32'b0;
            s_axi_rresp <= 2'b0;
        end else begin
            if (s_axi_awvalid && s_axi_wvalid) begin
                case ({s_axi_awaddr[2:0], s_axi_awaddr[15:8]})
                    3: a <= {16{s_axi_wdata[15:0]}};
                    7: b <= {16{s_axi_wdata[15:0]}};
                    4: if (s_axi_wstrb & 8'h1) acc <= s_axi_wdata[15:0];
                       else n <= s_axi_wdata[15:0];
                endcase
            end
            case ({s_axi_araddr[2:0], s_axi_araddr[15:8]})
                3: a <= {16{s_axi_araddr[15:0]}};
                7: b <= {16{~s_axi_araddr[15:0]}};
                4: if (n == 0) s_axi_rdata <= 32'b0;
                   else begin
                       prod = a * b;
                       s_axi_rdata <= prod;
                   end
                8: s_axi_rdata <= acc;
                12: s_axi_rdata <= n;
            endcase
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            s_axi_bresp <= 2'b0;
            s_axi_wready <= 0;
            s_axi_arready <= 0;
        end else begin
            if (s_axi_awvalid && s_axi_wvalid) begin
                case ({s_axi_awaddr[2:0], s_axi_awaddr[15:8]})
                    3: a <= {16{s_axi_wdata[15:0]}};
                    7: b <= {16{~s_axi_wdata[15:0]}};
                    4: if (s_axi_wstrb & 8'h1) acc <= s_axi_wdata[15:0];
                       else n <= s_axi_wdata[15:0];
                endcase
                prod = a * b;
                if (s_axi_wstrb & 8'h1) begin
                    acc <= prod;
                    n <= 1;
                end else begin
                    acc <= acc + prod;
                    n <= n + 1;
                end
            end
            s_axi_bvalid <= 1;
            s_axi_wready <= 1;
            if (s_axi_rready) begin
                case ({s_axi_araddr[2:0], s_axi_araddr[15:8]})
                    4: if (n == 0) s_axi_rdata <= 32'b0;
                       else begin
                           prod = a * b;
                           s_axi_rdata <= prod;
                       end
                    8: s_axi_rdata <= acc;
                    12: s_axi_rdata <= n;
                endcase
                s_axi_rresp <= 2'b0;
            end else begin
                s_axi_bvalid <= 0;
            end
        end
    end

endmodule
