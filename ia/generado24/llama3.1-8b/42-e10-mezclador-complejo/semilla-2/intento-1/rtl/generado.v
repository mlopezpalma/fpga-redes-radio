// Mezclador complejo con NCO de 43a (hdl/43a-nco)
module mezclador_complejo #(
    parameter W = 12, // Ancho del signo
    parameter R = 15, // Redondeo a R bits
    parameter LATENCIA = 6 // Latencia en ciclos
) (
    input logic clk,
    input logic rst,
    input [31:0] fcw, // Frecuencia de muestreo
    input signed [W-1:0] xi, xq, // Entradas complejas
    output signed [(W+1)-1:0] yi, yq // Salidas complejas
);

// Instancia del NCO (hdl/43a-nco)
nco_nco #(
    .W(W),
    .R(R),
    .LATENCIA(LATENCIA)
) nco (
    .clk(clk),
    .rst(rst),
    .fcw(fcw),
    .phi(c), // Fase
    .sin(s) // Seno
);

// Calcula yi y yq a partir de xi, xq, c y s
always @(posedge clk or posedge rst) begin
    if (rst) begin
        yi <= 'b0;
        yq <= 'b0;
    end else begin
        // Redondeo a R bits
        logic [R-1:0] rxi, rxq;

        // Calcula yi y yq
        logic signed [(W+1)-1:0] yi_temp, yq_temp;

        // Redondeo de xi y xq
        rxi = xi >> (R - W);
        rxq = xq >> (R - W);

        yi_temp = (rxi * c + rxq * s) << R;
        yq_temp = (rxq * c - rxi * s) << R;

        // Redondeo final a W+1 bits
        yi <= {yi_temp[2*R-1:0], 1'b0};
        yq <= {yq_temp[2*R-1:0], 1'b0};
    end
end

// Instancia de la unidad de redondeo (hdl/42a)
redondeo #(
    .W(W),
    .R(R)
) redondeo (
    .* // Conecta todos los puertos
);

endmodule

// Unidad de redondeo (hdl/42a)
module redondeo #(
    parameter W = 12, // Ancho del signo
    parameter R = 15 // Redondeo a R bits
) (
    input signed [W-1:0] xi,
    input logic clk,
    output signed [(R-1):0] rxi
);

// Calcula el redondeo de xi a R bits
always @(posedge clk) begin
    if (|xi[W]) begin // Si hay un bit no nulo en la parte menos significativa
        rxi <= xi >> (R - W);
    end else begin
        rxi <= 0;
    end
end

endmodule
