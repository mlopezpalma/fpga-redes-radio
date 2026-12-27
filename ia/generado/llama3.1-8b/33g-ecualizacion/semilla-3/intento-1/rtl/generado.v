module ecualizacion(
    input clk,
    input rst,           // síncrono, activo alto
    output val_e,
    output sof_e,
    output [7:0] pix_e,
    output listo_e,

    input modo,
    output tabla_we,
    output [7:0] tabla_dir,
    output [7:0] tabla_dato,
    output val_s,
    output sof_s,
    output [7:0] pix_s,
    output fin
);

// Constantes
parameter ANCHO = 160;
parameter ALTO = 120;
parameter S = 24;

// Nivel de bits para el histograma
localparam N = ANCHO * ALTO;

// Registros del núcleo
reg [7:0] tabla_dato_reg;
reg [7:0] pix_s_reg;
reg val_s_reg;
reg sof_s_reg;
reg fin_reg;

// Registros de la tabla activa y el histograma
reg [N-1:0] hist;
reg [(ANCHO*ALTO)-1:0] t_act; // tabla activa

// Constantes para la conversión a coma fija
localparam K = 255 * (1 << S) + N / 2;

reg listo_e_reg;

initial begin
    // Reset
    hist <= 'b0;
    t_act <= 'b0;
    pix_s_reg <= 'b0;
    tabla_dato_reg <= 'b0;
    val_s_reg <= 'b0;
    sof_s_reg <= 'b0;
    fin_reg <= 'b0;
end

always @(posedge clk) begin
    if (rst) begin
        // Reset
        hist <= 'b0;
        t_act <= 'b0;
        pix_s_reg <= 'b0;
        tabla_dato_reg <= 'b0;
        val_s_reg <= 'b0;
        sof_s_reg <= 'b0;
        fin_reg <= 'b0;
    end else begin
        // Procesamiento del píxel actual
        if (val_e) begin
            // Leer el píxel y actualizar el histograma
            hist[pix_e] <= hist[pix_e] + 1;

            // Actualizar la tabla activa con el nuevo píxel
            t_act[pix_e] <= pix_s_reg;
        end

        // Procesamiento de la salida del núcleo
        if (val_s) begin
            // Leer el valor actual de la tabla activa
            pix_s <= t_act[pix_e];

            // Actualizar el registro de salida
            pix_s_reg <= pix_s;

            // Actualizar el registro de valores de salida
            val_s_reg <= 1;
        end

        // Procesamiento del fin del núcleo
        if (fin) begin
            // Fin del recorrido de la tabla activa
            fin_reg <= 0;

            // Cambiar la tabla activa (solo en modo 0)
            if (modo == 0) begin
                t_act <= tabla_ecualiza(hist, S);
            end

            // Actualizar el registro de salida del núcleo
            listo_e <= 1;
        end else begin
            // No hay fin del recorrido de la tabla activa
            fin_reg <= 0;

            // Procesamiento de la tabla activa
            if (modo == 0) begin
                // Actualizar el registro de salida del núcleo
                listo_e <= 1;

                // Recorrer las casillas del histograma y actualizar la tabla activa
                for (int k = ANCHO*ALTO-1; k >= 0; k--) begin
                    // Leer el valor actual del histograma
                    uint[7:0] h_k = hist[k];

                    // Actualizar el registro de salida del núcleo
                    listo_e <= 1;

                    // Actualizar el registro de valores de salida
                    val_s_reg <= 1;

                    // Actualizar la tabla activa con el nuevo valor
                    t_act[k] <= min(255, (h_k * K + (1 << (S-1))) >> S);

                    // Borrar la casilla actual del histograma
                    hist[k] <= 0;
                end

                // Cambiar la tabla activa
                t_act <= tabla_ecualiza(hist, S);
            end else if (modo == 1) begin
                // No cambiar la tabla activa
                listo_e <= 0;

                // Actualizar el registro de salida del núcleo
                val_s_reg <= 0;
            end

            // Procesamiento de la carga de la tabla inactiva en modo 0
            if (modo == 0) begin
                // Leer el valor actual de la tabla activa
                uint[7:0] t_act_k = t_act[tabla_dir];

                // Actualizar el registro de salida del núcleo
                listo_e <= 1;

                // Actualizar el registro de valores de salida
                val_s_reg <= 1;

                // Actualizar la tabla activa con el nuevo valor
                t_act[tabla_dir] <= min(255, (hist[tabla_dir] * K + (1 << (S-1))) >> S);
            end

            // Procesamiento de la carga de la tabla inactiva en modo 1
            if (modo == 1) begin
                // Leer el valor actual de la tabla activa
                uint[7:0] t_act_k = t_act[tabla_dir];

                // Actualizar el registro de salida del núcleo
                listo_e <= 0;

                // Actualizar el registro de valores de salida
                val_s_reg <= 0;

                // Actualizar la tabla activa con el nuevo valor
                t_act[tabla_dir] <= tabla_dato;
            end

            // Procesamiento de la carga de la tabla inactiva en modo 1
            if (modo == 1) begin
                // Leer el valor actual de la tabla activa
                uint[7:0] t_act_k = t_act[tabla_dir];

                // Actualizar el registro de salida del núcleo
                listo_e <= 0;

                // Actualizar el registro de valores de salida
                val_s_reg <= 0;

                // Actualizar la tabla activa con el nuevo valor
                t_act[tabla_dir] <= tabla_dato;
            end

            // Procesamiento del píxel siguiente
            if (sof_e) begin
                sof_s <= 1;
            end else begin
                sof_s <= 0;

                // Leer el valor actual de la tabla activa
                uint[7:0] t_act_k = t_act[pix_e];

                // Actualizar el registro de salida del núcleo
                listo_e <= 1;

                // Actualizar el registro de valores de salida
                val_s_reg <= 1;
            end

            // Procesamiento de la tabla activa en modo 0
            if (modo == 0) begin
                // Leer el valor actual del histograma
                uint[7:0] h_k = hist[pix_e];

                // Actualizar el registro de salida del núcleo
                listo_e <= 1;

                // Actualizar el registro de valores de salida
                val_s_reg <= 1;

                // Actualizar la tabla activa con el nuevo valor
                t_act[pix_e] <= min(255, (h_k * K + (1 << (S-1))) >> S);

                // Borrar la casilla actual del histograma
                hist[pix_e] <= 0;
            end

            // Procesamiento de la tabla activa en modo 1
            if (modo == 1) begin
                // Leer el valor actual de la tabla activa
                uint[7:0] t_act_k = t_act[pix_e];

                // Actualizar el registro de salida del núcleo
                listo_e <= 0;

                // Actualizar el registro de valores de salida
                val_s_reg <= 0;

                // Actualizar la tabla activa con el nuevo valor
                t_act[pix_e] <= tabla_dato;
            end

            // Procesamiento del fin del recorrido de la tabla activa en modo 0
            if (modo == 0) begin
                // Fin del recorrido de la tabla activa
                fin <= 1;

                // Cambiar la tabla activa
                t_act <= tabla_ecualiza(hist, S);

                // Actualizar el registro de salida del núcleo
                listo_e <= 0;
            end

            // Procesamiento del fin del recorrido de la tabla activa en modo 1
            if (modo == 1) begin
                // Fin del recorrido de la tabla activa
                fin <= 1;

                // No cambiar la tabla activa
                listo_e <= 0;
            end

            // Procesamiento del fin del recorrido de la tabla activa en modo 0
            if (modo == 0) begin
                // Fin del recorrido de la tabla activa
                fin <= 1;

                // Cambiar la tabla activa
                t_act <= tabla_ecualiza(hist, S);

                // Actualizar el registro de salida del núcleo
                listo_e <= 0;
            end

            // Procesamiento del fin del recorrido de la tabla activa en modo 1
            if (modo == 1) begin
                // Fin del recorrido de la tabla activa
                fin <= 1;

                // No cambiar la tabla activa
                listo_e <= 0;
            end

        end else begin
            // No hay fin del recorrido de la tabla activa
            fin <= 0;

            // Procesamiento de la tabla activa en modo 0
            if (modo == 0) begin
                // Leer el valor actual del histograma
                uint[7:0] h_k = hist[pix_e];

                // Actualizar el registro de salida del núcleo
                listo_e <= 1;

                // Actualizar el registro de valores de salida
                val_s_reg <= 1;

                // Actualizar la tabla activa con el nuevo valor
                t_act[pix_e] <= min(255, (h_k * K + (1 << (S-1))) >> S);

                // Borrar la casilla actual del histograma
                hist[pix_e] <= 0;
            end

            // Procesamiento de la tabla activa en modo 1
            if (modo == 1) begin
                // Leer el valor actual de la tabla activa
                uint[7:0] t_act_k = t_act[pix_e];

                // Actualizar el registro de salida del núcleo
                listo_e <= 0;

                // Actualizar el registro de valores de salida
                val_s_reg <= 0;

                // Actualizar la tabla activa con el nuevo valor
                t_act[pix_e] <= tabla_dato;
            end

        end
    end else begin
        // No hay fin del recorrido de la tabla activa
        fin <= 0;

        // Procesamiento de la tabla activa en modo 0
        if (modo == 0) begin
            // Leer el valor actual del histograma
            uint[7:0] h_k = hist[pix_e];

            // Actualizar el registro de salida del núcleo
            listo_e <= 1;

            // Actualizar el registro de valores de salida
            val_s_reg <= 1;

            // Actualizar la tabla activa con el nuevo valor
            t_act[pix_e] <= min(255, (h_k * K + (1 << (S-1))) >> S);

            // Borrar la casilla actual del histograma
            hist[pix_e] <= 0;
        end

        // Procesamiento de la tabla activa en modo 1
        if (modo == 1) begin
            // Leer el valor actual de la tabla activa
            uint[7:0] t_act_k = t_act[pix_e];

            // Actualizar el registro de salida del núcleo
            listo_e <= 0;

            // Actualizar el registro de valores de salida
            val_s_reg <= 0;

            // Actualizar la tabla activa con el nuevo valor
            t_act[pix_e] <= tabla_dato;
        end

    end
end

// Función para calcular la ecualización del histograma
function uint[7:0] tabla_ecualiza(uint [N-1:0] hist, int S);
begin
    // Calcula la ecualización del histograma
    for (int k = N-1; k >= 0; k--) begin
        // Leer el valor actual del histograma
        uint[7:0] h_k = hist[k];

        // Actualizar el registro de salida del núcleo
        tabla_ecualiza <= min(255, (h_k * K + (1 << (S-1))) >> S);

        // Borrar la casilla actual del histograma
        hist[k] <= 0;
    end

    // Devuelve la ecualización del histograma
    return tabla_ecualiza;
end

// Función para calcular la ecualización del histograma en coma fija
function uint[7:0] tabla_ecualiza_coma_fija(uint [N-1:0] hist, int S);
begin
    // Calcula la ecualización del histograma en coma fija
    for (int k = N-1; k >= 0; k--) begin
        // Leer el valor actual del histograma
        uint[7:0] h_k = hist[k];

        // Actualizar el registro de salida del núcleo
        tabla_ecualiza_coma_fija <= min(255, (h_k * K + (1 << (S-1))) >> S);

        // Borrar la casilla actual del histograma
        hist[k] <= 0;
    end

    // Devuelve la ecualización del histograma en coma fija
    return tabla_ecualiza_coma_fija;
end
