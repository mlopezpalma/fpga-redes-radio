module mac_sesgo #(parameter NLOG=10, parameter G=7, parameter WA=17+NLOG) (input clk, rst, val, primero, ultimo, a, w1, w2, sesgo1, sesgo2, desp, relu, output y1, y2, acc1, acc2, val_sal);
    reg [WA-1:0] acc1_reg, acc2_reg;
    reg [7:0] y1_reg, y2_reg;
    reg [35:0] k_reg;
    wire [35:0] p;
    reg [WA-1:0] sesgo1_reg, sesgo2_reg;
    reg val_sal_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            acc1_reg <= {WA{1'b0}};
            acc2_reg <= {WA{1'b0}};
            y1_reg <= 8'b0;
            y2_reg <= 8'b0;
            sesgo1_reg <= {WA{1'b0}};
            sesgo2_reg <= {WA{1'b0}};
            val_sal_reg <= 1'b0;
        end else if (val) begin
            k_reg <= w1 << 18 + w2;
            p <= k_reg * a;
            acc1_reg <= acc1_reg + p[35:18];
            acc2_reg <= acc2_reg + p[17:0];
            sesgo1_reg <= sesgo1;
            sesgo2_reg <= sesgo2;
            if (primero) begin
                val_sal_reg <= 1'b1;
            end else if (ultimo) begin
                y1_reg <= {8{1'b0}} + sign_ext(sesgo1_reg + acc1_reg >> desp);
                y2_reg <= {8{1'b0}} + sign_ext(sesgo2_reg + acc2_reg >> desp);
                val_sal_reg <= 1'b0;
            end else if (acc1_reg[WA-1] ^ acc2_reg[WA-1]) begin
                // No change in sign, no need to update
            end else begin
                y1_reg <= {8{1'b0}} + sign_ext(sesgo1_reg + acc1_reg >> desp);
                y2_reg <= {8{1'b0}} + sign_ext(sesgo2_reg + acc2_reg >> desp);
            end
        end
    end

    function [7:0] sign_ext;
        input [WA-1:0] in;
        if (in[WA-1]) begin
            return 8'hFF;
        end else begin
            return 8'h00;
        end
    endfunction

endmodule
