module acelerador_sat (
    input wire clk,
    input wire rst,

    // Wishbone B4 clásico de 19a
    input wire wb_cyc_i,
    input wire wb_stb_i,
    input wire wb_we_i,
    input wire [2:0] wb_adr_i,
    input wire wb_sel_i,
    input wire [31:0] wb_dat_i,

    output reg [31:0] wb_dat_o,
    output reg wb_ack_o
);

reg [7:0] ctrl;
reg [3:0] a;
reg [3:0] b;
reg [31:0] acc;
reg [31:0] t;
reg [31:0] n;
reg [7:0] despl;
reg [7:0] relu;
reg [7:0] res;

function [31:0] producto_escalar(input reg [3:0] a, input reg [3:0] b);
    product = (a[0]*b[0]) + (a[1]*b[1]) + (a[2]*b[2]) + (a[3]*b[3]);
    return product;
endfunction

function [31:0] relu8(input reg [31:0] acc, input reg [7:0] despl);
    v = con_signo(acc) >> despl;
    return min(max(v, 0), 127);
endfunction

function [31:0] mezcla(input reg [3:0] viejo, input reg [3:0] nuevo, input wire [3:0] sel);
    m = {1'b0, sel[0], sel[1], sel[2]};
    return (viejo & ~m | nuevo & m) & 31'hFFFFFF;
endfunction

function [31:0] con_signo(input reg [31:0] v, input wire [31:0] bits=32);
    if (v > 0)
        v = v - (1 << bits);
    end
    return v;
endfunction

always @(posedge clk) begin
    if (rst) begin
        ctrl <= 8'd0;
        a <= 4'h0;
        b <= 4'h0;
        acc <= 32'h00000000;
        n <= 0;
        despl <= 0;
        relu <= 0;
        res <= 0;
    end else if (wb_cyc_i && wb_stb_i) begin
        case (ctrl)
            8'd1: begin
                a <= {4'h0, 4'h0, 4'h0, 4'h0};
                b <= {4'h0, 4'h0, 4'h0, 4'h0};
            end
            default:;
        endcase

        case (wb_adr_i)
            3'd2: begin
                a <= mezcla(a, wb_dat_i[31:24], wb_sel_i);
            end
            3'd3: begin
                b <= mezcla(b, wb_dat_i[31:24], wb_sel_i);
                t <= con_signo(acc) + producto_escalar(a, b);
                acc <= min(max(t, -2**31), 2**31 - 1) & MASCARA;
                n <= (n + 1) & MASCARA;
            end
            default:;
        endcase
    end
end

always @(posedge clk) begin
    if (rst) begin
        ctrl <= 8'd0;
        a <= 4'h0;
        b <= 4'h0;
        acc <= 32'h00000000;
        n <= 0;
        despl <= 0;
        relu <= 0;
        res <= 0;
    end else if (wb_cyc_i && wb_stb_i) begin
        case (ctrl)
            8'd2: begin
                despl <= wb_dat_i[7:0];
            end
            default:;
        endcase

        case (wb_adr_i)
            3'd6: begin
                despl <= wb_dat_i[7:0];
            end
            default:;
        endcase
    end
end

always @(posedge clk) begin
    if (rst) begin
        ctrl <= 8'd0;
        a <= 4'h0;
        b <= 4'h0;
        acc <= 32'h00000000;
        n <= 0;
        despl <= 0;
        relu <= 0;
        res <= 0;
    end else if (wb_cyc_i && wb_stb_i) begin
        case (ctrl)
            8'd3: begin
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase

        case (wb_adr_i)
            3'd4: begin
                relu <= relu8(acc, despl);
            end
            default:;
        endcase
    end
end

always @(posedge clk) begin
    if (rst) begin
        ctrl <= 8'd0;
        a <= 4'h0;
        b <= 4'h0;
        acc <= 32'h00000000;
        n <= 0;
        despl <= 0;
        relu <= 0;
        res <= 0;
    end else if (wb_cyc_i && wb_stb_i) begin
        case (ctrl)
            8'd4: begin
                res <= 0;
            end
            default:;
        endcase

        case (wb_adr_i)
            3'd7: begin
                res <= relu;
            end
            default:;
        endcase
    end
end

always @(posedge clk) begin
    if (rst) begin
        ctrl <= 8'd0;
        a <= 4'h0;
        b <= 4'h0;
        acc <= 32'h00000000;
        n <= 0;
        despl <= 0;
        relu <= 0;
        res <= 0;
    end else if (wb_cyc_i && wb_stb_i) begin
        case (ctrl)
            8'd5: begin
                n <= 0;
            end
            default:;
        endcase

        case (wb_adr_i)
            3'd5: begin
                n <= (n + 1) & MASCARA;
            end
            default:;
        endcase
    end
end

always @(posedge clk) begin
    if (rst) begin
        ctrl <= 8'd0;
        a <= 4'h0;
        b <= 4'h0;
        acc <= 32'h00000000;
        n <= 0;
        despl <= 0;
        relu <= 0;
        res <= 0;
    end else if (wb_cyc_i && wb_stb_i) begin
        case (ctrl)
            8'd6: begin
                despl <= 0;
            end
            default:;
        endcase

        case (wb_adr_i)
            3'd6: begin
                despl <= wb_dat_i[7:0];
            end
            default:;
        endcase
    end
end

assign wb_ack_o = 1'b1;

endmodule
