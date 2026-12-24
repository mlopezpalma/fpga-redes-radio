module pid (
    input  clk,
    input  rst,
    input  en,

    input  [W-1:0] cons,      // referencia (comparación)
    input  [C-1:0] med,        // salida del motor (medición)
    input  [F-1:0] kp,         // ganancia proporcional
    input  [F-1:0] ki,         // ganancia integral
    input  [F-1:0] kd,         // ganancia derivada

    output [W-1:0] u,          // salida del PID (tensión al motor)
    output [1:0] sat           // saturación (1 = alto, 0 = bajo)

);

// Parámetros
parameter W = 16;
parameter C = 18;
parameter F = 12;
parameter FD = 2;
parameter UMAX = 1000;
parameter WA = 48;

reg [WA-1:0] acc;            // acumulador de productos
reg [C-1:0] med_ant;         // medición anterior

reg [W-1:0] prod1, prod2, prod3;    // producto del multiplicador
reg [WP+1-1:0] dprod;        // derivada filtrada

wire [F-1:0] e, de;          // error y derivada
wire [C-1:0] pt, inc;       // términos proporcional e integral
wire [W-1:0] para;           // integración con antiwindup

reg [WP+1-1:0] dfil;         // derivada filtrada (2 ciclos)

reg [UMAX+1-1:0] vr;        // valor de salida antes de saturar
reg sat_alto, sat_bajo;      // banderas de saturación

// Multiplicador compartido
assign prod1 = kp * e;
assign prod2 = ki * e;
assign prod3 = kd * de;

always @(posedge clk)
begin
    if (rst)
        med_ant <= 0;
    else if (en)
        med_ant <= med;
end

// Acumulador y antiwindup
always @(posedge clk)
begin
    if (rst || !en)
        acc <= 0;
    else
    begin
        s = prod2 + acc;
        para = (sat_alto && e > 0) || (sat_bajo && e < 0);
        if (!para)
            acc <= max(-L, min(L, s));
        else
            acc <= s;
    end

    // Derivada filtrada (2 ciclos)
    if (rst || !en)
        dfil <= 0;
    else
    begin
        dprod = prod3 - dfil;
        dfil <= max(-L, min(L, dprod >> FD));
    end
end

// Valor de salida y saturación
always @(posedge clk)
begin
    if (rst || !en)
        vr <= 0;
    else
    begin
        pt = prod1 + acc + dfil;
        vr <= (pt + (1 << (F - 1))) >> F;
        sat_alto <= int(vr > UMAX);
        sat_bajo <= int(vr < -UMAX);
    end

    u <= max(-UMAX, min(UMAX, vr));
end

// Variables auxiliares
parameter WP = W + 1 + C;

reg [WP+1-1:0] L;          // límite de integración (2^F * UMAX)
reg [WP+1-1:0] s;          // suma para integración

wire e_s, de_s;            // errores y derivadas filtrados

// Entrada y salida
assign e = cons - med;
assign de = med_ant - med;

endmodule
