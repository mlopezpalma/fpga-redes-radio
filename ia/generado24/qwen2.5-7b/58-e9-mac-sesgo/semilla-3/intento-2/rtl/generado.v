module mac_sesgo #(parameter NLOG=10, parameter G=7, parameter WA=17+NLOG) (input clk, rst, val, primero, ultimo, a, w1, w2, sesgo1, sesgo2, desp[4:0], relu, output y1, y2, acc1, acc2, val_sal);
    reg [8:0] a_reg;
    reg signed [7:0] w1_reg, w2_reg;
    reg signed [WA-1:0] sesgo1_reg, sesgo2_reg;
    reg [4:0] desp_reg;
    reg relu_reg;
    reg signed [7:0] y1_out, y2_out;
    reg signed [WA-1:0] acc1_out, acc2_out;
    wire [35:0] k;
    wire signed [8:0] p;
    wire [WA-1:0] s1, s2;

    assign k = (w1_reg << 18) + w2_reg;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            a_reg <= 9'b0;
            w1_reg <= 8'd0;
            w2_reg <= 8'd0;
            sesgo1_reg <= {WA{1'b0}};
            sesgo2_reg <= {WA{1'b0}};
            desp_reg <= 5'd0;
            relu_reg <= 1'b0;
            acc1_out <= 0;
            acc2_out <= 0;
        end else if (val) begin
            a_reg <= a;
            w1_reg <= w1;
            w2_reg <= w2;
            sesgo1_reg <= {WA{1'b0}};
            sesgo2_reg <= {WA{1'b0}};
            desp_reg <= desp[4:0];
            relu_reg <= relu;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst || !val) begin
            acc1_out <= 0;
            acc2_out <= 0;
        end else if (primero) begin
            assign s1 = {acc1_out, 1'b0};
            assign s2 = {acc2_out, 1'b0};
            reg [35:0] P;
            for (integer i = 0; i < G; i = i + 1) begin
                if (i < a_reg[7:0]) begin
                    P <= k + s1 + s2;
                    acc1_out <= {acc1_out, 1'b0};
                    acc2_out <= {acc2_out, 1'b0};
                end else begin
                    P <= k + s1 + s2 - (s1 >> 18) - (s2 >> 18);
                    acc1_out <= {acc1_out[WA-1:1], 1'b0};
                    acc2_out <= {acc2_out[WA-1:1], 1'b0};
                end
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst || !val) begin
            y1_out <= 8'd0;
            y2_out <= 8'd0;
        end else if (ultimo && desp_reg != 5'd0) begin
            reg [WA-1:0] acc;
            acc = {acc1_out, 1'b0} + sesgo1_reg + {acc2_out, 1'b0} + sesgo2_reg;
            y1_out <= requant(acc >> desp_reg, relu_reg);
            y2_out <= requant(acc >> desp_reg, relu_reg);
        end
    end

    assign val_sal = ultimo;

    function [7:0] requant(input signed [WA-1:0] acc, input reg relu);
        if (relu) begin
            return max(floor((acc + 2**(desp_reg - 1)) / 2**desp_reg), 0);
        end else begin
            return floor((acc + 2**(desp_reg - 1)) / 2**desp_reg);
        end
    endfunction

endmodule
