module ecualizacion #(parameter ANCHO = 160, ALTO = 120, S = 24)(
    input clk,
    input rst,
    output logic val_e,
    output logic sof_e,
    output logic [7:0] pix_e,
    output logic listo_e,
    input logic modo,
    output logic tabla_we,
    output logic [7:0] tabla_dir,
    output logic [7:0] tabla_dato,
    output logic val_s,
    output logic sof_s,
    output logic [7:0] pix_s,
    output logic fin
);

logic signed [S-1:0] K;
logic signed [31:0] C[256];
logic signed [31:0] T[256];

// BRAM para el histograma
reg signed [31:0] h [256];

// BRAM para la tabla activa
reg signed [7:0] t_active [256];

// Registros de píxel actual y siguiente
logic signed [7:0] pix_actual;
logic signed [7:0] pix_siguiente;

// Control del recorrido del histograma
logic [3:0] recorrido;
logic fin_recorrido;

always_comb begin
    // Cálculo de K
    K = ((255 << S) + (ANCHO * ALTO / 2)) / (ANCHO * ALTO);

    // Actualización del histograma
    for (int i = 0; i < ANCHO * ALTO; i++) begin
        h[pix_actual] += 1;
    end

    // Cálculo de la tabla ecualizada
    if (modo == 0) begin
        for (int k = 0; k <= recorrido; k++) begin
            C[k] = 0;
            for (int j = 0; j < k; j++) begin
                C[k] += h[j];
            end
        end

        // Actualización de la tabla activa
        for (int k = 0; k <= recorrido; k++) begin
            t_active[k] = min(255, ((C[k] * K + (1 << (S - 1))) >> S));
        end
    end else if (modo == 1) begin
        // Carga de la tabla programada
        for (int i = 0; i < ANCHO * ALTO; i++) begin
            t_active[pix_actual] = tabla_dato;
        end
    end

    // Actualización del registro de píxel siguiente
    pix_siguiente = t_active[pix_actual];
end

// Comportamiento en función del estado actual
always_comb begin
    case (recorrido)
        4'd0: begin
            // Inicio del recorrido: inicialización de los registros
            listo_e = 1;
            val_e = 0;
            sof_e = 0;
            pix_e = 0;
            tabla_we = 0;
            tabla_dir = 0;
            tabla_dato = 0;
        end
        default begin
            // Recorrido en curso: actualización de los registros
            listo_e = 1;
            val_s = 1;
            sof_s = (recorrido == ANCHO * ALTO - 1);
            pix_s = t_active[pix_actual];
            tabla_we = 0;
            tabla_dir = recorrido;
            tabla_dato = C[recorrido];
        end
    endcase

    // Fin del recorrido: actualización de los registros y reseteo
    if (recorrido == ANCHO * ALTO - 1) begin
        listo_e = 0;
        fin_recorrido = 1;
    end else begin
        fin_recorrido = 0;
    end

    // Cambio de tabla: actualización de los registros
    if (modo == 0 && recorrido == ANCHO * ALTO - 1) begin
        for (int k = 0; k < 256; k++) begin
            t_active[k] = k;
        end
    end

    // Fin del proceso: reseteo de los registros
    if (fin_recorrido == 1 || modo == 1) begin
        fin = 1;
    end else begin
        fin = 0;
    end
end

// Comportamiento en función del estado actual
always_ff @(posedge clk) begin
    // Actualización de los registros
    if (rst == 1) begin
        recorrido <= 'd0;
        pix_actual <= 'd0;
        fin_recorrido <= 0;
    end else begin
        case (recorrido)
            4'd0: begin
                // Inicio del recorrido: inicialización de los registros
                listo_e <= 1;
                val_e <= 0;
                sof_e <= 0;
                pix_e <= 0;
                tabla_we <= 0;
                tabla_dir <= 0;
                tabla_dato <= 0;
            end
            default begin
                // Recorrido en curso: actualización de los registros
                listo_e <= 1;
                val_s <= 1;
                sof_s <= (recorrido == ANCHO * ALTO - 1);
                pix_s <= t_active[pix_actual];
                tabla_we <= 0;
                tabla_dir <= recorrido;
                tabla_dato <= C[recorrido];
            end
        endcase

        // Fin del recorrido: actualización de los registros y reseteo
        if (recorrido == ANCHO * ALTO - 1) begin
            listo_e <= 0;
            fin_recorrido <= 1;
        end else begin
            fin_recorrido <= 0;
        end

        // Cambio de tabla: actualización de los registros
        if (modo == 0 && recorrido == ANCHO * ALTO - 1) begin
            for (int k = 0; k < 256; k++) begin
                t_active[k] <= k;
            end
        end

        // Fin del proceso: reseteo de los registros
        if (fin_recorrido == 1 || modo == 1) begin
            fin <= 1;
        end else begin
            fin <= 0;
        end

        // Incremento del recorrido
        if (listo_e == 1 && sof_s == 0) begin
            recorrido <= recorrido + 1;
            pix_actual <= (recorrido < ANCHO * ALTO - 1) ? recorrido : 0;
        end

        // Fin del proceso: reseteo de los registros
        if (fin_recorrido == 1 || modo == 1) begin
            fin <= 1;
        end else begin
            fin <= 0;
        end
    end
end

// Comportamiento en función del estado actual
always_ff @(posedge clk) begin
    // Actualización de los registros
    if (rst == 1) begin
        recorrido <= 'd0;
        pix_actual <= 'd0;
        fin_recorrido <= 0;
    end else begin
        case (recorrido)
            4'd0: begin
                // Inicio del recorrido: inicialización de los registros
                listo_e <= 1;
                val_e <= 0;
                sof_e <= 0;
                pix_e <= 0;
                tabla_we <= 0;
                tabla_dir <= 0;
                tabla_dato <= 0;
            end
            default begin
                // Recorrido en curso: actualización de los registros
                listo_e <= 1;
                val_s <= 1;
                sof_s <= (recorrido == ANCHO * ALTO - 1);
                pix_s <= t_active[pix_actual];
                tabla_we <= 0;
                tabla_dir <= recorrido;
                tabla_dato <= C[recorrido];
            end
        endcase

        // Fin del recorrido: actualización de los registros y reseteo
        if (recorrido == ANCHO * ALTO - 1) begin
            listo_e <= 0;
            fin_recorrido <= 1;
        end else begin
            fin_recorrido <= 0;
        end

        // Cambio de tabla: actualización de los registros
        if (modo == 0 && recorrido == ANCHO * ALTO - 1) begin
            for (int k = 0; k < 256; k++) begin
                t_active[k] <= k;
            end
        end

        // Fin del proceso: reseteo de los registros
        if (fin_recorrido == 1 || modo == 1) begin
            fin <= 1;
        end else begin
            fin <= 0;
        end

        // Incremento del recorrido
        if (listo_e == 1 && sof_s == 0) begin
            recorrido <= recorrido + 1;
            pix_actual <= (recorrido < ANCHO * ALTO - 1) ? recorrido : 0;
        end

        // Fin del proceso: reseteo de los registros
        if (fin_recorrido == 1 || modo == 1) begin
            fin <= 1;
        end else begin
            fin <= 0;
        end
    end
end
