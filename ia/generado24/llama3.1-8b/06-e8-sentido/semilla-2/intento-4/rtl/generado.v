module barrido_sentido #(parameter N_LED = 6, DIV = 4, M = 3) (
    input clk,
    input rst,
    input boton,
    output reg [N_LED-1:0] led,
    output wire dir
);

reg [M-1:0] cr;
reg previo, pulso;
reg [DIV-1:0] cuenta;

reg s1_out, s2_out;  // señales de salida para sincronizar los cambios

wire s1, s2;
always @(posedge clk) begin
    s1 <= boton;
    s2 <= s1;
end

reg temp_dir; // Señal para almacenar el valor temporal del sentido

always @(posedge clk or posedge rst) begin
    if (rst) begin
        cr <= 0;
        previo <= 0;
        pulso <= 0;
        cuenta <= 0;
        led <= 1 << N_LED-1;
        temp_dir <= 0; // Inicializar la señal temporal de sentido a cero
    end else begin
        // sincronizador y antirrebote
        if (s2_out == previo) cr <= 0;
        else if (cr == (1 << M) - 1) begin
            previo <= s2_out;
            cr <= 0;
        end else cr <= cr + 1;
        
        pulso <= (previo && ~previo);
        
        // divisor
        if (cuenta == DIV-1) begin
            cuenta <= 0;
            led <= 1 << N_LED-1;
        end
        
        // barrido
        if (pulso) temp_dir <= ~temp_dir ^ 1; // Invertir el sentido temporal cuando se detecta una pulsación
        else if (cuenta == 0) begin
            alto <= (led >> (N_LED-1)) & 1;
            if (!temp_dir && alto)
                led <= (led >> 1);
            else if (temp_dir && (led & 1))
                led <= (led << 1);
            else if (!temp_dir)
                led <= (led << 1) & ((1 << N_LED)-1);
            else
                led <= (led >> 1);
        end
        
        // Actualizar la señal de salida para el sentido
        dir <= temp_dir;
    end
end

reg [N_LED-1:0] alto;
always @(posedge clk or posedge rst) begin
    if (rst) alto <= 0;
    else if (!temp_dir && (led >> (N_LED-1)) & 1)
        alto <= led >> 1;
    else if (temp_dir && (led & 1))
        alto <= (led << 1);
end

always @(posedge clk or posedge rst) begin
    s1_out <= s1;
    s2_out <= s2;
    temp_dir <= temp_dir; // Agregar asignación para la señal temporal de sentido
end

endmodule
