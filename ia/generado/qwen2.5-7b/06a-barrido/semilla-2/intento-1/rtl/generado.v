module barrido #(parameter N_LED=6, parameter DIV=4, parameter M=3) (
    input wire clk,
    input wire rst,
    input wire [N_LED-1:0] led,
    output reg pausa
);

reg s1, s2, estable, cr;
reg [M-1:0] cuenta, tick;
reg dir, previo;
integer i;

// Sincronizador y antirrebote
always @(posedge clk or posedge rst) begin
    if (rst)
        s1 <= 0;
    else
        s1 <= s2;
end

assign s2 = clk;

always @(posedge clk or posedge rst) begin
    if (rst)
        cr <= 0;
    else if (cr == (1 << M) - 1 && s2 != estable)
        cr <= 0;
    else if (s2 == estable)
        cr <= 0;
    else
        cr <= cr + 1;
end

assign previo = estable;

always @(posedge clk or posedge rst) begin
    if (rst)
        estable <= 0;
    else if ((previo && !estable) || (estable && !previo))
        pausa <= 1 - pausa;
    else
        estable <= s2;
end

// Divisor
always @(posedge clk or posedge rst) begin
    if (rst)
        cuenta <= 0;
    else if (cuenta == DIV - 1)
        tick <= 1;
    else
        tick <= 0;
    if (tick && !pausa)
        led <= led >> 1;
    else if (tick && pausa)
        led <= led << 1;
end

// Barrido
always @(posedge clk or posedge rst) begin
    if (rst)
        dir <= 0;
    else if (!dir && (led[N_LED-1] == 1))
        dir <= 1;
    else if (dir && (led[0] == 1))
        dir <= 0;
end

assign pausa = tick & !pausa;

endmodule
