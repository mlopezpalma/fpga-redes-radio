module booth #(parameter W = 16) (
    input   clk,
    input   rst_n, // activo bajo
    input   inicio,
    input   [W - 1:0] a, b, // signo
    output reg [2 * W - 1:0] p, // signo
    output reg listo,
    output wire rst // señal de reset (activo alto)
);

reg [W - 1:0] acumulador;
reg [(W / 2) - 1:0] contador;

always @(posedge clk)
begin
    if (~rst_n)
        begin
            acumulador <= 'b0;
            contador <= 'b0;
            listo <= 0;
        end
    else if (inicio == 1)
        begin
            acumulador <= a;
            contador <= 0;
            listo <= 0;
        end
    else if (contador < W / 2 - 1) // procesa un dígito de Booth por ciclo
        begin
            // extrae el siguiente dígito del multiplicador
            reg [2:0] d = b >> (2 * (W / 2 - contador - 2));
            reg [1:0] t = {d[1:0], 1'b0};

            case ({t, d[2]})
                3'b000: acumulador <= acumulador + a << 2;
                3'b001: acumulador <= acumulador - a << 2;
                3'b010: acumulador <= acumulador + 2 * a << 2;
                3'b011: acumulador <= acumulador - 2 * a << 2;
            endcase

            contador <= contador + 1;
        end
    else if (contador == W / 2 - 1) // pone p y un ciclo de listo
        begin
            p <= {acumulador, acumulador};
            listo <= 1;
        end
end

assign rst = ~rst_n; // señal de reset activa alto

endmodule
