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
integer i;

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
                n <= (n + 1) & {31{1'b0});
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
    integer i;
begin
    producto = 0;
    for (i = 0; i < 4; i = i + 1) begin
        producto = producto + carriles(a)[i] * carriles(b)[i];
    end
end

function [31:0] min;
    input [31:0] a, b;
begin
    if (a >= b)
        min = b;
    else
        min = a;
end

function [31:0] max;
    input [31:0] a, b;
begin
    if (a <= b)
        max = b;
    else
        max = a;
end

function [7:0] int8;
    input [31:0] x;
begin
    if (x[31])
        int8 = x - 256;
    else
        int8 = x;
end

function [31:0] carriles;
    input [31:0] palabra;
    output reg [31:0] result;
begin
    result = {carriles(palabra)[3], carriles(palabra)[2], carriles(palabra)[1], carriles(palabra)[0]};
end

function [31:0] con_signo;
    input [31:0] v;
    input integer bits = 32;
begin
    if (v >> (bits - 1))
        con_signo = v - 2**bits;
    else
        con_signo = v;
end

function [31:0] mezcla;
    input [31:0] viejo, nuevo;
    input [3:0] sel;
begin
    mezcla = (sel & {4{1'b1}}) ? nuevo : viejo;
end

function [31:0] relu8;
    input [31:0] acc;
    input integer despl;
begin
    if (acc >> 31)
        relu8 = -2**31 + (acc & {31{1'b1}});
    else
        relu8 = acc >> despl;
end

function [31:0] empaqueta;
    input [7:0] v[];
begin
    result = {empaqueta(v)[3], empaqueta(v)[2], empaqueta(v)[1], empaqueta(v)[0]};
end

endmodule
