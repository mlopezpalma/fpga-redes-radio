module cuadratura_filtro #(
    parameter PW = 32,
    parameter K = 4
) (
    input wire clk,
    input wire rst,
    input wire a,
    input wire b,
    output reg [PW-1:0] pos,
    output reg err
);
    // Synchronizers for inputs A and B
    reg sync_a, sync_b;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sync_a <= 1'b0;
            sync_b <= 1'b0;
        end else begin
            sync_a <= a;
            sync_b <= b;
        end
    end

    // State variables for the filter
    reg [2:0] sa, sb;
    reg [K-1:0] fa, fb, pa, pb, na, nb;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sa <= 3'b000;
            sb <= 3'b000;
            fa <= 1'b0;
            fb <= 1'b0;
            pa <= 1'b0;
            pb <= 1'b0;
            na <= 0;
            nb <= 0;
        end else begin
            // Synchronize inputs to the filter
            sa[2] <= sync_a;
            sa[1] <= sa[2];
            sa[0] <= sa[1];

            sb[2] <= sync_b;
            sb[1] <= sb[2];
            sb[0] <= sb[1];

            pa <= fa;
            pb <= fb;

            // Filter logic
            for (integer i = 0; i < K; i = i + 1) begin
                if (fa == sa[i]) na = 0;
                else if (na == K - 1) begin
                    fa = sa[i];
                    na = 0;
                end else na = na + 1;

                if (fb == sb[i]) nb = 0;
                else if (nb == K - 1) begin
                    fb = sb[i];
                    nb = 0;
                end else nb = nb + 1;
            end

            // Position update and error detection
            wire ca = fa ^ pa;
            wire cb = fb ^ pb;

            if (ca ^ cb)
                pos <= {PW{pos[PW-2:0]}} - pos[0] + (pa ^ fb);
            else if (ca & cb)
                err <= 1'b1;
        end
    end
endmodule
