module led_respira #(parameter N = 25, parameter W = 8) (
    input clk,
    input rst,
    output reg led_parpadeo,
    output reg led_respira
);

reg [N-1:0] cuenta;
reg [W-1:0] brillo;

always @(posedge clk)
begin
    if (rst)
        cuenta <= 'b0;
    else
        cuenta <= cuenta + 1;
end

assign brillo = ~((cuenta >> (N - W)) & ((1 << W) - 1)) ? (cuenta >> (N - W)) : (((~(cuenta >> (N - 1))) & ((1 << W) - 1)));

reg [W-1:0] cuenta_prev;
always @(posedge clk)
begin
    if (rst)
        cuenta_prev <= 'b0;
    else
        cuenta_prev <= cuenta;
end

assign led_parpadeo = (cuenta >> (N - 1)) & 1;

reg [W-1:0] brillo_prev;
always @(posedge clk)
begin
    if (rst)
        brillo_prev <= 'b0;
    else
        brillo_prev <= brillo;
end

reg [W-1:0] cuenta_ciclo_anterior;
always @(posedge clk)
begin
    if (rst)
        cuenta_ciclo_anterior <= 'b0;
    else
        cuenta_ciclo_anterior <= cuenta_prev;
end

assign led_respira = ((cuenta_ciclo_anterior & ((1 << W) - 1)) < brillo_prev);

reg [W-1:0] brillo_invertido;

always @(posedge clk)
begin
    if (rst)
        brillo_invertido <= 'b0;
    else
        brillo_invertido <= (~brillo_prev);
end

assign led_respira = ((cuenta_ciclo_anterior & ((1 << W) - 1)) < brillo_invertido);

endmodule
