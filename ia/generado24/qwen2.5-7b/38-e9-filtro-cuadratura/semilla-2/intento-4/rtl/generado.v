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

    // Filtros for A and B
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

            // Filter for A
            reg cur_a, cnt_a;
            cur_a = fa; cnt_a = na_a;
            if (pa == cur_a) begin
                cnt_a <= 0;
            end else if (cnt_a == K - 1) begin
                cur_a <= pa;
                cnt_a <= 0;
            end else begin
                cnt_a <= cnt_a + 1;
            end
            na_a <= cnt_a;

            // Filter for B
            reg cur_b, cnt_b;
            cur_b = fb; cnt_b = nb_b;
            if (pb == cur_b) begin
                cnt_b <= 0;
            end else if (cnt_b == K - 1) begin
                cur_b <= pb;
                cnt_b <= 0;
            end else begin
                cnt_b <= cnt_b + 1;
            end
            nb_b <= cnt_b;

            // Position calculation
            if ((pa ^ pb)) begin
                pos <= {PW{!pa} ? -1 : PW{1'b1}};
            end else begin
                pos <= 0;
            end

            // Error detection
            err <= (pa & !pb) | (!pa & pb);
        end
    end
endmodule
