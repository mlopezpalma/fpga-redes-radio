module motor_techo(
    input  cfg_we,
    input [11:0] cfg_dir,
    input [31:0] cfg_dato,
    input  ent_val,
    output reg [8P-1:0] ent_dato,
    output logic listo,
    output logic val_sal,
    output logic [3:0] clase,
    output logic [WA-1:0] punt,
    output logic mem_pide,
    output logic [AM-1:0] mem_dir,
    output logic [7:0] mem_lon,
    output logic mem_acepta,
    output logic mem_val,
    output reg [8P-1:0] mem_dato
);

    // Definición de constantes
    parameter P = 16;   // Número de bits en cada palabra
    parameter NZ = 2;   // Número de capas sin salida
    parameter Memoria = 4;   // Tamaño de la memoria externa (palabras)
    parameter escrituras = 1;   // Número de escrituras por ciclo
    parameter palabras_entrada = 1;   // Número de palabras en cada entrada
    parameter forma = 2;   // Forma del modelo (0: red, 1: autoencoder)
    parameter ciclos = 10;   // Número máximo de ciclos

    // Definición de parámetros de la capa actual
    localparam WA = P * palabras_entrada;
    localparam AM = Memoria / palabras_entrada;

    // Definición del techo para la capa actual
    localparam [31:24] techo = cfg_dato[31:24];

    // Definición de las variables internas
    reg [WA-1:0] a;   // Salida de la capa anterior
    reg [P-1:0] max, min;
    reg [P-1:0] salida;

    // Comportamiento del motor
    always @(posedge ent_val) begin
        if (cfg_we) begin
            // Procesar la entrada y actualizar el estado interno
            a = cfg_dato >> cfg_dir;
            max = $signed('d0);
            min = $signed('d0);
            for (int i = 0; i < WA; i++) begin
                if (a[i] > max) max = a[i];
                if (a[i] < min) min = a[i];
            end
            // Aplicar la ReLU recortada
            salida = min(max, techo);
            ent_dato <= {salida[WA-1:0], a[(WA+P-1):WA]};
        end
    end

    // Definición de los puertos de salida
    assign listo = 1'b1;
    assign val_sal = 1'b1;
    assign clase = 'd0;
    assign punt = {WA{1'b0}};
    assign mem_pide = 1'b0;
    assign mem_dir = {AM{1'b0}};
    assign mem_lon = {8{1'b0}};
    assign mem_acepta = 1'b0;
    assign mem_val = 1'b0;

    // Definir los puertos de salida como reg
    logic listo_r, val_sal_r, clase_r, punt_r, mem_pide_r, mem_dir_r, mem_lon_r, mem_acepta_r, mem_val_r;
    always @(posedge ent_val) begin
        listo_r <= listo;
        val_sal_r <= val_sal;
        clase_r <= clase;
        punt_r <= punt;
        mem_pide_r <= mem_pide;
        mem_dir_r <= mem_dir;
        mem_lon_r <= mem_lon;
        mem_acepta_r <= mem_acepta;
        mem_val_r <= mem_val;
    end

endmodule
