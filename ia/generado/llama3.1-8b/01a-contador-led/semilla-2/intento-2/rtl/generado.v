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

always @(posedge clk)
begin
    if (rst)
        led_parpadeo <= 'b0;
    else
        led_parpadeo <= (cuenta >> (N - 1)) & 1;
end

assign brillo = ~((cuenta >> (N - W)) & ((1 << W) - 1)) ? (cuenta >> (N - W)) : (((~(cuenta >> (N - 1))) & ((1 << W) - 1)));
always @(posedge clk)
begin
    if (rst)
        led_respira <= 'b0;
    else
        led_respira <= (cuenta[W-1:0] < brillo);
end

endmodule
