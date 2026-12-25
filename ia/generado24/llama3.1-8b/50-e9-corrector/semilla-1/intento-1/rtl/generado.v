// Módulo corrector
module corrector(
    input clk,
    input rst,
    input [111:0] msg,
    input [1:0] largo,
    input [23:0] sindrome,
    output reg [111:0] msg_c,
    output reg ok,
    output reg corregido,
    output reg val_c
);

// Constante del polinomio G
localparam G = 24'h1FFF409;

// Tabla de síndromes para un error en una sola posición
wire [112:0] tabla_sindrome[111:0];

initial begin
    for (int i = 0; i < 112; i++) begin
        tabla_sindrome[i] = {1'b1, msg[i]};
        for (int j = 0; j < 24; j++) begin
            if (tabla_sindrome[i][j+1]) begin
                tabla_sindrome[i] = tabla_sindrome[i] ^ G;
            end
        end
    end
end

// Síncrono combinacional para calcular el síndrome de un error en una sola posición
wire [23:0] sindrome_bit;

always_comb begin
    for (int i = 0; i < 112; i++) begin
        if (largo == 2'b01) begin
            sindrome_bit = tabla_sindrome[i + 56];
        end else begin
            sindrome_bit = tabla_sindrome[i];
        end
    end
end

// Síncrono combinacional para calcular la máscara de corrección
wire [111:0] mascara;

always_comb begin
    for (int i = 0; i < 112; i++) begin
        if (sindrome == tabla_sindrome[i]) begin
            mascara |= 1 << (111 - i);
        end
    end
end

// Registros para almacenar los resultados finales
reg [111:0] msg_c_reg;
reg ok_reg;
reg corregido_reg;
reg val_c_reg;

// Síncrono combinacional para calcular los resultados finales
always_comb begin
    msg_c = msg ^ mascara;
    ok = (sindrome == 24'h000000) || (mascara != 0);
    corregido = mascara != 0;
end

// Registros con latencia de 2 ciclos
always @(posedge clk) begin
    if (rst) begin
        msg_c_reg <= {112{1'b0}};
        ok_reg <= 1'b0;
        corregido_reg <= 1'b0;
        val_c_reg <= 1'b0;
    end else begin
        msg_c_reg <= msg_c;
        ok_reg <= ok;
        corregido_reg <= corregido;
        val_c_reg <= msg[112];
    end
end

// Salidas registradas con latencia de 2 ciclos
assign msg_c = msg_c_reg;
assign ok = ok_reg;
assign corregido = corregido_reg;
assign val_c = val_c_reg;

endmodule
