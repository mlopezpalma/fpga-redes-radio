module cic_poda (
    input clk,
    input rst,
    input signed [WIN-1:0] x,
    input x_val,
    output signed [WOUT-1:0] y,
    output reg y_val
);

parameter R = 16;
parameter N = 4;
parameter M = 1;
parameter WIN = 16;
parameter WOUT = 16;

// Parámetros de la poda de Hogenauer
parameter PODA = {1, 4, 7, 10, 11, 12, 13, 14, 16};

// Registros para almacenar los datos de entrada y salida
reg signed [WIN-1:0] x_reg;
reg signed [WOUT-1:0] y_reg;

// Registros para la poda de Hogenauer
reg signed [PODA[4]-1:0] p_int1, p_int2, p_int3, p_int4;
reg signed [PODA[4]-1:0] p_pein1, p_pein2, p_pein3, p_pein4;

// Compara el error con la salida exacta
wire error;

always @(posedge clk)
begin
    if (rst)
        begin
            x_reg <= 0;
            y_reg <= 0;
            p_int1 <= 0;
            p_int2 <= 0;
            p_int3 <= 0;
            p_int4 <= 0;
            p_pein1 <= 0;
            p_pein2 <= 0;
            p_pein3 <= 0;
            p_pein4 <= 0;
        end
    else
        begin
            x_reg <= x;
            y_reg <= 0;

            // Calcula la poda de Hogenauer en cada integrador y peine
            for (int i = 0; i < PODA[4]; i++)
                begin
                    if (PODA[i] >= 1 && PODA[i] <= 4)
                        p_int1[(PODA[i]-1):0] <= x_reg;
                    else if (PODA[i] >= 5 && PODA[i] <= 8)
                        p_int2[(PODA[i]-5):0] <= x_reg;
                    else if (PODA[i] >= 9 && PODA[i] <= 12)
                        p_int3[(PODA[i]-9):0] <= x_reg;
                    else if (PODA[i] == 13 || PODA[i] == 14)
                        p_int4[(PODA[i]-13):0] <= x_reg;

                    if (PODA[i] >= 1 && PODA[i] <= 4)
                        p_pein1[(PODA[i]-1):0] <= y_reg;
                    else if (PODA[i] >= 5 && PODA[i] <= 8)
                        p_pein2[(PODA[i]-5):0] <= y_reg;
                    else if (PODA[i] >= 9 && PODA[i] <= 12)
                        p_pein3[(PODA[i]-9):0] <= y_reg;
                end

            // Calcula la salida del CIC con poda
            y_reg = {p_int1, p_int2, p_int3, p_int4};
        end
end

// Calcula el error entre la salida exacta y la salida del CIC con poda
wire signed [WOUT-1:0] exacta;
assign exacta = $signed($bitstoreal(exacta(x_reg)));

error = (y_reg - exacta) > 1.5 * ($abs(exacta));

// Salida del módulo
assign y = y_reg;

endmodule

initial begin
    $monitor("clk: %0t, x: %h, y: %h, error: %b", $time, x, y, error);
end
