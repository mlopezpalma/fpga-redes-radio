module udp_tx(
    input  clk,
    input  rst,
    output txd,
    output tx_en,
    output ocupado,

    // GMII
    output [7:0] dir_out,
    output [7:0] dato_out,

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

// cabeceras y carga
reg [7:0] carga [0:63];

always @(posedge clk) begin
    if (rst || envia && !ocupado_in) begin
        for (int i = 0; i < 64; i++) begin
            carga[i] <= 0;
        end
    end else if (estado == 2) begin
        ident <= ident + 1;
    end else if (estado == 3) begin
        dir_out <= ident;
        dato_out <= carga[ident];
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

// ocupado
reg ocupado_reg;

always @(posedge clk) begin
    if (rst) begin
        ocupado_reg <= 0;
    end else if (envia && !ocupado_in) begin
        ocupado_reg <= 1;
    end else if (!envia && ocupado_in) begin
        ocupado_reg <= 0;
    end
end

// GMII
reg [7:0] txd_reg;
reg tx_en_reg;

always @(posedge clk) begin
    if (rst || envia && !ocupado_in) begin
        txd_reg <= PREAMBULO[0];
        tx_en_reg <= 1;
    end else if (estado == 2) begin
        txd_reg <= SFD;
        tx_en_reg <= 1;
    end else if (estado == 3) begin
        txd_reg <= carga[ident];
        tx_en_reg <= 1;
    end else if (estado == 4) begin
        txd_reg <= fcs[crc32];
        tx_en_reg <= 1;
    end
end

assign txd = txd_reg;
assign tx_en = tx_en_reg;

// control
reg escribe_reg;
reg envia_reg;

always @(posedge clk) begin
    if (rst || envia && !ocupado_in) begin
        escribe_reg <= 0;
        envia_reg <= 0;
        ocupado_reg <= 0;
    end else if (!envia && ocupado_in) begin
        escribe_reg <= 0;
        envia_reg <= 0;
        ocupado_reg <= 0;
    end else if (envia && !ocupado_in) begin
        escribe_reg <= 1;
        envia_reg <= 1;
        ocupado_reg <= 1;
    end
end

// carga y hueco
reg [15:0] hueco;

always @(posedge clk) begin
    if (rst || envia && !ocupado_in) begin
        for (int i = 0; i < 64; i++) begin
            carga[i] <= 0;
        end
        hueco <= 12;
    end else if (escribe_reg) begin
        for (int i = 0; i < 64; i++) begin
            if (i == ident) begin
                carga[ident] <= dato_out;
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
assign crc32 = envia ? crc32 + 1 : 0;

// ocupado
assign ocupado = ocupado_reg;

endmodule
