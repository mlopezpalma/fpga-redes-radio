module acelerador_wb (
    input wire clk,
    input wire rst,
    input wire [31:0] wb_dat_i,
    output reg [31:0] wb_dat_o,
    input wire wb_cyc_i,
    input wire wb_stb_i,
    output reg wb_ack_o,
    input wire [3:0] wb_sel_i,
    input wire [2:0] wb_adr_i
);

parameter ID = 19'h19A0_0100;
reg [31:0] a, b, acc, n, despl;
reg [7:0] sel;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        wb_dat_o <= 32'b0;
        wb_ack_o <= 1'b0;
        a <= 32'b0;
        b <= 32'b0;
        acc <= 32'b0;
        n <= 8'b0;
        despl <= 5'b0;
    end else begin
        if (wb_cyc_i & wb_stb_i) begin
            case (wb_adr_i)
                3'b000: wb_dat_o <= ID;
                3'b001: if (wb_sel_i[0]) acc <= 32'b0; n <= 8'b0;
                3'b010: a <= {a[29:0], wb_dat_i[7]};
                3'b011: b <= {b[29:0], wb_dat_i[7]};
                3'b100: acc <= (acc + producto(a, b)) & 32'd65535;
                3'b101: n <= n + 1;
                3'b110: despl <= {despl[4:0], wb_dat_i[7]};
                3'b111: begin
                    acc <= con_signo(acc) >> despl;
                    acc = min(max(acc, 8'd0), 8'd127);
                end
            endcase
        end else begin
            wb_dat_o <= acc & 32'hFF_FF_FF_FF; // Datos de lectura registrados
            wb_ack_o <= ~wb_ack_o;
        end
    end
end

function [31:0] producto(input [31:0] a, input [31:0] b);
    return {a[7]*b[7], (a[8]*b[6]+a[7]*b[8]), (a[9]*b[5]+a[8]*b[9]+a[7]*b[10]),
            (a[10]*b[4]+a[9]*b[10]+a[8]*b[11]+a[7]*b[12]),
            (a[11]*b[3]+a[10]*b[11]+a[9]*b[12]+a[8]*b[13]+a[7]*b[14]),
            (a[12]*b[2]+a[11]*b[12]+a[10]*b[13]+a[9]*b[14]+a[8]*b[15]+
             a[7]*b[16]), (a[13]*b[1]+a[12]*b[13]+a[11]*b[14]+a[10]*b[15]+
                           a[9]*b[16]+a[8]*b[17]+a[7]*b[18]),
            (a[14]*b[0]+a[13]*b[14]+a[12]*b[15]+a[11]*b[16]+a[10]*b[17]+
             a[9]*b[18]+a[8]*b[19]+a[7]*b[20])};
endfunction

function [31:0] con_signo(input [31:0] v, input int bits = 32);
    return (v >> (bits - 1)) ? v - (1 << bits) : v;
endfunction

function [7:0] min(input [7:0] x, input [7:0] y);
    return x < y ? x : y;
endfunction

function [7:0] max(input [7:0] x, input [7:0] y);
    return x > y ? x : y;
endfunction
