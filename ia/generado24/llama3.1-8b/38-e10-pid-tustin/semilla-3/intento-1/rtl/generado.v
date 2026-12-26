module pid_tustin(
    input  clk,
    input  rst,
    input  en,
    input  [W-1:0] aw,
    input  [C-1:0] cons,
    input  [F-1:0] med,
    input  [F-1:0] kp,
    input  [F-1:0] ki,
    input  [F-1:0] kd,
    input  [W-1:0] u,
    output [C-1:0] sat,
    output [W-1:0] val
);

// Definición de constantes
parameter W = 16;
parameter C = 18;
parameter F = 12;
parameter FD = 2;
parameter UMAX = 1000;
parameter WA = 48;

// Reglas de Tustin
reg signed [F-1:0] e, e_ant;
reg signed [W-1:0] acc;
reg signed [WP-1:0] dprod;
reg signed [WP-1:0] dfil;

// Integrador de Tustin
always @(posedge clk) begin
    if (rst) begin
        acc <= 0;
        e_ant <= 0;
    end else if (en) begin
        e <= cons - med;
        dprod <= kd * e;
        acc <= acc + ki * (e + e_ant);
        dfil <= dfil + ((dprod - dfil) >> FD);
        e_ant <= e;
    end
end

// Multiplicador para kp, ki y kd
reg signed [WP-1:0] pt, inc, dprods;

always @(posedge clk) begin
    if (rst) begin
        dprods <= 0;
    end else if (en) begin
        pt <= kp * e;
        inc <= ki * (e + e_ant);
        dprods <= kd * e;
    end
end

// Saturación y antiwindup
reg signed [C-1:0] sat_alto, sat_bajo;

always @(posedge clk) begin
    if (rst) begin
        sat_alto <= 0;
        sat_bajo <= 0;
    end else if (en) begin
        if (aw && ((sat_alto && e > 0) || (sat_bajo && e < 0))) begin
            acc <= max(-UMAX, min(UMAX, acc));
        end
        sat_alto <= int(pt + acc + dfil > UMAX);
        sat_bajo <= int(pt + acc + dfil < -UMAX);
    end
end

// Valor de salida
reg signed [W-1:0] u_out;

always @(posedge clk) begin
    if (rst) begin
        u_out <= 0;
    end else if (en) begin
        u_out <= max(-UMAX, min(UMAX, (pt + acc + dfil + 2**(F-1)) >> F));
    end
end

// Valor de salida con retardo
reg signed [W-1:0] val_out;

always @(posedge clk) begin
    if (rst) begin
        val_out <= 0;
    end else if (en && LATENCIA > 1) begin
        val_out <= u_out;
    end
end

// Salidas
assign sat = {sat_alto, sat_bajo};
assign val = val_out;

// Definición de constantes auxiliares
parameter WP = W + 2 + C;

endmodule
