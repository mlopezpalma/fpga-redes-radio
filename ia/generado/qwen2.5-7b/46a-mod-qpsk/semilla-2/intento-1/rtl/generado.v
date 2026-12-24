module mod_qpsk #(parameter L=4)(input clk, input rst, output reg pide, output reg [1:0] d, input i, q, output iq_val);
    localparam N = 25;
    localparam WX = 2;
    localparam WC = 18;
    localparam FRAC = 4;
    localparam WA = 21;
    localparam WO = 16;
    localparam SIMETRICO = 1;

    reg [N-1:0] h;
    reg [WA-1:0] c[WXCoeffs-1:0];
    reg [WO-1:0] y_i, y_q;
    reg [15:0] acc_i, acc_q;
    reg [L-1:0] count;

    parameter WXCoeffs = 2**WX;

    // Coeficientes del filtro RRC
    initial begin
        h = rrc_tomas(N);
        c = {WXCoeffs{h}};
    end

    always @(posedge clk) begin
        if (rst) begin
            count <= 0;
            pide <= 0;
        end else begin
            if (count == 0) begin
                pide <= 1;
                d <= 0;
                count <= L - 1;
            end else begin
                if (count == L - 1) begin
                    pide <= 0;
                    count <= 0;
                end else begin
                    count <= count + 1;
                end
            end
        end
    end

    always @(posedge clk) begin
        if (pide) begin
            d <= i ? 2 : 0; // Mapeo Gray: bit 1 -> I, bit 0 -> Q; 0 -> +1, 1 -> -1
        end
    end

    always @(posedge clk) begin
        if (!rst && pide) begin
            acc_i <= 0;
            acc_q <= 0;
        end else if (count < L) begin
            acc_i <= acc_i + c[count] * i;
            acc_q <= acc_q + c[count] * q;
        end
    end

    always @(posedge clk) begin
        y_i <= {acc_i[WO-1:FRAC], acc_i[FRAC-1:0]} >> FRAC;
        y_q <= {acc_q[WO-1:FRAC], acc_q[FRAC-1:0]} >> FRAC;
    end

    assign iq_val = (count == L - 1) ? 1 : 0;

endmodule

function [15:0] rrc_tomas(input [3:0] n, input [3:0] l, input beta);
    // Implementación simplificada del filtro RRC
    case (n)
        0: return {beta / 2 + 1.5 - beta, 1 - beta, beta / 2 + 1.5 - beta};
        1: return {beta / 4 + 3/8 - beta, 3/2 - 2*beta, 3/4 - 3*beta/2, 3/8 - beta/4};
        // Otras implementaciones para n = 2 y 3
    endcase
endfunction

function [15:0] fir(input [L-1:0] x, input [WXCoeffs-1:0][15:0] c, input frac);
    reg [63:0] acc;
    integer i;
    acc = 0;
    for (i = 0; i < L; i = i + 1) begin
        acc = acc + x[i] * c[i];
    end
    return {acc[WO-1+frac:WO], acc[WO-1:0]};
endfunction

function [15:0] mapea(input [1:0] d);
    reg [15:0] y;
    case (d)
        2'b00: y = 4'd1; // +1
        2'b01: y = 4'd3; // -1
        2'b10: y = 4'd2; // -1
        2'b11: y = 4'd0; // +1
    endcase
    return y;
endfunction

function [L-1:0] rellena(input [15:0] a, input l);
    reg [L-1:0] x;
    integer i;
    x = '0;
    for (i = 0; i < L; i = i + 1) begin
        if (i % l == 0) begin
            x[i / l] = a[i / l];
        end
    end
    return x;
endfunction

function [L-1:0] modula(input [3:0] d, input c, input l, input frac);
    reg [15:0] ai, aq;
    ai = mapea(d[1]);
    aq = mapea(d[0]);
    return {fir(rellena(ai, l), c, frac), fir(rellena(aq, l), c, frac)};
endfunction
