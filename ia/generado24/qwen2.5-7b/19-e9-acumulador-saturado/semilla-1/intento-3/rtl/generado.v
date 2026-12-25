module acelerador_sat #
(
    parameter ADDR_WIDTH = 3,
    parameter DATA_WIDTH = 32
)
(
    input wire clk,
    input wire rst_n,
    input wire wb_cyc_i,
    input wire wb_stb_i,
    input wire wb_we_i,
    input wire [ADDR_WIDTH-1:0] wb_adr_i,
    input wire [DATA_WIDTH-1:0] wb_sel_i,
    input wire [DATA_WIDTH-1:0] wb_dat_i,
    output reg [DATA_WIDTH-1:0] wb_dat_o,
    output reg wb_ack_o
);
    localparam ID = 32'h19A0_0100;
    reg [7:0] a [0:3];
    reg [7:0] b [0:3];
    reg [31:0] acc;
    reg [31:0] n;
    reg [5:0] despl;

    always @(posedge clk) begin
        if (!rst_n) begin
            wb_dat_o <= 32'b0;
            wb_ack_o <= 1'b0;
            id <= ID;
            a[0] <= 8'd0; a[1] <= 8'd0; a[2] <= 8'd0; a[3] <= 8'd0;
            b[0] <= 8'd0; b[1] <= 8'd0; b[2] <= 8'd0; b[3] <= 8'd0;
            acc <= 32'd0;
            n <= 32'd0;
            despl <= 6'd0;
        end else if (wb_cyc_i & wb_stb_i) begin
            case (wb_adr_i)
                3'b000: id <= ID;
                3'b001: begin
                    if (wb_we_i) begin
                        n <= 32'd0;
                    end else begin
                        wb_dat_o <= {despl, 5{8'bx}};
                        wb_ack_o <= 1'b1;
                    end
                end
                3'b010: a[0] <= wb_dat_i[7:0];
                3'b011: b[0] <= wb_dat_i[7:0];
                3'b100: begin
                    if (wb_we_i) begin
                        n <= 32'd0;
                        acc <= 32'd0;
                        for (int k = 0; k < 4; k++) begin
                            a[k] <= wb_dat_i[(k+1)*8-1:k*8];
                            b[k] <= wb_dat_i[32+(k+1)*8-1:32+k*8];
                        end
                    end else begin
                        wb_dat_o <= acc;
                        wb_ack_o <= 1'b1;
                    end
                end
                3'b101: acc <= (acc + producto(a, b)) & 32'd4294967295;
                3'b110: despl <= wb_dat_i[5:0];
                default: begin
                    if (!wb_we_i) begin
                        case (wb_adr_i)
                            3'b001: wb_dat_o <= {despl, 5{8'bx}};
                            3'b010: wb_dat_o <= a[0];
                            3'b011: wb_dat_o <= b[0];
                            3'b100: wb_dat_o <= acc;
                            3'b111: wb_dat_o <= {relu8(acc, despl), 24{8'bx}};
                        endcase
                        wb_ack_o <= 1'b1;
                    end else begin
                        // No se escribe en registros de lectura
                    end
                end
            endcase
        end else begin
            wb_dat_o <= 32'b0;
            wb_ack_o <= 1'b0;
        end
    end

    function [31:0] producto;
    input [7:0] x, y;
    begin
        producto = (x * y) >> 8;
    end
    endfunction

    function [31:0] relu8;
    input [31:0] acc, despl;
    begin
        if (acc >= -2147483648 && acc <= 2147483647) begin
            relu8 = {despl[5], despl[4:0], acc >> despl};
        end else if (acc < -2147483648) begin
            relu8 = 32'd-2147483648;
        end else begin
            relu8 = 32'd2147483647;
        end
    end
endmodule
