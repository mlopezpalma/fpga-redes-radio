// Modulo divisor.mv
module divisor(
    input clk,
    input rst,
    output reg led
);

parameter M = 13500000;
parameter B = $clog2(M);

reg [B-1:0] cuenta;

always @(posedge clk)
begin
    if (rst)
        cuenta <= 0;
    else
    begin
        cuenta <= cuenta + 1;
        if (cuenta == M - 1)
            led <= ~led; // Invierte el estado de led cuando cuenta llega a M-1
        else
            led <= 0;
    end
end

endmodule

// Testbench divisor_tb.v
module divisor_tb();
    reg clk;
    reg rst;

    wire led;

    // Instancia del modulo divisor
    divisor divisor_inst(
        .clk(clk),
        .rst(rst),
        .led(led)
    );

    initial begin
        // Configura el reloj a 27 MHz
        clk = 0;
        forever #(10) clk = ~clk; // Periodo de 10 ns

        // Inicializa el reset a alto durante 3 ciclos de reloj
        rst = 1;
        #30 rst = 0;

        // Espera un ciclo de reloj para que el contador esté listo
        @(posedge clk);
    end

endmodule
