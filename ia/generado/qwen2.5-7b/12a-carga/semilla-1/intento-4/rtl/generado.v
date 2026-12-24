module carga#(parameter K=4, parameter W=16, localparam POLY=16'hB400, parameter CICLOS=300)(rst, clk, en, a, x, fin);
    input rst;
    input clk;
    output reg [W-1:0] en;
    output reg [W-1:0] a;
    output reg [W-1:0] x;
    output reg fin;

    wire [K-1:0][W-1:0] lfsr_out;
    reg [31:0] cuenta;

    always @(posedge clk or posedge rst) begin
        if (rst)
            en <= 0;
        else if ((cuenta == CICLOS) || (en && (cuenta != CICLOS)))
            en <= 0;
        else
            en <= 1;
        if (en && cuenta < CICLOS)
            cuenta <= cuenta + 1;
    end

    generate
        genvar i;
        for (i = 0; i < K; i = i + 1) begin : lfsr_gen
            reg [W-1:0] a_reg, x_reg;

            always @(posedge clk or posedge rst) begin
                if (rst)
                    {a_reg, x_reg} <= {i{1'b0}};
                else if (en && cuenta < CICLOS) begin
                    wire lfsr_in = (lfsr_out[i][W-2] ^ (lfsr_out[i][W-2] & POLY[W-1:1]));
                    a_reg <= {a_reg[3:0], 1'b0} + ({i{1'b0}} ^ lfsr_in);
                    x_reg <= i == 0 ? 0 : lfsr_out[i-1];
                end else
                    {a_reg, x_reg} <= {a_reg, x_reg};
            end

            assign a[i] = a_reg;
            assign x[i] = x_reg;

            always @(posedge clk or posedge rst) begin
                if (rst)
                    lfsr_out[i] <= 0;
                else if (en && cuenta < CICLOS) begin
                    wire lfsr_in = (lfsr_out[i][W-2] ^ (lfsr_out[i][W-2] & POLY[W-1:1]));
                    lfsr_out[i] <= {lfsr_out[i][0], lfsr_in};
                end else
                    lfsr_out[i] <= lfsr_out[i];
            end
        end
    endgenerate

    assign fin = (CICLOS != 0) && (cuenta == CICLOS);
endmodule
