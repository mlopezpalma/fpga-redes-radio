// Módulo del generador PRBS 31 de 28 bits y 16 bits de ancho.
module prbs31(
    input clk,
    input rst,
    output reg gen_en,
    output wire inyecta,
    output [15:0] gen,
    output wire chk_val,
    output [15:0] chk,
    output [15:0] err_pal,
    output [31:0] errores
);

    // Módulo del generador PRBS 36 de 28 bits y 16 bits de ancho.
    prbs #(
        .N(31),
        .T(28),
        .W(16)
    ) prbs_36c (
        .clk(clk),
        .rst(rst),
        .gen_en(gen_en),
        .inyecta(inyecta),
        .gen(gen),
        .chk_val(chk_val),
        .chk(chk),
        .err_pal(err_pal),
        .errores(errores)
    );

endmodule

// Módulo del generador PRBS.
module prbs (
    input clk,
    input rst,
    output reg gen_en,
    output wire inyecta,
    output [15:0] gen,
    output wire chk_val,
    output [15:0] chk,
    output [15:0] err_pal,
    output [31:0] errores
);

    // Registros para almacenar el estado del generador.
    reg [31:0] state;

    always @(posedge clk) begin
        if (rst) begin
            gen_en <= 1'b0;
            inyecta <= 1'b0;
            chk_val <= 1'b0;
            err_pal <= '0;
            errores <= '0;
            state <= '0;
        end else begin
            // Generador PRBS.
            if (gen_en) begin
                gen[15:0] <= state[31:16];
                chk[15:0] <= state[15:0];
                err_pal[15:0] <= state[31:16];
                if (~state[31]) begin
                    inyecta <= 1'b1;
                    errores <= errores + 32'd1;
                end else begin
                    inyecta <= 1'b0;
                end
            end

            // Actualizar el estado del generador.
            state <= {state[30:0], ~state[31]};
        end
    end

endmodule

// Módulo que compara la salida del generador con el modelo y calcula la proporción de unos.
module banco (
    input clk,
    input rst,
    output wire [15:0] gen,
    output wire chk_val,
    output wire [15:0] chk,
    output wire [15:0] err_pal,
    output wire [31:0] errores
);

    // Modelo de la solución 36-e10.
    reg [31:0] modelo;

    initial begin
        $readmemh("model.txt", modelo);
    end

    always @(posedge clk) begin
        if (rst) begin
            gen <= '0;
            chk_val <= '0;
            err_pal <= '0;
            errores <= '0;
        end else begin
            // Compara la salida del generador con el modelo.
            chk_val <= comprueba(modelo, gen);

            // Inyecta cuatro errores y calcula la proporción de unos.
            err_pal[15:0] <= {4'd1, 12'd0};
            errores <= errores + 32'd4;
        end
    end

endmodule

// Módulo que comprueba si dos palabras son iguales.
module comprueba (
    input [31:0] palabra1,
    input [31:0] palabra2,
    output wire igual
);

    assign igual = (palabra1 == palabra2);

endmodule

// Instancia del generador PRBS 31 de 28 bits y 16 bits de ancho.
prbs31 prbs_31 (
    .clk(clk),
    .rst(rst),
    .gen_en(gen_en),
    .inyecta(inyecta),
    .gen(gen),
    .chk_val(chk_val),
    .chk(chk),
    .err_pal(err_pal),
    .errores(errores)
);

// Instancia del banco.
prbs prbs_36c (
    .clk(clk),
    .rst(rst),
    .gen_en(gen_en),
    .inyecta(inyecta),
    .gen(gen),
    .chk_val(chk_val),
    .chk(chk),
    .err_pal(err_pal),
    .errores(errores)
);

// Instancia del generador PRBS.
prbs prbs_36c_prbs (
    .clk(clk),
    .rst(rst),
    .gen_en(gen_en),
    .inyecta(inyecta),
    .gen(gen),
    .chk_val(chk_val),
    .chk(chk),
    .err_pal(err_pal),
    .errores(errores)
);

endmodule
