module acelerador_sat (
    input wire clk,
    input wire rst,
    input wire wb_cyc_i,
    input wire wb_stb_i,
    input wire wb_we_i,
    input wire [2:0] wb_adr_i,
    input wire [3:0] wb_sel_i,
    input wire [31:0] wb_dat_i,
    output wire [31:0] wb_dat_o,
    output reg wb_ack_o
);

parameter ID = 47520;
reg [31:0] a, b, acc, n, despl;

always @(posedge clk) begin
    if (rst) begin
        a <= 0;
        b <= 0;
        acc <= 0;
        n <= 0;
        despl <= 0;
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'b001: begin
                if (wb_we_i) begin
                    a <= wb_dat_i & {28{1'b0}};
                end
            end
            3'b010: begin
                if (wb_we_i && wb_sel_i[0]) begin
                    b <= wb_dat_i & {28{1'b0}};
                end
            end
            3'b011: begin
                acc <= min(max(acc + producto(a, b), -2**31), 2**31 - 1) & {31{1'b0}};
                n <= (n + 1) & {31{1'b0}};
            end
            3'b100: begin
                if (wb_we_i && wb_sel_i[0]) begin
                    acc <= 0;
                    n <= 0;
                end
            end
            3'b101: despl <= wb_dat_i & {5{1'b0}};
        endcase
    end
end

always @(posedge clk) wb_ack_o <= wb_cyc_i && wb_stb_i;

function [31:0] producto;
    input [31:0] a, b;
begin
    return (a[7] ? a - 256 : a) * (b[7] ? b - 256 : b);
end

function [31:0] min;
    input [31:0] a, b;
begin
    if (a >= b)
        return b;
    else
        return a;
end

function [31:0] max;
    input [31:0] a, b;
begin
    if (a <= b)
        return b;
    else
        return a;
end

function [7:0] int8;
    input [31:0] x;
begin
    return x[7] ? x - 256 : x;
end

function [31:0] carriles;
    input [31:0] palabra;
begin
    return {int8(palabra >> 24), int8(palabra >> 16), int8(palabra >> 8), int8(palabra)};
end

function [31:0] con_signo;
    input [31:0] v;
    input integer bits = 32;
begin
    return v[bits - 1] ? v - 2**bits : v;
end

function [31:0] mezcla;
    input [31:0] viejo, nuevo;
    input [3:0] sel;
begin
    if (sel & {4{1'b1}})
        return nuevo;
    else
        return viejo;
end

function [31:0] relu8;
    input [31:0] acc;
    input integer despl;
begin
    return con_signo(acc) >> despl;
end

function [31:0] empaqueta;
    input [7:0] v[];
begin
    return {v[3], v[2], v[1], v[0]};
end

always @(posedge clk) begin
    case (wb_adr_i)
        3'b000, 3'b002, 3'b004: wb_dat_o <= ID;
        3'b005: wb_dat_o <= n;
        3'b006: wb_dat_o <= despl;
        3'b007: wb_dat_o <= relu8(acc, despl);
        default: begin
            case (wb_adr_i)
                3'b001: wb_dat_o <= a & {28{1'b0}};
                3'b010: wb_dat_o <= b & {28{1'b0}};
                3'b011: wb_dat_o <= acc;
                default: wb_dat_o <= 32'hDEADBEEF; // Default value
            endcase
        end
    endcase
end

endmodule
