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

localparam ID = 32'h19A0_0100;

reg [31:0] a, b, acc, n, despl;

always @(posedge clk) begin
    if (rst) begin
        a <= 32'h0;
        b <= 32'h0;
        acc <= 32'h0;
        n <= 32'h0;
        despl <= 5'b00000;
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'b000: // ID
                acc <= ID;
            3'b001: // CTRL
                n <= 32'h0;
            3'b010: // A
                if (wb_we_i && wb_sel_i[0]) a <= wb_dat_i;
            3'b011: // B
                if (wb_we_i && wb_sel_i[0]) b <= wb_dat_i;
            3'b100: // ACC
                acc <= min(max(acc + producto(a, b), -2**31), 2**31 - 1);
            3'b101: // N
                n <= n + 1;
            3'b110: // DESPL
                if (wb_we_i && wb_sel_i[0]) despl <= wb_dat_i & 5'b11111;
            3'b111: // RES
                acc <= relu8(acc, despl);
        endcase
    end
end

always @(posedge clk) begin
    if (wb_adr_i != 3'b000 && wb_cyc_i && wb_stb_i) wb_dat_o <= acc;
end

assign wb_ack_o = wb_cyc_i && wb_stb_i;

function [31:0] producto (
    input [31:0] a,
    input [31:0] b
);
begin
    producto = 0;
    for (int i = 0; i < 4; i = i + 1) begin
        int8_t ai = {a[7:0], a[23:16], a[31:24], a[39:32]} >> (i * 8);
        int8_t bi = {b[7:0], b[23:16], b[31:24], b[39:32]} >> (i * 8);
        producto = producto + ai * bi;
    end
endfunction

function [31:0] relu8 (
    input [31:0] acc,
    input [5:0] despl
);
begin
    if (acc >= -2**31 && acc <= 2**31 - 1) begin
        return acc >> despl;
    end else if (acc < -2**31) begin
        return 0;
    end else begin
        return 127;
    end
endfunction

function [31:0] min (
    input [31:0] a,
    input [31:0] b
);
begin
    if (a <= b) begin
        return a;
    end else begin
        return b;
    end
endfunction

function [31:0] max (
    input [31:0] a,
    input [31:0] b
);
begin
    if (a >= b) begin
        return a;
    end else begin
        return b;
    end
endfunction

endmodule
