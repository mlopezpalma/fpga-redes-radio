module udp_tx(
    input  clk,
    input  rst,
    output txd,
    output tx_en,
    output ocupado,

    // GMII
    output [7:0] dir,
    output [7:0] dato,

    // control
    input  escribe,
    input  envia,
    input  ocupado_in
);

reg [3:0] ident;
reg [1:0] estado;
reg [15:0] crc32;

// reglas de transición para el estado
always @(posedge clk) begin
    if (rst) begin
        estado <= 0;
        crc32 <= 0;
    end else if (envia && !ocupado_in) begin
        estado <= 1; // preámbulo
        crc32 <= 0;
    end else if (estado == 1) begin
        estado <= 2; // SFD y cabeceras
        crc32 <= 0;
    end else if (estado == 2) begin
        estado <= 3; // carga
        crc32 <= 0;
    end else if (estado == 3) begin
        estado <= 4; // FCS
        crc32 <= crc32 + 1;
    end
end

// preámbulo
always @(posedge clk) begin
    if (rst || envia && !ocupado_in) begin
        txd <= PREAMBULO[0];
        tx_en <= 1;
        dir <= 0;
        dato <= 0;
    end else if (estado == 2) begin
        txd <= SFD;
        tx_en <= 1;
        dir <= 0;
        dato <= 0;
    end else if (estado == 3) begin
        txd <= carga[ident];
        tx_en <= 1;
        dir <= ident;
        dato <= carga[ident];
    end else if (estado == 4) begin
        txd <= fcs[crc32];
        tx_en <= 1;
        dir <= crc32;
        dato <= fcs[crc32];
    end
end

// cabeceras y carga
always @(posedge clk) begin
    if (rst || envia && !ocupado_in) begin
        ident <= 0;
    end else if (estado == 2) begin
        ident <= ident + 1;
    end else if (estado == 3) begin
        dir <= ident;
        dato <= carga[ident];
    end
end

// FCS
always @(posedge clk) begin
    if (rst || envia && !ocupado_in) begin
        crc32 <= 0;
    end else if (estado == 4) begin
        crc32 <= crc32 + 1;
    end
end

// ocupado
always @(posedge clk) begin
    if (rst) begin
        ocupado <= 0;
    end else if (envia && !ocupado_in) begin
        ocupado <= 1;
    end else if (!envia && ocupado_in) begin
        ocupado <= 0;
    end
end

// GMII
always @(posedge clk) begin
    if (rst || envia && !ocupado_in) begin
        txd <= PREAMBULO[0];
        tx_en <= 1;
        dir <= 0;
        dato <= 0;
    end else if (estado == 2) begin
        txd <= SFD;
        tx_en <= 1;
        dir <= 0;
        dato <= 0;
    end else if (estado == 3) begin
        txd <= carga[ident];
        tx_en <= 1;
        dir <= ident;
        dato <= carga[ident];
    end else if (estado == 4) begin
        txd <= fcs[crc32];
        tx_en <= 1;
        dir <= crc32;
        dato <= fcs[crc32];
    end
end

// control
always @(posedge clk) begin
    if (rst || envia && !ocupado_in) begin
        escribe <= 0;
        envia <= 0;
        ocupado <= 0;
    end else if (!envia && ocupado_in) begin
        escribe <= 0;
        envia <= 0;
        ocupado <= 0;
    end else if (envia && !ocupado_in) begin
        escribe <= 1;
        envia <= 1;
        ocupado <= 1;
    end
end

// carga y hueco
reg [7:0] carga [0:63];
reg [15:0] hueco;

always @(posedge clk) begin
    if (rst || envia && !ocupado_in) begin
        for (int i = 0; i < 64; i++) begin
            carga[i] <= 0;
        end
        hueco <= 12;
    end else if (escribe) begin
        for (int i = 0; i < 64; i++) begin
            if (i == dir) begin
                carga[dir] <= dato;
            end else begin
                carga[i] <= 0;
            end
        end
    end else if (!envia && ocupado_in) begin
        for (int i = 0; i < 64; i++) begin
            carga[i] <= 0;
        end
        hueco <= 12;
    end
end

// FCS
reg [31:0] fcs [0:3];

always @(posedge clk) begin
    if (rst || envia && !ocupado_in) begin
        for (int i = 0; i < 4; i++) begin
            fcs[i] <= 0;
        end
    end else if (estado == 4) begin
        for (int i = 0; i < 4; i++) begin
            fcs[i] <= fcs[i] + 1;
        end
    end
end

endmodule
