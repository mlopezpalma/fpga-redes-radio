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
module nco_nco #(
    parameter W = 12,
    parameter R = 15,
    parameter LATENCIA = 6
) (
    input logic clk,
    input logic rst,
    input [31:0] fcw, // Frecuencia de muestreo
    output logic signed [(R-1):0] c, // Coseno
    output logic signed [(R-1):0] s // Seno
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
    .c(c), // Coseno
    .s(s) // Seno
);

// Instancia de la unidad de redondeo (hdl/42a)
module redondeo #(
    parameter W = 12, // Ancho del signo
    parameter R = 15 // Redondeo a R bits
) (
    input signed [W-1:0] xi,
    input logic clk,
    output signed [(R-1):0] rxi // Redondeado de xi
);

// Instancia de la unidad de redondeo (hdl/42a)
redondeo #(
    .W(W),
    .R(R)
) redondear (
    .xi(xi),
    .clk(clk),
    .rxi(rxi) // Redondeado de xi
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

// Instancia del NCO (hdl/43a-nco)
module nco_nco #(
    parameter W = 12,
    parameter R = 15,
    parameter LATENCIA = 6
) (
    input logic clk,
    input logic rst,
    input [31:0] fcw, // Frecuencia de muestreo
    output logic signed [(R-1):0] c, // Coseno
    output logic signed [(R-1):0] s // Seno
);

logic [LATENCIA-1:0] cnt;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        cnt <= 'b0;
    end else begin
        if (!cnt[LATENCIA-1]) begin
            cnt <= cnt + 1'b1;
        end
    end

logic signed [(R-1):0] angulo, angulo_seno, angulo_coseno;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        angulo <= 'b0;
        angulo_seno <= 'b0;
        angulo_coseno <= 'b0;
    end else begin
        if (!cnt[LATENCIA-1]) begin
            angulo <= fcw[31:24] + {fcw[23:16], 2'b00};
            angulo_seno <= (angulo << 1) - {angulo[15], angulo[14:0]};
            angulo_coseno <= (angulo >> 1) + {angulo[15], angulo[14:0]};
        end
    end

c <= angulo_coseno;
s <= angulo_seno;

endmodule

// Instancia del NCO (hdl/43a-nco)
module nco_nco #(
    parameter W = 12,
    parameter R = 15,
    parameter LATENCIA = 6
) (
    input logic clk,
    input logic rst,
    input [31:0] fcw, // Frecuencia de muestreo
    output logic signed [(R-1):0] c, // Coseno
    output logic signed [(R-1):0] s // Seno
);

endmodule
