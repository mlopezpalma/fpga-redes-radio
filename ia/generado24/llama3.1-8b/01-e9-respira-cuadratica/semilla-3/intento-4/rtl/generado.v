module respira_cuadratica #(
    parameter N = 25,
    parameter W = 8
) (
    input clk,
    input rst,
    output reg led_respira
);

reg [N-1:0] cuenta;
reg [(N-W-1):0] b;

always @(posedge clk)
begin
    if (rst)
        cuenta <= 'b0;
    else
        cuenta <= cuenta + 1'b1;
end

wire [W-1:0] rampa;
assign rampa = cuenta[N-1] ? (cuenta[N-W-2:N-1]) : ((1 << W) - 1);

reg [(N-W-1):0] b_inv;

always @(posedge clk)
begin
    if (rst)
        b_inv <= 'b0;
    else
        b_inv <= rampa ^ b;
end

wire brillo = (b_inv * b_inv >> W);

always @(posedge clk)
begin
    if (rst)
        led_respira <= 'b0;
    else
        led_respira <= (cuenta[W-1:0] < brillo);
end

endmodule
