module divisor #(parameter WX=24, parameter WN=15) (input clk, rst, inicio, input [WX-1:0] x, input [WN-1:0] n, output reg listo, output reg [WX-1:0] q);
    reg [WX+WN-2:0] resta;
    reg [WX-1:0] q_reg;
    reg [WN-1:0] n_reg;
    reg [WX+WN-2:0] shift_x;
    reg inicio_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q_reg <= '0;
            n_reg <= '0;
            resta <= '0;
            shift_x <= '0;
            listo <= 1'b0;
            inicio_reg <= 1'b0;
        end else if (inicio) begin
            q_reg <= '0;
            n_reg <= n;
            resta <= {WX{1'b0}}, x;
            shift_x <= x << WX;
            listo <= 1'b0;
            inicio_reg <= 1'b1;
        end else if (inicio_reg && resta[WN-2:0] != '0) begin
            q_reg <= {q_reg[WX-2:0], 1'b0};
            resta <= resta - n_reg;
            shift_x <= shift_x >> 1;
            listo <= 1'b0;
        end else if (resta[WN-2:0] == '0) begin
            q_reg <= {q_reg[WX-2:0], 1'b1};
            listo <= 1'b1;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst || inicio) begin
            q <= '0;
        end else if (listo) begin
            q <= q_reg;
        end
    end
endmodule
