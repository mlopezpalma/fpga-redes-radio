module carga #(
    parameter K = 4,
    parameter W = 16,
    parameter POLY = 16'hB400,
    parameter CICLOS = 300
) (
    input wire rst,
    input wire clk,
    output reg [W-1:0] x,
    output reg fin
);
    localparam T = K * (W + 1);
    reg [T-1:0] a;
    reg [CICLOS-1:0] cuenta;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x <= 0;
            fin <= 0;
            for (int i = 0; i < K; i = i + 1) begin
                a[(i * (W + 1)) +: W] <= 0;
                a[i * (W + 1)] <= 1'b1;
            end
        end else if (en) begin
            x <= a[K * W];
            fin <= (CICLOS != 0) && (cuenta == CICLOS);
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cuenta <= 0;
        end else if (en) begin
            if (cuenta < CICLOS - 1) begin
                cuenta <= cuenta + 1'b1;
            end
        end
    end

    generate
        for (genvar i = 0; i < K; i = i + 1) begin : gen_unidades
            reg [W-1:0] semilla;
            wire l;

            always @(posedge clk or posedge rst) begin
                if (rst) begin
                    a[i * (W + 1)] <= 1'b1;
                end else if (i < K - 1 && en) begin
                    semilla <= a[(i+1) * (W + 1)];
                    l <= semilla[W-1];
                    for (int j = W-2; j >= 0; j = j - 1) begin
                        semilla[j] <= semilla[j+1];
                    end
                    if (semilla[0]) begin
                        for (int j = 0; j < W; j = j + 1) begin
                            semilla[j] <= semilla[j] ^ POLY[j];
                        end
                    end
                    a[i * (W + 1)] <= semilla[W-1];
                end
            end

            always @(posedge clk or posedge rst) begin
                if (rst) begin
                    a[(i+1) * (W + 1) +: W] <= 0;
                end else if (i < K - 1 && en) begin
                    a[(i+1) * (W + 1) +: W] <= semilla ^ a[i * (W + 1)];
                end
            end

            assign l = semilla[W-1];
        end
    endgenerate

    assign en = (CICLOS == 0) || (cuenta != CICLOS);
endmodule
