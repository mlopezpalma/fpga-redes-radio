module corrector(
    input clk,
    input rst,
    input [111:0] msg,
    input [1:0] largo,
    input [23:0] sindrome,
    input val,
    output reg [111:0] msg_c,
    output reg ok,
    output reg corregido,
    output reg val_c
);

// Constante del polinomio G
localparam G = 25'h1FFF409;

// Tabla de síndromes para un error en cada bit
wire [23:0] tabla [111:0];

// Síndrome de un error en el bit k (0 = el primero que llega) de un mensaje de 112 bits
function [23:0] sindrome_bit;
    input [1:0] largo;
    input [1:0] k;

    if (largo == 2)
        return {msg[111-k], msg[110-k], msg[109-k], msg[108-k],
                msg[107-k], msg[106-k], msg[105-k], msg[104-k],
                msg[103-k], msg[102-k], msg[101-k], msg[100-k],
                msg[99-k],  msg[98-k],  msg[97-k],  msg[96-k],
                msg[95-k],  msg[94-k],  msg[93-k],  msg[92-k],
                msg[91-k],  msg[90-k],  msg[89-k],  msg[88-k],
                msg[87-k],  msg[86-k],  msg[85-k],  msg[84-k],
                msg[83-k],  msg[82-k],  msg[81-k],  msg[80-k],
                msg[79-k],  msg[78-k],  msg[77-k],  msg[76-k],
                msg[75-k],  msg[74-k],  msg[73-k],  msg[72-k],
                msg[71-k],  msg[70-k],  msg[69-k],  msg[68-k],
                msg[67-k],  msg[66-k],  msg[65-k],  msg[64-k],
                msg[63-k],  msg[62-k],  msg[61-k],  msg[60-k],
                msg[59-k],  msg[58-k],  msg[57-k],  msg[56-k],
                msg[55-k],  msg[54-k],  msg[53-k],  msg[52-k],
                msg[51-k],  msg[50-k],  msg[49-k],  msg[48-k],
                msg[47-k],  msg[46-k],  msg[45-k],  msg[44-k],
                msg[43-k],  msg[42-k],  msg[41-k],  msg[40-k],
                msg[39-k],  msg[38-k],  msg[37-k],  msg[36-k],
                msg[35-k],  msg[34-k],  msg[33-k],  msg[32-k],
                msg[31-k],  msg[30-k],  msg[29-k],  msg[28-k],
                msg[27-k],  msg[26-k],  msg[25-k],  msg[24-k]};
    else
        return {msg[111-k], msg[110-k], msg[109-k], msg[108-k],
                msg[107-k], msg[106-k], msg[105-k], msg[104-k],
                msg[103-k], msg[102-k], msg[101-k], msg[100-k],
                msg[99-k],  msg[98-k],  msg[97-k],  msg[96-k],
                msg[95-k],  msg[94-k],  msg[93-k],  msg[92-k],
                msg[91-k],  msg[90-k],  msg[89-k],  msg[88-k],
                msg[87-k],  msg[86-k],  msg[85-k],  msg[84-k],
                msg[83-k],  msg[82-k],  msg[81-k],  msg[80-k],
                msg[79-k],  msg[78-k],  msg[77-k], msg[76-k],
                msg[75-k],  msg[74-k],  msg[73-k],  msg[72-k],
                msg[71-k],  msg[70-k],  msg[69-k],  msg[68-k],
                msg[67-k],  msg[66-k],  msg[65-k],  msg[64-k],
                msg[63-k],  msg[62-k],  msg[61-k],  msg[60-k],
                msg[59-k],  msg[58-k],  msg[57-k]};
endfunction

// Generación de la tabla de síndromes
reg [23:0] tabla_reg [111:0];

always @(posedge clk) begin
    if (rst)
        for (int i = 0; i < 112; i++) begin
            tabla_reg[i] <= 24'd0;
        end
    else begin
        // Calculo de la mascara para el bit a cambiar
        for (int i = 0; i < 112; i++) begin
            if (sindrome == tabla_reg[i]) begin
                tabla_reg[i] <= sindrome_bit(largo, i);
            end
        end

        // Cambio del mensaje según la mascara
        reg [111:0] mascara_reg;
        for (int i = 0; i < 112; i++) begin
            if (sindrome == tabla_reg[i]) begin
                mascara_reg |= 1 << (111 - i);
            end
        end
        msg_c <= msg ^ mascara_reg;

        // Verificación de si el síndrome es cero o se ha cambiado un bit
        ok_temp <= (sindrome == 0 || mascara_reg != 0);
        corregido_temp <= mascara_reg != 0;
    end

    // Retardo del resultado final
    if (!rst) begin
        for (int i = 0; i < 112; i++) begin
            tabla_reg[i] <= tabla[i];
        end
        ok <= ok_temp;
        corregido <= corregido_temp;
    end
end

// Asignación de la salida valor
assign val_c = val;

endmodule
