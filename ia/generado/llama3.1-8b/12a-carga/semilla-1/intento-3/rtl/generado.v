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

always @(posedge clk)
begin
    if (rst)
        begin
            cuenta <= 0;
            for (int i = K-1; i >= 0; i--)
                begin
                    a[i] <= {W{1'b0}};
                    l[i] <= 0;
                end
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
            x <= 0;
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
            if (i == 0)
                semilla <= a[i];
            else
                semilla <= a[i] + {K{a[(i+1)%K]}};
            if (semilla == POLY)
                l[i] <= 1'b1;
            else
                l[i] <= 0;
        end
endgenerate

reg clk;

initial
begin
    // Inicialización de la señal de reloj
    clk <= 1'b0;
    forever
    begin
        #10; // Periodo de la señal de reloj (en ns)
        clk <= ~clk;
    end
end

always @(posedge clk or posedge rst)
begin
    if (rst)
        begin
            cuenta <= 0;
            for (int i = K-1; i >= 0; i--)
                begin
                    a[i] <= {W{1'b0}};
                    l[i] <= 0;
                end
            x <= 0;
        end
end

endmodule
