module barrido #(parameter N_LED=6, parameter DIV=4, parameter M=3) (
    input wire clk,
    input wire rst,
    input wire [N_LED-1:0] led,
    output reg pausa,
    output reg [N_LED-1:0] s1,
    output reg [N_LED-1:0] s2,
    output reg estable,
    output reg cr,
    input wire boton
);

reg [M-1:0] cr_reg;
reg [DIV-1:0] cuenta;
reg tick;
reg dir;
reg [N_LED-1:0] led_reg;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        s1 <= 0;
        s2 <= 0;
        estable <= 0;
        cr_reg <= 0;
        cuenta <= 0;
        tick <= 0;
        dir <= 0;
        led_reg <= {N_LED{1'b1}};
    end else begin
        // Sincronizador y antirrebote
        s2 <= s1;
        if (cr_reg == 'd0) cr_reg <= s2;
        else if ((cr_reg + 1) == 'd0) cr_reg <= s2;
        else cr_reg <= cr_reg + 1;

        if (s2 && !estable) cr_reg <= 'd0;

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
        estable <= cr_reg == 'd0;
    end
end

assign pausa = (tick && !estable);

endmodule
