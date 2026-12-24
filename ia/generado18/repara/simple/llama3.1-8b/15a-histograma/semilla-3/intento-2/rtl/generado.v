module histograma #(
    parameter B = 10,
    parameter W = 18
) (
    input  wire clk,
    input  wire rst, // síncrono, activo alto
    input  wire val, // lectura síncrona, suma y escritura en el ciclo siguiente
    input  wire [B-1:0] dato, // muestra por ciclo (lectura síncrona)
    input  wire lee, // lectura síncrona, da la cuenta de dir dos ciclos después con val_cuenta
    input  wire [B-1:0] dir, // dirección de la casilla que se suma o consulta
    output reg [W-1:0] cuenta,
    output reg val_cuenta, // da la cuenta de dir dos ciclos después
    output reg listo // sube tras borrar las 2^B casillas y cuando se está sumando una muestra en una casilla
);

// RAM de 2^B x W con puertos de lectura síncrona y escritura (BRAM)
reg [W-1:0] ram [1 << B]; // registro de la RAM

always @(posedge clk) begin
    if (rst) begin
        for (int i = 0; i < 1 << B; i++) begin
            ram[i] <= 0;
        end
        listo <= 0;
    end else if ((val && ~listo) || (~val && listo)) begin // suma una muestra en la casilla o lectura síncrona
        ram[dir] <= dato + 1;
        listo <= 0;
    end
end

reg [W-1:0] cuenta_reg;

always @(posedge clk) begin
    if (rst) begin
        cuenta_reg <= 0;
    end else if ((val && ~listo) || (~val && listo)) begin // suma una muestra en la casilla o lectura síncrona
        cuenta_reg <= ram[dir];
    end
end

always @(posedge clk) begin
    if (rst) begin
        val_cuenta <= 0;
    end else if (~val && ~listo) begin // lectura síncrona, da la cuenta de dir dos ciclos después con val_cuenta
        val_cuenta <= ram[dir];
    end
end

// registro de anticipación para cuando la muestra siguiente cae en la casilla que se está escribiendo
reg [W-1:0] a1, v1, r1;
always @(posedge clk) begin
    if (rst) begin
        a1 <= 0;
        v1 <= 0;
        r1 <= 0;
    end else if (~val && ~listo) begin // lectura síncrona
        a1 <= dato;
        v1 <= val;
        r1 <= lee;
    end else if ((val && ~listo) || (~val && listo)) begin // suma una muestra en la casilla o lectura síncrona
        a1 <= dir;
        v1 <= 0;
        r1 <= 0;
    end
end

always @(posedge clk) begin
    if (rst) begin
        cuenta <= 0;
    end else if ((val && ~listo) || (~val && listo)) begin // suma una muestra en la casilla o lectura síncrona
        cuenta <= a1 == 0 ? 0 : cuenta_reg;
    end
end

always @(posedge clk) begin
    if (rst) begin
        for (int i = 0; i < 1 << B; i++) begin
            ram[i] <= 0;
        end
    end
end

endmodule
