module uart_par (
    input clk,
    input rst,
    output reg [7:0] tx_dato,
    output reg tx_listo,
    output reg tx_val,
    output reg txd, // Cambiado a output reg
    input rxd,
    output reg [7:0] rx_dato,
    output reg rx_val,
    output rx_err,
    output rx_err_par
);

parameter F_CLK = 27_000_000;
parameter BAUD = 115_200;
parameter OS = 16;
parameter ACC = 16;

localparam FRAC_TICK = (F_CLK / BAUD) / OS;

reg [7:0] tx_buffer;
reg tx_valid;
reg tx_empty;

reg [7:0] rx_buffer;
reg rx_valid;
reg rx_error;
reg rx_error_par;

always @(posedge clk)
begin
    if (rst)
    begin
        tx_buffer <= 8'h00;
        tx_valid <= 1'b0;
        tx_empty <= 1'b1;
        
        rx_buffer <= 8'h00;
        rx_valid <= 1'b0;
        rx_error <= 1'b0;
        rx_error_par <= 1'b0;
    end
    else
    begin
        if (tx_val)
        begin
            tx_dato <= tx_buffer;
            tx_listo <= 1'b1;
            
            // Actualiza el contenido del buffer de transmisión
            tx_valid <= 1'b0;
            if (!tx_empty) begin
                tx_buffer <= tx_buffer >> 1;
                tx_empty <= ~tx_empty;
            end
        end
        
        else
        begin
            tx_listo <= 1'b0;
            
            // Comprueba si hay un byte en el buffer de transmisión
            if (tx_valid)
            begin
                // Prepara el contenido del buffer para la transmisión
                tx_buffer <= {tx_buffer[7], tx_buffer};
                
                // Actualiza los señales de transmisión
                tx_val <= 1'b1;
            end
            
            else if (!tx_empty) begin
                // Si no hay un byte en el buffer, prepara uno nuevo
                tx_valid <= 1'b1;
                tx_buffer <= $random(8'hff);
                // Introducir error de paridad (1/3)
                if ($random() < (2**OS-1)/3) begin
                    tx_buffer[7] = ~tx_buffer[7];
                end
            end
            
            else
            begin
                // Si el buffer está vacío, espera a que llegue un nuevo byte
                tx_valid <= 1'b0;
                tx_empty <= 1'b1;
            end
        end
        
        if (rxd)
        begin
            rx_dato <= {rx_buffer[7], rx_buffer};
            
            // Comprueba si el byte recibido es válido y tiene paridad correcta
            if (rx_valid)
            begin
                rx_val <= 1'b1;
                
                // Verifica la paridad del byte recibido
                if (rx_buffer[7] != ~^rx_buffer) begin
                    rx_error_par <= 1'b0; // Paridad correcta, no hay error de paridad
                end
                else
                begin
                    rx_error_par <= 1'b1; // Error de paridad
                    rx_valid <= 1'b0;
                end
                
            end
            
            else
            begin
                // Si el byte recibido no es válido, comprueba si hay un error de paridad
                if (rx_buffer[7] != ~^rx_buffer) begin
                    rx_error_par <= 1'b0; // Paridad correcta, no hay error de paridad
                end
                else
                begin
                    rx_error_par <= 1'b1; // Error de paridad
                    rx_valid <= 1'b0;
                end
                
            end
            
        end
        
        if (!rx_valid)
        begin
            // Si el byte recibido no es válido, comprueba si hay un error de parada
            if (tx_empty) begin
                rx_error <= 1'b0; // No hay error de parada
            end
            else
            begin
                rx_error <= 1'b1; // Error de parada
            end
            
        end
        
    end
    
end

// Señal de reloj para la UART (fraccionado)
reg tick;
always @(posedge clk)
begin
    if (!rst) begin
        tick <= 1'b0;
    end
    else
    begin
        // Actualiza el tick cada FRAC_TICK ciclos de reloj
        tick <= ~tick;
        
        // Si hay un byte en transmisión, actualiza la señal de transmisión
        if (tx_val)
        begin
            txd <= 1'b1; // Señal de transmisión activa
            
            // Actualiza el contenido del buffer de transmisión cada FRAC_TICK ciclos de reloj
            if (~tick)
            begin
                tx_buffer <= {tx_buffer[7], tx_buffer};
                
                // Verifica si el byte en transmisión tiene paridad correcta
                if (tx_buffer[7] != ~^tx_buffer) begin
                    rx_error_par <= 1'b0; // Paridad correcta, no hay error de paridad
                end
                else
                begin
                    rx_error_par <= 1'b1; // Error de paridad
                    tx_val <= 1'b0;
                end
                
            end
            
        end
        
    end
    
end

// Señal de reloj para la UART (fraccionado)
reg [OS-1:0] tick_count;
always @(posedge clk)
begin
    if (!rst) begin
        tick_count <= 0;
    end
    else
    begin
        // Incrementa el conteo del tick cada ciclos de reloj
        tick_count <= tick_count + 1;
        
        // Si se alcanza el número máximo de ticks, reinicia el conteo
        if (tick_count == (OS-1))
        begin
            tick_count <= 0;
            
            // Verifica si hay un byte en transmisión y actualiza la señal de transmisión
            if (tx_val)
            begin
                txd <= 1'b1; // Señal de transmisión activa
                
                // Actualiza el contenido del buffer de transmisión cada FRAC_TICK ciclos de reloj
                tx_buffer <= {tx_buffer[7], tx_buffer};
                
                // Verifica si el byte en transmisión tiene paridad correcta
                if (tx_buffer[7] != ~^tx_buffer) begin
                    rx_error_par <= 1'b0; // Paridad correcta, no hay error de paridad
                end
                else
                begin
                    rx_error_par <= 1'b1; // Error de paridad
                    tx_val <= 1'b0;
                end
                
            end
            
        end
        
    end
    
end

// Señal txd (directamente desde tick)
assign txd = ~tick;

endmodule
