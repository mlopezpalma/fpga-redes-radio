module pid_tustin(
    input  wire clk,
    input  wire rst,
    input  wire en,
    input  [W-1:0] aw,
    input  [C-1:0] cons,
    input  [F-1:0] med,
    input  [F-1:0] kp,
    input  [F-1:0] ki,
    input  [F-1:0] kd,
    input  signed [W-1:0] u,
    output wire sat,
    output wire val
);

// Definición de parámetros
localparam W = 16;
localparam C = 18;
localparam F = 12;
localparam FD = 2;
localparam UMAX = 1000;
localparam WA = 48;

// Variables internas
reg signed [W-1:0] acc, dfil;
reg [C-1:0] sat_alto, sat_bajo;
reg [F-1:0] e_ant, pt, inc, dprod, v;
reg val_reg;

always @(posedge clk) begin
    if (rst) begin
        acc <= 0;
        dfil <= 0;
        sat_alto <= 0;
        sat_bajo <= 0;
        val_reg <= 0;
    end else if (en) begin
        // Integrador de Tustin
        inc = ki * (e + e_ant);
        acc <= (acc + inc) >>> WA;

        // Derivada filtrada
        dprod = kd * de;
        dfil <= ((dprod - dfil) >>> FD);

        // Saturación
        v = pt + acc + dfil;
        vr = (v + (1 << (F-1))) >>> F;
        sat_alto <= int(vr > UMAX);
        sat_bajo <= int(vr < -UMAX);
        u <= max(-UMAX, min(UMAX, vr));

        // Valor de salida
        val_reg <= 1;
    end else begin
        val_reg <= 0;
    end

    // Actualización de valor de salida (5 ciclos después de en)
    if (en && (~|val_reg)) begin
        val <= 1;
    end
end

// Entradas y salidas
assign e = cons - med;
assign de = med_ant - med;

endmodule
