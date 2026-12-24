module mlp #(
    parameter N0 = 784,
    parameter N1 = 32,
    parameter N2 = 10,
    parameter P = 8,
    parameter WA = 32
)(
    input wire clk, reset, listo,
    input wire [98*64-1:0] img,
    input wire ent_val,
    output reg [N1-1:0] out1,
    output reg [N2-1:0] out2
);
    localparam S1 = 8;
    reg [P-1:0][WA-1:0] w1[P*N1-1:0];
    reg [P-1:0] acc1[P-1:0];
    reg [N1-1:0] act1[N1-1:0];
    reg [P-1:0] bias1[P-1:0];

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            out1 <= 0;
            out2 <= 0;
            for (int i = 0; i < P*N1; i++) w1[i] <= 0;
            for (int i = 0; i < P; i++) acc1[i] <= 0;
            for (int i = 0; i < N1; i++) act1[i] <= 0;
            for (int i = 0; i < P; i++) bias1[i] <= 2**(S1-1);
        end else if (listo && ent_val) begin
            // Capa 1: Multiplicación de píxeles y pesos, acumulación y activación
            for (genvar k = 0; k < N0/P; k++) begin : layer1
                for (genvar l = 0; l < P; l++) begin
                    acc1[l] <= acc1[l] + img[k*P+l]*w1[k*N1+l];
                end
                act1 <= {N1{bias1}};
                for (genvar m = 0; m < N1; m++) begin : activation1
                    if (act1[m] > 255) act1[m] <= 255;
                    else if (act1[m] < 0) act1[m] <= 0;
                end
            end

            // Capa 2: Multiplicación de activaciones y pesos, argmax
            for (genvar n = 0; n < N1/P; n++) begin : layer2
                for (genvar o = 0; o < P; o++) begin
                    out1[n*P+o] <= act1[n*N1+o]*w1[N1*(N0/P)+n*P+o];
                end
            end

            // Argmax en la segunda capa
            for (genvar p = 0; p < N2; p++) begin : argmax
                if (act1[p] > out2) out2 <= act1[p];
            end
        end
    end
endmodule
