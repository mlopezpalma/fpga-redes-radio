module carga #(parameter K = 4,
                parameter W = 16,
                parameter POLY = 16'hB400,
                parameter CICLOS = 300)
(
    input  wire rst,
    output reg [31:0] cuenta,
    output reg [W-1:0] x
);

reg [W-1:0] a[K-1:0];
reg [W-1:0] l[K-1:0];

always @(posedge rst or posedge clk)
begin
    if (rst)
        begin
            cuenta <= 0;
            a <= {K{1'b0}};
            x <= 0;
        end
    else
        begin
            // Contador de ciclos
            cuenta <= cuenta + 1;

            // LFSR Galois
            for (int i = K-1; i >= 0; i--)
                begin
                    l[i] <= a[i];
                    a[i] <= {a[i][W-2:0], 1'b0};
                    if (l[i] == POLY)
                        a[i] <= a[i] ^ POLY;
                end

            // Combinación de LFSR
            x <= {K{1'b0}};
            for (int i = K-1; i >= 0; i--)
                begin
                    if (i > 0)
                        x[K-1-i] <= x[K-1-i] ^ a[i];
                    else
                        x[0] <= a[i];
                end

            // Salidas
            assign firma = x[K-1];
            assign fin = (CICLOS != 0) && (cuenta == CICLOS);
        end
end

// Generador de LFSR Galois
generate
    for (genvar i = 0; i < K; i++)
        begin : lfsr_galois
            reg [W-1:0] semilla;
            assign semilla = a[i] + {K{i==0 ? 1'b0 : a[(i+1)%K]}};
            assign l[i] = (semilla == POLY) ? 1'b1 : 1'b0;
        end
endgenerate

endmodule
