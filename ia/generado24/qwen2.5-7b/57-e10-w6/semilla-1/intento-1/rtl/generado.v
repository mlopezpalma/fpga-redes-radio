module mlp_hls4ml #(
    parameter BZ = 17,
    parameter W = 6
) (
    input clk,
    input rst,
    input [319:0] x,
    input x_valido,
    output x_listo,
    output [BZ*10-1:0] z,
    output z_valido
);
    localparam N0 = 64;
    localparam N1 = 16;
    localparam N2 = 10;
    localparam bits_a1 = W + 3;
    localparam bits_h = (bits_a1 - 3) + 5; // Ajustado para ReLU
    localparam bits_z = W + 3 + 4;        // Ajustado para el logit

    wire [N0*(W+3)-1:0] a1;
    wire [N1*(bits_h-3):0] h;
    wire [N2*(bits_z-3):0] z_acc;

    genvar i, j;
    generate
        for (i = 0; i < N1; i = i + 1) begin : a1_gen
            reg [W+3:0] a1_reg [0:N0-1];
            always @(posedge clk or posedge rst) begin
                if (rst)
                    a1_reg <= {N0{4'b0}};
                else if (x_valido)
                    for (j = 0; j < N0; j = j + 1)
                        a1_reg[j] <= x[j*5 +: 5] * W1[i*N0 + j];
            end
            assign a1[i*N0 +: N0*(W+3)] = {a1_reg};
        end
    endgenerate

    generate
        for (i = 0; i < N2; i = i + 1) begin : h_gen
            reg [bits_h-3:0] h_reg [0:N1-1];
            always @(posedge clk or posedge rst) begin
                if (rst)
                    h_reg <= {N1{4'b0}};
                else if (x_valido)
                    for (j = 0; j < N1; j = j + 1)
                        h_reg[j] <= a1[j*N0 + i*(W+3) +: bits_h];
            end
            assign h[i*N1 +: N1*(bits_h-3)] = {h_reg};
        end
    endgenerate

    generate
        for (i = 0; i < N2; i = i + 1) begin : z_gen
            reg [bits_z-3:0] z_reg;
            always @(posedge clk or posedge rst) begin
                if (rst)
                    z_reg <= 4'b0;
                else if (x_valido)
                    for (j = 0; j < N1; j = j + 1)
                        z_reg <= z_reg + h[j*N1 + i*(bits_h-3) +: bits_z];
            end
            assign z[i*BZ +: BZ] = {z_reg};
        end
    endgenerate

    always @(posedge clk or posedge rst) begin
        if (rst)
            x_listo <= 0;
        else if (x_valido)
            x_listo <= 1;
        else
            x_listo <= 0;
    end

    assign z_valido = x_valido;

endmodule
