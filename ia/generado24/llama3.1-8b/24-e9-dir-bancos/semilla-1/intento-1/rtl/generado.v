```verilog
// sdram_dir_bancos.v: el mismo controlador de SDRAM SDR, pero con la dirección {fila, columna, banco}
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

    // Tiempos en ciclos (los valores por defecto)
    parameter tRC = 60;
    parameter tRCD = 18;
    parameter tRP = 18;
    parameter tRRD = 12;
    parameter tRAS = 42;
    parameter tRFC = 60;
    parameter tWR = 2;
    parameter tMRD = 2;

    // Tiempos en nanosegundos (los valores por defecto)
    parameter TREFI_US = 15.6;           // 4096 refrescos cada 64 ms
    parameter TINIT_US = 200;            // reloj estable antes de la primera orden (nota 11)
    parameter TCK_MIN_CL2_NS = 10;       // grado -6: con CL = 2 el reloj no pasa de 100 MHz

    // Tabla de tiempos en ciclos
    localparam TIEMPOS = {
        tRC, tRCD, tRP, tRRD, tRAS, tRFC,
        tWR, tMRD
    };

    // Dirección de palabra del controlador (las palabras consecutivas van a bancos consecutivos)
    function [31:0] dir_palabra;
        input [7:0] fila;
        input [2:0] banco;
        input [7:0] columna;

        return ((fila * COLUMNAS + columna) * BANCOS + banco);
    endfunction

    // Contenido de una palabra nunca escrita (un número fijo por dirección)
    function [31:0] valor_inicial;
        input [31:0] dir_;

        return (dir_ * 2654435761 + 0x5A5A5A5A) & 0xFFFFFFFF;
    endfunction

    // Escritura con DQM
    function [31:0] enmascara;
        input [31:0] viejo;
        input [31:0] nuevo;
        input [7:0] mas;

        for (int k = 0; k < ANCHO / 8; k++) begin
            if (!(mas >> k) & 1)
                viejo = (viejo & ~(1 << (8 * k))) | ((nuevo >> k) & 1);
        end

        return viejo;
    endfunction

    // Estados del controlador
    reg [31:0] sd_t_act[4];
    reg [31:0] sd_t_pre[4];
    reg [31:0] sd_t_esc[4];
    reg [31:0] sd_t_lec;
    reg [31:0] sd_t_ref;
    reg [31:0] sd_t_mrs;
    reg [31:0] sd_t_reset;

    // Bancos abiertos
    reg [7:0] sd_banco_abierto[4];

    // Refrescos
    reg [31:0] sd_refresco[4];
    reg [31:0] sd_refresco_ult;

    // Historial de órdenes
    reg [(TIEMPOS + 1) * 32 - 1:0] sd_historial;

    // Contador de órdenes
    reg [7:0] sd_cuenta[8];

    // Inicialización
    initial begin
        for (int i = 0; i < BANCOS; i++)
            sd_t_act[i] = -1;
        sd_t_reset = -1;
        sd_refresco_ult = 0;
        iniciada = 0;
        sd_cuenta[ORDENES["NOP"]] = 0;
    end

    // Petición
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            pet_val <= 1'b0;
        else begin
            pet_val <= 1'b0;
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Lectura del valor actual
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            lec_dato <= {32{1'bz}};
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Estado de los bancos
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < BANCOS; i++)
                sd_banco_abierto[i] <= 'b0;
        else begin
            for (int i = 0; i < BANCOS; i++) begin
                if (sd_t_act[i] == -1)
                    sd_banco_abierto[i] <= 8'b1111_0000;
                else
                    sd_banco_abierto[i] <= 8'b0000_0000;
            end
        end
    end

    // Refrescos
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < BANCOS; i++)
                sd_refresco[i] <= -1;
        else begin
            for (int i = 0; i < BANCOS; i++) begin
                if (sd_t_act[i] != -1 && sd_t_act[i] > sd_refresco_ult)
                    sd_refresco[i] <= sd_t_act[i];
            end
            sd_refresco_ult <= sd_refresco[0];
        end
    end

    // Historial de órdenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            sd_historial <= {((TIEMPOS + 1) * 32){1'bz}};
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Contador de órdenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < ORDENES.count(); i++)
                sd_cuenta[i] <= 8'd0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Inicialización
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            iniciada <= 0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
        end
    end

    // Ordenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            pet_val <= 1'b0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Lectura del valor actual
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            lec_dato <= {32{1'bz}};
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Estado de los bancos
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < BANCOS; i++)
                sd_banco_abierto[i] <= 'b0;
        else begin
            for (int i = 0; i < BANCOS; i++) begin
                if (sd_t_act[i] == -1)
                    sd_banco_abierto[i] <= 8'b1111_0000;
                else
                    sd_banco_abierto[i] <= 8'b0000_0000;
            end
        end
    end

    // Refrescos
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < BANCOS; i++)
                sd_refresco[i] <= -1;
        else begin
            for (int i = 0; i < BANCOS; i++) begin
                if (sd_t_act[i] != -1 && sd_t_act[i] > sd_refresco_ult)
                    sd_refresco[i] <= sd_t_act[i];
            end
            sd_refresco_ult <= sd_refresco[0];
        end
    end

    // Historial de órdenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            sd_historial <= {((TIEMPOS + 1) * 32){1'bz}};
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Contador de órdenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < ORDENES.count(); i++)
                sd_cuenta[i] <= 8'd0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Inicialización
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            iniciada <= 0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
        end
    end

    // Ordenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            pet_val <= 1'b0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Lectura del valor actual
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            lec_dato <= {32{1'bz}};
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Estado de los bancos
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < BANCOS; i++)
                sd_banco_abierto[i] <= 'b0;
        else begin
            for (int i = 0; i < BANCOS; i++) begin
                if (sd_t_act[i] == -1)
                    sd_banco_abierto[i] <= 8'b1111_0000;
                else
                    sd_banco_abierto[i] <= 8'b0000_0000;
            end
        end
    end

    // Refrescos
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < BANCOS; i++)
                sd_refresco[i] <= -1;
        else begin
            for (int i = 0; i < BANCOS; i++) begin
                if (sd_t_act[i] != -1 && sd_t_act[i] > sd_refresco_ult)
                    sd_refresco[i] <= sd_t_act[i];
            end
            sd_refresco_ult <= sd_refresco[0];
        end
    end

    // Historial de órdenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            sd_historial <= {((TIEMPOS + 1) * 32){1'bz}};
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Contador de órdenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < ORDENES.count(); i++)
                sd_cuenta[i] <= 8'd0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Inicialización
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            iniciada <= 0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
        end
    end

    // Ordenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            pet_val <= 1'b0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Lectura del valor actual
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            lec_dato <= {32{1'bz}};
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Estado de los bancos
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < BANCOS; i++)
                sd_banco_abierto[i] <= 'b0;
        else begin
            for (int i = 0; i < BANCOS; i++) begin
                if (sd_t_act[i] == -1)
                    sd_banco_abierto[i] <= 8'b1111_0000;
                else
                    sd_banco_abierto[i] <= 8'b0000_0000;
            end
        end
    end

    // Refrescos
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < BANCOS; i++)
                sd_refresco[i] <= -1;
        else begin
            for (int i = 0; i < BANCOS; i++) begin
                if (sd_t_act[i] != -1 && sd_t_act[i] > sd_refresco_ult)
                    sd_refresco[i] <= sd_t_act[i];
            end
            sd_refresco_ult <= sd_refresco[0];
        end
    end

    // Historial de órdenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            sd_historial <= {((TIEMPOS + 1) * 32){1'bz}};
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Contador de órdenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < ORDENES.count(); i++)
                sd_cuenta[i] <= 8'd0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Inicialización
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            iniciada <= 0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
        end
    end

    // Ordenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            pet_val <= 1'b0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Lectura del valor actual
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            lec_dato <= {32{1'bz}};
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Estado de los bancos
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < BANCOS; i++)
                sd_banco_abierto[i] <= 'b0;
        else begin
            for (int i = 0; i < BANCOS; i++) begin
                if (sd_t_act[i] == -1)
                    sd_banco_abierto[i] <= 8'b1111_0000;
                else
                    sd_banco_abierto[i] <= 8'b0000_0000;
            end
        end
    end

    // Refrescos
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < BANCOS; i++)
                sd_refresco[i] <= -1;
        else begin
            for (int i = 0; i < BANCOS; i++) begin
                if (sd_t_act[i] != -1 && sd_t_act[i] > sd_refresco_ult)
                    sd_refresco[i] <= sd_t_act[i];
            end
            sd_refresco_ult <= sd_refresco[0];
        end
    end

    // Historial de órdenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            sd_historial <= {((TIEMPOS + 1) * 32){1'bz}};
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Contador de órdenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < ORDENES.count(); i++)
                sd_cuenta[i] <= 8'd0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Inicialización
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            iniciada <= 0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
        end
    end

    // Ordenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            pet_val <= 1'b0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Lectura del valor actual
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            lec_dato <= {32{1'bz}};
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Estado de los bancos
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < BANCOS; i++)
                sd_banco_abierto[i] <= 'b0;
        else begin
            for (int i = 0; i < BANCOS; i++) begin
                if (sd_t_act[i] == -1)
                    sd_banco_abierto[i] <= 8'b1111_0000;
                else
                    sd_banco_abierto[i] <= 8'b0000_0000;
            end
        end
    end

    // Refrescos
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < BANCOS; i++)
                sd_refresco[i] <= -1;
        else begin
            for (int i = 0; i < BANCOS; i++) begin
                if (sd_t_act[i] != -1 && sd_t_act[i] > sd_refresco_ult)
                    sd_refresco[i] <= sd_t_act[i];
            end
            sd_refresco_ult <= sd_refresco[0];
        end
    end

    // Historial de órdenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            sd_historial <= {((TIEMPOS + 1) * 32){1'bz}};
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Contador de órdenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            for (int i = 0; i < ORDENES.count(); i++)
                sd_cuenta[i] <= 8'd0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Inicialización
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            iniciada <= 0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
        end
    end

    // Ordenes
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            pet_val <= 1'b0;
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Lectura del valor actual
    always @(posedge clk) begin
        if (rst_n == 1'b0)
            lec_dato <= {32{1'bz}};
        else begin
            for (int i = 0; i < BANCOS; i++)
                sd_t_act[i] <= -1;
            sd_t_reset <= -1;
            sd_refresco_ult <= 0;
            iniciada <= 0;
        end
    end

    // Estado de los bancos
    always @(posedge