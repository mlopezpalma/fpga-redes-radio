// Módulo del formateador de mensajes AVR
module avr (
    input clk,
    input rst,
    input [111:0] msg, // mensaje en hexadecimal alineado a la izquierda
    input largo,        // longitud del mensaje (28 o 14)
    input val,          // valor del mensaje
    output reg listo,   // señal de aceptación del mensaje
    output reg [7:0] dato,  // byte de datos ASCII
    output reg dato_val,    // valor del byte de datos ASCII
    input dato_listo    // señal de aceptación del byte de datos por la UART
);

// Máquina de estados para el formateador de mensajes AVR
typedef enum logic [2:0] {
    IDLE,
    CONVIERTIENDO,
    ENVIA_DATO
} estado_t;

reg [2:0] estado;
reg [111:0] msg_temp; // mensaje temporal en hexadecimal alineado a la izquierda
reg [27:0] h;         // parte hexadecimales del mensaje
reg [1:0] largo_temp; // longitud temporal del mensaje

// Síncrono con el reloj clk
always @(posedge clk) begin
    if (rst) begin
        estado <= IDLE;
        msg_temp <= 112'd0;
        h <= 28'd0;
        largo_temp <= 2'd0;
    end else begin
        case (estado)
            IDLE: begin
                if (val) begin
                    estado <= CONVIERTIENDO;
                    msg_temp <= msg;
                    h <= largo ? {28{msg[111:84]}} : {14{msg[111:98]}};
                    largo_temp <= largo ? 2'd28 : 2'd14;
                end else listo <= 1'b0;
            end
            CONVIERTIENDO: begin
                if (largo_temp > 0) begin
                    dato <= {h[largo_temp-1], h[largo_temp-2]};
                    dato_val <= 1'b1;
                    largo_temp <= largo_temp - 2;
                end else begin
                    estado <= ENVIA_DATO;
                    listo <= 1'b1;
                end
            end
            ENVIA_DATO: begin
                if (dato_listo) begin
                    estado <= IDLE;
                    dato_val <= 1'd0;
                end
            end
        endcase
    end
end

// Asignación de la señal listo
reg temp_listo;
always @(posedge clk)
    temp_listo <= val && (estado == ENVIA_DATO);

// Asignación del valor del byte de datos ASCII
reg temp_dato_val;
always @(posedge clk)
    temp_dato_val <= estado == CONVIERTIENDO ? 1'd1 : dato_val;

assign listo = temp_listo;
assign dato = dato;
assign dato_val = temp_dato_val;

endmodule
