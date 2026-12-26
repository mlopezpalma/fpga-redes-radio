module divisor #(parameter M = 13500000, B = $clog2(M)) (
    input logic clk,
    input logic rst,
    output logic led
);

logic [B-1:0] cuenta;
logic led_reg;

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        cuenta <= 0;
        led_reg <= 0;
    end else begin
        cuenta <= cuenta + 1;
        if (cuenta == M-1) begin
            cuenta <= 0;
            led_reg <= ~led_reg;
        end
    end
end

assign led = led_reg;

endmodule
