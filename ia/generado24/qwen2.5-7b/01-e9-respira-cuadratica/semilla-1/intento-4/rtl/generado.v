module respira_cuadratica #(
    parameter N = 12,
    parameter W = 4
)(
    input wire clk,
    input wire rst,
    output reg led_respira
);

    localparam m = (1 << W) - 1;
    reg [N-1:0] cuenta;
    reg [W-1:0] b;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cuenta <= 0;
            led_respira <= 0;
        end else begin
            if (cuenta[N-1]) begin
                b <= ~((cuenta >> (N - 2 - W)) & m);
            end else begin
                b <= ((cuenta >> (N - 2 - W)) & m);
            end
            led_respira <= (cuenta[W-1:0] < (b * b) >> W);
        end
    end

endmodule
