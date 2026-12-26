// Módulo NCO (Número de Caracteres Oscilante)
module NCO #( parameter WIDTH = 12,  // Ancho de la señal de salida
                     parameter ROUND = 15, // Redondeo hacia abajo
                     parameter LATENCIA = 6)  // Latencia del módulo
    ( input  wire clk,
      input  wire rst,
      input  wire [31:0] fcw,   // Frecuencia de carácter
      output reg signed [WIDTH-1:0] i,  // señal in-phase
      output reg signed [WIDTH-1:0] q,  // señal cuadratura
      output reg signed [WIDTH-1:0] s,  // señal seno
      output reg signed [WIDTH-1:0] c   // señal coseno
    );

    // Instancia de un contador para generar la frecuencia
    reg signed [(LATENCIA+WIDTH)-1:0] cnt;

    always @(posedge clk)
    begin
        if (rst)
            cnt <= 0;
        else
        begin
            cnt <= cnt + fcw;
        end
    end

    // Generación de las señales seno y coseno
    assign i = cnt[WIDTH-1:0];
    assign q = cnt[(LATENCIA+WIDTH)-1:WIDTH];

    // Redondeo hacia abajo para la salida
    always @(posedge clk)
    begin
        if (rst)
            s <= 0;
        else
            s <= ({(WIDTH){1'b0}} + cnt[W+LATENCIA-1:W] >> ROUND);
    end

    always @(posedge clk)
    begin
        if (rst)
            c <= 0;
        else
            c <= ({(WIDTH){1'b0}} - cnt[W+LATENCIA-1:W] >> ROUND);
    end

endmodule // fin del módulo NCO

// Módulo modulador_iq
module modulador_iq #(parameter WIDTH = 12, parameter ROUND = 15, parameter LATENCIA = 6)
    ( input  wire clk,
      input  wire rst,
      input  wire [31:0] fcw,
      input  wire signed [WIDTH-1:0] i,  // señal in-phase
      input  wire signed [WIDTH-1:0] q,  // señal cuadratura
      output reg signed [WIDTH+1:0] y   // salida modulada
    );

// Instancia del módulo NCO
NCO #( .WIDTH(WIDTH), .ROUND(ROUND), .LATENCIA(LATENCIA) ) nco_i(
    .clk(clk),
    .rst(rst),
    .fcw(fcw),
    .i(i),
    .q(q),
    .s(s),  // señal seno
    .c(c)   // señal coseno
);

// Redondeo y latencia para la salida modulada
reg signed [WIDTH+1:0] y_reg;
always @(posedge clk)
begin
    if (rst)
        y_reg <= 0;
    else
        y_reg <= ({(WIDTH+1){1'b0}} + (i * c - q * s) >> ROUND);
end

// Salida modulada con signo de W+1 bits
assign y = y_reg;

endmodule // fin del módulo modulador_iq
