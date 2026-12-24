module nco #(
    parameter N = 32, 
    parameter P = 12, 
    parameter A = 16
) (
    input wire clk,
    input wire rst,
    input wire [N-1:0] fcw,
    output reg [A-1:0] seno,
    output reg [A-1:0] coseno
);

localparam M = P - 2;
typedef bit [M+1:0] dir_t;
typedef bit [A-1:0] amp_t;

function [A-2:0] faz_to_amp(input [N-1:0] faz);
    return $signed({1'b0, faz[M-1:0]});
endfunction

reg [N-1:0] fase;
reg [M-1:0] dir_s, dir_c;
reg neg_s, neg_c;
wire [A-2:0] ms, mc;
reg ns, nc;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        fase <= 0;
    end else begin
        fase <= fase + fcw;
    end
end

assign dir_s = {~fase[M-1:M], fase[P-2:0]};
assign dir_c = {~(fase + 2**M)[M-1:M], (fase + 2**M)[P-2:0]};
assign neg_s = fase[P-1];
assign neg_c = (fase + 2**M)[P-1];

always_comb begin
    ms = faz_to_amp(dir_s);
    mc = faz_to_amp(dir_c);
    ns = neg_s;
    nc = neg_c;
end

always @* begin
    seno   = (ns) ? -{A{1'b0}} | ms : {A{1'b0}} | ms;
    coseno = (nc) ? -{A{1'b0}} | mc : {A{1'b0}} | mc;
end

endmodule
