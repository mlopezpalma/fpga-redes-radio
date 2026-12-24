module mod_qpsk #(parameter L=4)(input clk, input rst, output pide, output [1:0] d, input i, q, output iq_val);
    localparam N = 25;
    localparam WX = 2;
    localparam WC = 18;
    localparam FRAC = 4;
    localparam WA = 21;
    localparam WO = 16;

    reg [N-1:0] h;
    reg [WA-1:0] c[WXCoeffs-1:0];
    reg [WO-1:0] y_i, y_q;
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
        if (pide || !rst) begin
            d <= i ? 2 : 0; // Mapeo Gray: bit 1 -> I, bit 0 -> Q; 0 -> +1, 1 -> -1
        end else if (!rst && pide) begin
            count <= 0;
        end
    end

    always @(posedge clk) begin
        if (pide || !rst) begin
            y_i <= {h[count] * i[2:0], h[count] >> 4};
            y_q <= {h[count] * q[2:0], h[count] >> 4};
        end else begin
            y_i <= 16'b0;
            y_q <= 16'b0;
        end
    end

    assign iq_val = (count == L - 1) ? 1 : 0;

endmodule

function [15:0] rrc_tomas(input [3:0] n, input [3:0] l, input beta);
    // Implementación simplificada del filtro RRC
    case (n)
        4'h0: return {2'd0.8769, 2'd1.5 - 2'd0.8769};
        4'h1: return {2'd0.3556, 2'd1.5 - 2'd0.3556, 2'd1.5 - 2'd0.3556 / 2, 2'd0.3556 / 2};
        // Otras implementaciones para n = 2 y 3
    endcase
endfunction

// Función FIR simplificada
function [WO-1:0] fir(input [L-1:0] x, input [WXCoeffs-1:0][15:0] c);
    reg [63:0] acc;
    integer i;
    acc = 0;
    for (i = 0; i < L; i = i + 1) begin
        acc = acc + x[i] * c[i];
    end
    return {acc[WO-1+FRAC:WO], acc[WO-1:0]};
endfunction

// Función de mapeo Gray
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

// Función de relleno con ceros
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

// Función de módulo QPSK
function [L-1:0] modula(input [3:0] d, input c, input l, input frac);
    reg [15:0] ai, aq;
    ai = mapea(d[1]);
    aq = mapea(d[0]);
    return {fir(rellena(ai, l), c, frac), fir(rellena(aq, l), c, frac)};
endfunction
