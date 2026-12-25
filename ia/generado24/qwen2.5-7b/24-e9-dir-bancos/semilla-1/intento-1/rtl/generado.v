module sdram_bancos(
    input wire clk,
    output reg pet_val,
    output reg pet_listo,
    output reg pet_esc,
    output reg [23:0] pet_dir,
    output reg [31:0] pet_dato,
    input wire pet_mas,
    input wire lec_val,
    output reg [31:0] lec_dato
);

parameter BANCOS = 4;
parameter FILAS = 2048;
parameter COLUMNAS = 256;
parameter ANCHO = 32;

reg [23:0] fila, columna, banco;
reg [23:0] activa[BANCOS];
reg [31:0] t_act[BANCOS], t_pre[BANCOS], t_esc[BANCOS];
reg [31:0] t_ref, t_mrs, t_lec;
reg precargado;

initial begin
    fila = 0;
    columna = 0;
    banco = 0;
    for (int i = 0; i < BANCOS; i = i + 1) begin
        activa[i] = -1;
        t_act[i] = -1;
        t_pre[i] = -1;
        t_esc[i] = -1;
    end
    t_ref = -1;
    t_mrs = -1;
    t_lec = -1;
    precargado = 0;
end

always @(posedge clk) begin
    if (pet_val) begin
        case ({pet_esc, pet_mas})
            2'b00: begin
                // NOP
            end
            2'b01: begin
                if (precargado && fila < FILAS) begin
                    for (int i = 0; i < BANCOS; i = i + 1) begin
                        if (activa[i] == fila) begin
                            t_pre[i] = $time;
                            activa[i] = -1;
                            precargado = 0;
                            break;
                        end
                    end
                end else if (!precargado && fila < FILAS) begin
                    for (int i = 0; i < BANCOS; i = i + 1) begin
                        if (activa[i] == -1) begin
                            activa[i] = fila;
                            t_pre[i] = $time;
                            break;
                        end
                    end
                end
            end
            2'b10: begin
                if (precargado && fila < FILAS && banco < BANCOS && columna < COLUMNAS) begin
                    int dir = (fila * COLUMNAS + columna) * BANCOS + banco;
                    lec_dato = $random & 32'hFFFFFFFF; // Simulate read from memory
                    t_lec = $time;
                end else if (!precargado && fila < FILAS && banco < BANCOS && columna < COLUMNAS) begin
                    int dir = (fila * COLUMNAS + columna) * BANCOS + banco;
                    lec_dato = 32'h5A5A5A5A; // Default value for uninitialised memory
                    t_lec = $time;
                end
            end
            default: begin
                // NOP
            end
        endcase
    end else if (lec_val) begin
        lec_dato = 32'h5A5A5A5A; // Default value for uninitialised memory
    end
end

always @(posedge clk) begin
    if ($time > t_ref + p.tREFI + 10) begin
        for (int i = 0; i < BANCOS; i = i + 1) begin
            activa[i] = -1;
            t_pre[i] = -1;
            t_esc[i] = -1;
        end
        precargado = 0;
        t_ref = $time;
    end
end

endmodule
