module carga_dsp(
    input clk,
    input rst,
    output reg signed [15:0] firma,
    output reg fin
);

parameter K = 4;
parameter W = 16;
parameter POLY = 16'hB400;
parameter CICLOS = 300;

reg [31:0] a [K-1:0];
reg [W-1:0] l [K-1:0];

reg signed [15:0] x [K-1:0]; // Crear una variable de registro para almacenar la salida

always @(posedge clk)
    if (rst)
        begin
            for (int i = 0; i < K; i++)
                a[i] <= 0;
            fin <= 0;
        end
    else
        begin
            for (int i = 0; i < K; i++)
                begin
                    l[i] <= ((l[i] >> 1) ^ POLY) << W;
                    a[i] <= a[i] + l[i] * l[(i+1)%K];
                    x[i] <= x[(i-1)%K] ^ (a[i] >> W);
                end
            if (CICLOS != 0 && a[0][31:16] == CICLOS)
                fin <= 1;
        end

always @(posedge clk)
    begin
        if (rst || fin)
            firma <= 0;
        else
            firma <= x[0];
    end

endmodule
