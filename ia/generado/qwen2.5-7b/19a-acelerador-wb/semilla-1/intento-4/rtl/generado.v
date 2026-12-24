module acelerador_wb(
    input wire clk,
    input wire rst_n,
    input wire [31:0] wb_cyc_i, wb_stb_i, wb_we_i,
    input wire [2:0] wb_adr_i,
    input wire [31:0] wb_sel_i, wb_dat_i,
    output wire wb_ack_o,
    output reg [31:0] wb_dat_o
);

// Variables de estado
reg [31:0] id = 19A0_0100;
reg [7:0] a[3:0] = '{8'hFF, 8'hFF, 8'hFF, 8'hFF};
reg [7:0] b[3:0] = '{8'hFF, 8'hFF, 8'hFF, 8'hFF};
reg [31:0] n = 0;
reg [4:0] despl = 0;
reg [31:0] acc = 0;

// Procesamiento de Wishbone
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        wb_dat_o <= 0;
        wb_ack_o <= 0;
    end else if (wb_cyc_i & wb_stb_i & !wb_ack_o) begin
        case (wb_adr_i)
            3'b000: wb_dat_o <= id;
            3'b001: begin
                if (wb_sel_i[0]) begin
                    n <= 0;
                    acc <= 0;
                end
            end
            3'b010: a <= {a[2], a[3], wb_dat_i[7:0]};
            3'b011: b <= {b[2], b[3], wb_dat_i[7:0]};
            3'b100: acc <= (acc + producto(a, b)) & 32'hFFFF_FFFF;
            3'b101: n <= n + 1 & 32'hFFFF_FFFF;
            3'b110: despl <= wb_dat_i[4:0];
            3'b111: begin
                wb_dat_o <= min(max(acc >> despl, 0), 127);
            end
        default: wb_dat_o <= 0;
        endcase
        wb_ack_o <= wb_cyc_i & wb_stb_i & !wb_ack_o;
    end else begin
        wb_ack_o <= 0;
    end
end

// Funciones auxiliares
function [31:0] producto(input [7:0] a, b);
    reg [17:0] prod = 0;
    for (int i = 0; i < 4; i++) begin
        prod += a[i] * b[i];
    end
    return {prod[17], prod[17], prod[17], prod[16]};
endfunction

function [31:0] min(input [31:0] x, y);
    if (x < y) begin
        return x;
    end else begin
        return y;
    end
endfunction

function [31:0] max(input [31:0] x, y);
    if (x > y) begin
        return x;
    end else begin
        return y;
    end
endfunction

endmodule
