module media_ventana #(parameter W=12, parameter N=8, parameter ARQ=2)
    (input logic clk,
     input logic rst,
     input logic ent_val,
     input signed [W-1:0] x,
     output logic sal_val,
     output signed [W-1:0] y);

    // Instancia la suma de ventana
    suma_ventana #(W, N, ARQ) suma (
        .clk(clk),
        .rst(rst),
        .ent_val(ent_val),
        .x(x),
        .suma(suma_out)
    );

    // Desplaza aritméticamente y registra
    logic [N-1:0] suma_desp;
    always_ff @(posedge clk) begin
        if (rst) suma_desp <= 0;
        else suma_desp <= ((suma_out + N/2) >> $clog2(N))[W-1:0];
    end

    // Salida con un ciclo de retraso
    logic sal_val_int;

    always_comb begin
        sal_val = ent_val & ~rst;
    end

    always_ff @(posedge clk) begin
        if (sal_val_int) y <= suma_desp;
    end

endmodule
