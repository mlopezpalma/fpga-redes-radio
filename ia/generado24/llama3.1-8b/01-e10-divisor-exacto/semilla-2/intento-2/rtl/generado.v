module divisor #(parameter M = 13500000, B = $clog2(M)) (
    input clk,
    input rst,
    output reg led
);

reg [B-1:0] cuenta;
reg prev_led;

always @(posedge clk) begin
    if (rst) begin
        cuenta <= 0;
        led <= 0;
    end else begin
        cuenta <= cuenta + 1;
        prev_led <= led;
        led <= ~led;
        if (cuenta == M - 1)
            cuenta <= 0;
    end
end

endmodule
