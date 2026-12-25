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

    // Ajusta el tamaño de los acumuladores según la ecuación del acumulador del capítulo.
    wire [W+3:0] a1_reg [0:N0-1];
    reg [N1*(W+3)-1:0] a1;
    genvar i, j;

    // Genera el vector a1
    generate
        for (i = 0; i < N1; i = i + 1) begin : a1_gen
            always @(posedge clk or posedge rst) begin
                if (rst)
                    for (j = 0; j < N0; j = j + 1)
                        a1_reg[j] <= 4'b0;
                else if (x_valido)
                    for (j = 0; j < N0; j = j + 1)
                        a1_reg[j] <= x[j*5 +: 5] * W1[i*N0 + j];
            end
            assign a1[i*N0 +: N0*(W+3)] = {a1_reg};
        end
    endgenerate

    // Ajusta el tamaño de los registros h y z.
    reg [N1*(W+3)-1:0] h;
    wire [N2*(W+3)-1:0] z_acc;

    // Genera el vector h
    generate
        for (i = 0; i < N2; i = i + 1) begin : h_gen
            always @(posedge clk or posedge rst) begin
                if (rst)
                    a1_reg <= {N0{4'b0}};
                else if (x_valido)
                    for (j = 0; j < N1; j = j + 1)
                        h[j*N1 +: W+3] <= a1[j*N0 + i*(W+3) +: W+3];
            end
        end
    endgenerate

    // Genera el vector z
    generate
        for (i = 0; i < N2; i = i + 1) begin : z_gen
            reg [W+3:0] z_reg;
            always @(posedge clk or posedge rst) begin
                if (rst)
                    z_reg <= 4'b0;
                else if (x_valido)
                    for (j = 0; j < N1; j = j + 1)
                        z_reg <= z_reg + h[j*N1 + i*(W+3) +: W+3];
            end
            assign z[i*BZ +: BZ] = {z_reg};
        end
    endgenerate

    // Logica para x_listo y z_valido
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
