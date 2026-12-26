module pid_tustin(
    input  clk,
    input  rst,
    input  en,
    input  [W-1:0] aw,
    input  [C-1:0] cons,
    input  [F-1:0] med,
    input  [WP-1:0] kp,
    input  [WP-1:0] ki,
    input  [WP-1:0] kd,
    output [W-1:0] u,
    output [C-1:0] sat
);

// Definición de constantes
parameter W = 16;
parameter C = 18;
parameter F = 12;
parameter FD = 2;
parameter UMAX = 1000;
parameter WA = 48;

reg signed [F-1:0] e, e_ant;
reg signed [W-1:0] acc;
reg signed [WP-1:0] dprod;
reg signed [WP-1:0] dfil;

// Funciones de max y min
function reg signed [C-1:0] max (reg signed [C-1:0] a, reg signed [C-1:0] b);
  if (a > b) begin
    max = a;
  end else begin
    max = b;
  end
endfunction

function reg signed [C-1:0] min (reg signed [C-1:0] a, reg signed [C-1:0] b);
  if (a < b) begin
    min = a;
  end else begin
    min = b;
  end
endfunction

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

reg signed [C-1:0] sat_alto, sat_bajo;

always @(posedge clk) begin
    if (rst) begin
        sat_alto <= 0;
        sat_bajo <= 0;
    end else if (en) begin
        if ((sat_alto && e > 0) || (sat_bajo && e < 0)) begin
            acc <= max(-UMAX, min(UMAX, acc));
        end
        sat_alto <= (pt + acc + dfil > UMAX);
        sat_bajo <= (pt + acc + dfil < -UMAX);
    end
end

reg signed [W-1:0] u_out;

always @(posedge clk) begin
    if (rst) begin
        u_out <= 0;
    end else if (en) begin
        u_out <= max(-UMAX, min(UMAX, (pt + acc + dfil + 2**(F-1)) >> F));
    end
end

// Definición de constantes auxiliares
parameter WP = W + 2 + C;

assign sat = {sat_alto, sat_bajo};
assign u = u_out;

endmodule
