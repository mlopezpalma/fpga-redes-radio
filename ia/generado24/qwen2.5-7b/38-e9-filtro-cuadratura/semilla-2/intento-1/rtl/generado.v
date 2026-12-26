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
    reg sa, sb;
    always @(posedge clk or posedge rst) begin
        if (rst)
            sa <= 3 * a;
        else
            sa <= ((sa << 1) | a) & 3;
    end

    always @(posedge clk or posedge rst) begin
        if (rst)
            sb <= 3 * b;
        else
            sb <= ((sb << 1) | b) & 3;
    end

    // Filtros para A y B
    reg fa, fb, pa, pb, na_a, na_b, nb_a, nb_b;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            fa <= a;
            fb <= b;
            pa <= a;
            pb <= b;
            na_a <= 0;
            na_b <= 0;
            nb_a <= 0;
            nb_b <= 0;
            pos <= 0;
            err <= 0;
        end else begin
            fa <= sa[1];
            fb <= sb[1];
            pa <= a;
            pb <= b;

            for (integer s = 0; s < 2; s = s + 1) begin : FILTER_LOOP
                reg cur, cnt;
                case (s)
                    0: begin cur = fa; cnt = na_a; end
                    1: begin cur = fb; cnt = nb_b; end
                endcase

                if (pa[s] == cur) begin
                    cnt <= 0;
                end else if (cnt == K - 1) begin
                    cur <= pa[s];
                    cnt <= 0;
                end else begin
                    cnt <= cnt + 1;
                end

                case (s)
                    0: na_a <= cnt;
                    1: nb_b <= cnt;
                endcase
            end : FILTER_LOOP

            if ((pa[0] ^ pa[1]) ^ (pb[0] ^ pb[1])) begin
                pos <= {PW{!pa[0]} ? -1 : PW{1'b1}};
            end else begin
                pos <= 0;
            end

            err <= (pa[0] & pa[1]) | (pb[0] & pb[1]);
        end
    end
endmodule
