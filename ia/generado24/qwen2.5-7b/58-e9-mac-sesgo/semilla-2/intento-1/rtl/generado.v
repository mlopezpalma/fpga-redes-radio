module mac_sesgo #(parameter NLOG=10, parameter G=7, parameter WA=17+NLOG) (input clk, rst, val, primero, ultimo, a, w1, w2, sesgo1, sesgo2, desp, relu, output y1, y2, acc1, acc2, val_sal);
    reg [7:0] a_reg;
    reg [35:0] k;
    wire [35:0] p;
    reg [WA-1:0] acc1, acc2;
    reg [7:0] y1, y2;
    reg [WA-1:0] sesgo1_reg, sesgo2_reg;
    reg val_sal_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            a_reg <= 8'b0;
            k <= 36'b0;
            p <= 36'b0;
            acc1 <= {WA{1'b0}};
            acc2 <= {WA{1'b0}};
            sesgo1_reg <= {WA{1'b0}};
            sesgo2_reg <= {WA{1'b0}};
            val_sal_reg <= 1'b0;
        end else if (val) begin
            a_reg <= a;
            k <= w1 << 18 + w2;
            p <= k * a_reg;
            acc1 <= acc1 + p[35:18];
            acc2 <= acc2 + p[17:0];
            sesgo1_reg <= sesgo1;
            sesgo2_reg <= sesgo2;
            if (primero) begin
                val_sal_reg <= 1'b1;
            end else if (ultimo) begin
                y1 <= {8{1'b0}} + sign_ext(sesgo1_reg + acc1 >> desp);
                y2 <= {8{1'b0}} + sign_ext(sesgo2_reg + acc2 >> desp);
                val_sal_reg <= 1'b0;
            end else if (acc1[WA-1] ^ acc2[WA-1]) begin
                // No change in sign, no need to update
            end else begin
                y1 <= {8{1'b0}} + sign_ext(sesgo1_reg + acc1 >> desp);
                y2 <= {8{1'b0}} + sign_ext(sesgo2_reg + acc2 >> desp);
            end
        end
    end

    function [7:0] sign_ext;
        input [WA-1:0] in;
        if (in[WA-1]) begin
            sign_ext = 8'b1111_1111;
        end else begin
            sign_ext = 8'b0000_0000;
        end
    endfunction

endmodule
