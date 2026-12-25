module cuadratura_filtro #(parameter PW=32, parameter K=4) (input clk, rst, a, b, output reg [PW-1:0] pos, output reg err);
    // Synchronizers for A and B inputs
    reg sync_a, sync_b;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sync_a <= 0;
            sync_b <= 0;
        end else begin
            sync_a <= a;
            sync_b <= b;
        end
    end

    // Filter logic
    reg [2:0] sa, sb, fa, fb, pa, pb, na, nb;
    wire ca = (fa ^ pa) & ~((pa ^ fb) & (fb ^ pb));
    wire cb = (fb ^ pb) & ~((pb ^ fa) & (fa ^ pa));

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sa <= 3 * a;
            sb <= 3 * b;
            fa <= a;
            fb <= b;
            pa <= a;
            pb <= b;
            na <= 0;
            nb <= 0;
            pos <= 0;
            err <= 0;
        end else begin
            sa <= (sa << 1) | sync_a;
            sb <= (sb << 1) | sync_b;

            pa <= fa;
            pb <= fb;

            if (ca == 1'b1 && cb == 1'b1) begin
                pos <= {PW{1'b0}};
                err <= 1;
            end else if (na == K - 1 || nb == K - 1) begin
                na <= 0;
                nb <= 0;
                fa <= pa;
                fb <= pb;

                if (ca == 1'b1 && cb == 1'b0) begin
                    pos <= {PW{1'b0}};
                    err <= 0;
                end else if (ca == 1'b0 && cb == 1'b1) begin
                    pos <= {PW{1'b0}};
                    err <= 0;
                end else if (ca == 1'b1 && cb == 1'b0) begin
                    pos <= {{PW-1{1'b0}}, 1'b1};
                    err <= 0;
                end else if (ca == 1'b0 && cb == 1'b1) begin
                    pos <= {{PW-1{1'b0}}, 1'b0};
                    err <= 0;
                end else if (ca == 1'b1 && cb == 1'b1) begin
                    pos <= {PW{1'b0}};
                    err <= 1;
                end else if (ca == 1'b0 && cb == 1'b0) begin
                    na <= 0;
                    nb <= 0;
                end
            end else if (ca == 1'b1) begin
                na <= na + 1;
            end else if (cb == 1'b1) begin
                nb <= nb + 1;
            end
        end
    end

endmodule
