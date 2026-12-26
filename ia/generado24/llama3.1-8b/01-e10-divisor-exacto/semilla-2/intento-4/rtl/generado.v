module divisor #(parameter M = 13500000, B = $clog2(M)) (
    input clk,
    input rst,
    output reg led
);

reg [B-1:0] cuenta;
reg prev_cuenta;
reg prev_led;

always @(posedge clk) begin
    if (rst) begin
        cuenta <= 0;
        prev_cuenta <= 0;
        prev_led <= 0;
        led <= 0;
    end else begin
        prev_cuenta <= cuenta;
        if (cuenta == M - 1)
            cuenta <= 0;
        else
            cuenta <= cuenta + 1;
        prev_led <= ~prev_led; // Se invierte el valor anterior de la señal led
        led <= (prev_cuenta != cuenta) ? (~prev_led) : led;
    end
end

endmodule
