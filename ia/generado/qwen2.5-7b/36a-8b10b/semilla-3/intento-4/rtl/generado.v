module c8b10b (
    input clk,
    input rst,
    input [7:0] dato,
    output reg [9:0] cod,
    output reg cod_val,
    output reg cod_rd,
    input dec_ent_val,
    input [9:0] dec_ent,
    output reg dec_val,
    output reg [2:0] dec_dato,
    output reg dec_k,
    output reg err_cod,
    output reg err_disp
);
    localparam RD_MINUS = 1;
    localparam RD_PLUS = 0;

    reg [4:0] x;
    reg [7:5] y;
    reg k;
    reg [9:0] cod6, cod4;
    reg rd6, rd4;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cod_val <= 0;
            cod_rd <= RD_MINUS;
            dec_val <= 0;
            err_cod <= 0;
            err_disp <= 1;
        end else begin
            // Codificador
            x = dato[4:0];
            y = dato[7:5];

            k = (dec_ent_val && 
                 ((dec_ent == 28) || 
                  (y == 3'b000 && x == 23) || 
                  (y == 3'b000 && x == 27) || 
                  (y == 3'b000 && x == 29) || 
                  (y == 3'b000 && x == 30)));

            if (k) begin
                cod6 = 101111;
                rd6 = 1;
            end else if ((x == 7 && !k) || rd_rd(x)) begin
                cod6 = 110001 + x;
                rd6 = 1 - (110001 + x)[8];
            end else begin
                cod6 = 101111 - {x, 4'b0000};
                rd6 = !rd_rd(x);
            end

            if (k && y == 7) begin
                cod4 = 1011;
                dec_k <= k;
                err_cod <= 0;
                err_disp <= 0;
                dec_val <= 1;
                dec_dato <= cod6[9:6];
                cod_val <= 1;
                cod_rd <= rd6;
                cod <= {cod6, cod4};
            end else if (x == 7) begin
                cod4 = 0101 + y;
                if (rd6 && !{cod6[8], cod4[3:2], cod4[1]}) begin
                    dec_k <= k;
                    err_cod <= 0;
                    err_disp <= 0;
                    dec_val <= 1;
                    dec_dato <= cod6[9:6];
                    cod_val <= 1;
                    cod_rd <= rd6;
                    cod <= {cod6, cod4};
                end
            end else begin
                if (x == 28) begin
                    k = 1;
                    cod4 = 001111;
                    dec_k <= k;
                    err_cod <= 0;
                    err_disp <= 0;
                    dec_val <= 1;
                    dec_dato <= cod6[9:6];
                    cod_val <= 1;
                    cod_rd <= rd6;
                    cod <= {cod6, cod4};
                end else if (x == 7) begin
                    cod4 = 0101 + y;
                    dec_k <= k;
                    err_cod <= 0;
                    err_disp <= 0;
                    dec_val <= 1;
                    dec_dato <= cod6[9:6];
                    cod_val <= 1;
                    cod_rd <= rd6;
                    cod <= {cod6, cod4};
                end else begin
                    if (x == 17 || x == 18 || x == 20) begin
                        k = 0;
                        cod4 = 0111 + y;
                        dec_k <= k;
                        err_cod <= 0;
                        err_disp <= 0;
                        dec_val <= 1;
                        dec_dato <= cod6[9:6];
                        cod_val <= 1;
                        cod_rd <= rd6;
                        cod <= {cod6, cod4};
                    end else if (x == 11 || x == 13 || x == 14) begin
                        k = 0;
                        cod4 = 1010 + y;
                        dec_k <= k;
                        err_cod <= 0;
                        err_disp <= 0;
                        dec_val <= 1;
                        dec_dato <= cod6[9:6];
                        cod_val <= 1;
                        cod_rd <= rd6;
                        cod <= {cod6, cod4};
                    end else begin
                        k = 0;
                        if (rd6) begin
                            cod4 = 0111 + y;
                            dec_k <= k;
                            err_cod <= 0;
                            err_disp <= 0;
                            dec_val <= 1;
                            dec_dato <= cod6[9:6];
                            cod_val <= 1;
                            cod_rd <= rd6;
                            cod <= {cod6, cod4};
                        end else begin
                            cod4 = 0101 + y;
                            dec_k <= k;
                            err_cod <= 0;
                            err_disp <= 0;
                            dec_val <= 1;
                            dec_dato <= cod6[9:6];
                            cod_val <= 1;
                            cod_rd <= rd6;
                            cod <= {cod6, cod4};
                        end
                    end
                end
            end
        end
    end

    function bit rd_rd(input [4:0] x);
        if (x == 17 || x == 18 || x == 20) return RD_MINUS;
        else if (x == 11 || x == 13 || x == 14) return RD_PLUS;
        else return !rd6;
    endfunction
endmodule
