module barrido #(parameter N_LED=6, parameter DIV=4, parameter M=3) (
    input wire clk,
    input wire rst,
    output reg [N_LED-1:0] led,
    output reg pausa
);

reg [M-1:0] cr;
reg [DIV-1:0] cuenta;
reg tick;
reg dir;
reg [N_LED-1:0] led_reg;

// Sincronizador y antirrebote
always @(posedge clk or posedge rst) begin
    if (rst) begin
        s1 <= 0;
        s2 <= 0;
        cr <= 0;
        cuenta <= 0;
        tick <= 0;
        dir <= 0;
        led_reg <= {N_LED{1'b1}};
    end else begin
        // Sincronizador y antirrebote
        reg [M-1:0] s2_reg;
        always @(posedge clk or posedge rst) begin
            if (rst) s2_reg <= 0;
            else s2_reg <= s1;
        end

        cr <= (cr == 'd0) ? s2_reg : ((cr + 1) == 'd0) ? s2_reg : cr + 1;

        // Divisor
        if (cuenta == DIV-1) begin
            cuenta <= 0;
            tick <= 1;
        end else begin
            cuenta <= cuenta + 1;
            tick <= 0;
        end

        // Barrido
        if (tick && !pausa) begin
            if (dir) led_reg <= led_reg >> 1;
            else led_reg <= (led_reg << 1) & {N_LED{1'b1}};
        end

        // Salidas
        cr <= cr;
        s2_reg <= s2_reg;
        led <= led_reg;
    end
end

assign pausa = (tick && !cr);

endmodule
