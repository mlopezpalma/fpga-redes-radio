module axi_lite_mac #(
    parameter AW = 5
) (
    input wire clk,
    input wire rst,
    input wire [31:0] s_axi_awaddr,
    input wire [31:0] s_axi_wdata,
    input wire [3:0] s_axi_wstrb,
    output reg [31:0] s_axi_bresp,
    output reg s_axi_bvalid,
    input wire s_axi_bready,
    input wire [31:0] s_axi_araddr,
    output reg [31:0] s_axi_rdata,
    output reg [1:0] s_axi_rresp,
    output reg s_axi_rvalid,
    input wire s_axi_rready
);
    localparam ID = 16'h13A0_0100;
    reg [31:0] acc, a, b, n;
    reg [29:0] count;

    parameter MASCARA = 32'b1111_1111_1111_1111_1111_1111_1111_1111;
    parameter CICLOS_ESCRITURA = 3;
    parameter CICLOS_LECTURA = 2;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            s_axi_bvalid <= 0;
            s_axi_rdata <= 0;
            s_axi_rresp <= 2'b00;
            s_axi_rvalid <= 0;
            acc <= 0;
            a <= 0;
            b <= 0;
            n <= 0;
            prod <= 0;
        end else begin
            case (s_axi_awaddr)
                4'h0: begin
                    if (s_axi_bready) begin
                        s_axi_bvalid <= 1;
                        s_axi_bresp <= 2'b00;
                    end
                end
                4'h8: a <= {a[31:16], s_axi_wdata[15:0]};
                4'hC: b <= {b[31:16], s_axi_wdata[15:0]};
                default: begin
                    s_axi_bvalid <= 0;
                    s_axi_bresp <= 2'b00;
                end
            endcase

            case (s_axi_araddr)
                4'h8: begin
                    if (s_axi_rready) begin
                        s_axi_rdata <= a;
                        s_axi_rvalid <= 1;
                        s_axi_rresp <= 2'b00;
                    end
                end
                4'hc: begin
                    if (s_axi_rready) begin
                        s_axi_rdata <= b;
                        s_axi_rvalid <= 1;
                        s_axi_rresp <= 2'b00;
                    end
                end
                4'h4: begin
                    if (s_axi_wstrb[0]) begin
                        acc <= (acc + prod) & MASCARA;
                        n <= (n + 1) & MASCARA;
                    end
                end
                4'h0: begin
                    s_axi_rdata <= ID;
                    s_axi_rvalid <= 1;
                    s_axi_rresp <= 2'b00;
                end
                default: begin
                    s_axi_rdata <= 32'b0;
                    s_axi_rvalid <= 0;
                    s_axi_rresp <= 2'b01;
                end
            endcase

            if (s_axi_wstrb[1]) begin
                a <= {a[31:16], s_axi_wdata[15:0]};
            end
            if (s_axi_wstrb[2]) begin
                b <= {b[31:16], s_axi_wdata[15:0]};
            end

            // Calcular prod solo cuando se escribe en 4'h8 y 4'hC
            if (s_axi_awaddr == 4'h8 || s_axi_awaddr == 4'hC) begin
                prod <= {{prod[31:16]}, s_axi_wdata[15:0]} * {{prod[31:16]}, a[15:0]};
            end
        end
    end

    always @(posedge clk) begin
        if (s_axi_bready && s_axi_awaddr == 4'h0) begin
            count <= 0;
        end else if (!s_axi_bready && count < CICLOS_ESCRITURA - 1) begin
            count <= count + 1;
        end
    end

    always @(posedge clk) begin
        if (s_axi_rready && s_axi_araddr == 4'h8 || s_axi_araddr == 4'hc) begin
            count <= 0;
        end else if (!s_axi_rready && count < CICLOS_LECTURA - 1) begin
            count <= count + 1;
        end
    end

endmodule
