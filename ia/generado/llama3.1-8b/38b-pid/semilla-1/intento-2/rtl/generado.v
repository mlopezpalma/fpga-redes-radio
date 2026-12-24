// Módulo del PID en Verilog-2005.
module pid(
    input  clk,
    input  rst,
    input  [W-1:0] cons, // entrada de la referencia
    input  [C-1:0] med,   // entrada de la medición
    output [F-1:0] u,     // salida del PID
    output sat           // saturación
);

// Constantes.
localparam W = 16;         // bits de cons y e
localparam C = 18;         // bits de med
localparam F = 12;         // bits de u
localparam FD = 2;         // desplazamiento del multiplicador de d
localparam UMAX = 1000;    // valor máximo de la salida
localparam WA = 48;        // bits del acumulador

// Variables internas.
reg [WA-1:0] acc;
reg [WP-1:0] pt, inc, para, s, dprod;
reg [F-1:0] vr;

// Constantes calculadas.
localparam WP = W + 1 + C; // bits del multiplicador de e

always @(posedge clk) begin
    if (rst) begin
        acc <= 0;
        pt <= 0;
        inc <= 0;
        para <= 0;
        s <= 0;
        dprod <= 0;
        vr <= 0;
    end else if (en) begin
        // Calcula e y de.
        e <= cons - med;
        de <= med_ant - med;

        // Calcula pt, inc y s.
        pt <= kp * e;
        inc <= ki * e;
        para <= aw && ((sat_alto && e > 0) || (sat_bajo && e < 0));
        if (!para) begin
            s <= acc + inc;
            if (aw) begin
                s <= max(-L, min(L, s));
            end
            acc <= s;
        end

        // Calcula dprod y dfil.
        dprod <= kd * de;
        dfil <= _c2(dfil + ((dprod - dfil) >> FD), WP + 1);

        // Calcula vr y u.
        vr <= pt + acc + dfil;
        vr <= (vr + (1 << (F-1))) >> F;
        sat_alto <= int(vr > UMAX);
        sat_bajo <= int(vr < -UMAX);
        u <= max(-UMAX, min(UMAX, vr));
    end
end

// Función para calcular un valor a partir de otro.
function _c2;
    input [WP-1:0] v;
    output [WP-1:0] w;
    begin
        if (v[W] == 1) begin
            w = -(1 << WP);
        end else begin
            w = v;
        end
    end
endfunction

// Constantes calculadas.
localparam L = UMAX << F;

// Variables internas.
reg med_ant, sat_alto, sat_bajo;

initial begin
    // Inicializa las variables internas.
    med_ant <= 0;
    sat_alto <= 0;
    sat_bajo <= 0;
end

always @(posedge clk) begin
    if (rst) begin
        med_ant <= 0;
    end else if (en) begin
        // Actualiza med_ant.
        med_ant <= med;
    end
end

// Puertos de entrada y salida.
reg en, aw, kp, ki, kd;

initial begin
    // Inicializa los puertos de entrada.
    en <= 0;
    aw <= 1;
    kp <= 0;
    ki <= 0;
    kd <= 0;
end

// Puertos de salida.
assign u = vr;
assign sat = sat_alto | sat_bajo;

endmodule
