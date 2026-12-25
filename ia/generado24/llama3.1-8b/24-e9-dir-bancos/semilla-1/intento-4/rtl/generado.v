module sdram_dir_bancos(
    input clk,
    input rst_n,

    // Petición (una por ciclo)
    output pet_val,
    output [31:0] pet_listo,
    output pet_esc,
    output pet_dir,
    output pet_dato,
    output pet_mas,

    // Lectura del valor actual (CL+1 ciclos tras el READ)
    input lec_val,
    input [31:0] lec_dato,

    // Estado
    output iniciada,
    output [31:0] sd_cuenta,

    // Pistas de los bancos
    output [7:0] sd_banco_0,
    output [7:0] sd_banco_1,
    output [7:0] sd_banco_2,
    output [7:0] sd_banco_3,
    output [31:0] sd_dato_0,
    output [31:0] sd_dato_1,
    output [31:0] sd_dato_2,
    output [31:0] sd_dato_3
);

    // Parámetros de la memoria SDRAM (los valores por defecto)
    parameter BANCOS = 4;
    parameter FILAS = 2048;
    parameter COLUMNAS = 256;
    parameter ANCHO = 32;

    reg [31:0] sd_t_act[4];
    reg [31:0] sd_refresco_ult;
    reg iniciada;
    reg [7:0] sd_banco_abierto[4];

    initial begin
        for (int i = 0; i < BANCOS; i++)
            sd_t_act[i] <= -1;
        sd_refresco_ult <= 0;
        iniciada <= 0;
        for (int i = 0; i < BANCOS; i++)
            sd_banco_abierto[i] <= 'b0;
    end

    always @(posedge clk) begin
        if (rst_n == 1'b0)
            pet_val <= 1'b0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
            for (int i = 0; i < BANCOS; i++)
                sd_banco_abierto[i] <= 'b0;
        end
    end

    // Petición
    always @(posedge clk) begin
        if (iniciada == 1'b1)
            pet_val <= 1'b1;
        else
            pet_val <= 1'b0;
    end

    // Lectura del valor actual
    always @(posedge clk) begin
        if (iniciada == 1'b1)
            lec_dato <= {32{1'bz}};
        else
            lec_dato <= {32{1'bz}};
    end

    // Estado de los bancos
    always @(posedge clk) begin
        for (int i = 0; i < BANCOS; i++)
            sd_banco_abierto[i] <= 'b0;
    end

endmodule
