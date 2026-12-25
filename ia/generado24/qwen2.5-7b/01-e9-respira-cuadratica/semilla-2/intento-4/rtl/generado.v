module respira_cuadratica #(parameter N=12, parameter W=4) (
    input wire clk,
    input wire rst,
    output reg led_respira
);

reg [N-1:0] cuenta;
reg [W-1:0] brillo;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        cuenta <= 0;
        brillo <= 0;
        led_respira <= 0;
    end else begin
        reg [N-2:W] rampa;
        reg [W-1:0] b;

        // Contador libre de N bits
        if (cuenta == (1 << N) - 1) begin
            cuenta <= 0;
        end else begin
            cuenta <= cuenta + 1;
        end

        // Calcular brillo
        rampa = ~({{W{1'b0}}, {N-2-W{cuenta[N-1]}}} & {N-2{1'b0}}) & {{W{1'b0}}, {N-2-W{cuenta[N-1]}}};
        b = (cuenta >> (N - 1 - W)) & ((1 << W) - 1);
        if (cuenta >> (N - 1)) begin
            brillo <= rampa;
        end else begin
            brillo <= b;
        end

        // Salida registrada
        led_respira <= (cuenta < (brillo * brillo) >> W);
    end
end

endmodule
