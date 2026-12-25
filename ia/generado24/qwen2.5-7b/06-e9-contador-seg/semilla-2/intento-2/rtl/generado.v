module contador_seg #(parameter W=32, parameter L=16) (input clk, input rst, output reg [W-1:0] alto);
    reg [L-1:0] bajo;
    reg [W-L-1:0] alto_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            bajo <= 0;
            alto_reg <= 0;
        end else begin
            if (bajo == 2**L - 2) begin
                bajo <= 0;
                alto_reg <= alto_reg + 1;
            end else if (bajo == 0) begin
                bajo <= 2**L - 1;
            end else begin
                bajo <= bajo + 1;
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            alto <= 0;
        end else begin
            alto <= alto_reg[W-1:W-L];
        end
    end
endmodule
