module corrector (
    input wire clk,
    input wire rst,
    input wire [111:0] msg,
    input wire [112:0] largo,
    input wire [23:0] sindrome,
    output reg [111:0] msg_c,
    output reg ok,
    output reg corregido,
    output reg val_c
);
    parameter G = 3487696; // CRC-24 de Mode S, polinomio G = 0x1FFF409 en decimal

    reg [111:0] msg_reg;
    reg [23:0] sindrome_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            msg_c <= 12'bz;
            ok <= 1'b0;
            corregido <= 1'b0;
            val_c <= 1'b0;
            msg_reg <= 112'b0;
            sindrome_reg <= 24'b0;
        end else begin
            msg_reg <= msg;
            sindrome_reg <= sindrome;
        end
    end

    reg [111:0] mask;

    always @(*) begin
        ok = (sindrome_reg == 24'h0) || (~|mask);
        val_c = ~|mask;
        if ((sindrome_reg != 24'h0) && (~|mask)) begin
            msg_c = msg_reg ^ mask;
            corregido = 1'b1;
        end else begin
            msg_c = msg_reg;
            corregido = 1'b0;
        end
    end

    generate
        genvar i;
        for (i = 0; i < 112; i = i + 1) begin : sindromes
            always @(*) begin
                if ((largo == 56) && (i >= 56))
                    mask[i] = 1'b0;
                else
                    mask[i] = sindrome_reg == sindromes(i);
            end
        end
    endgenerate
endmodule
