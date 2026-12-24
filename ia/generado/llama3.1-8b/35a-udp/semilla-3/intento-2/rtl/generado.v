module udp_tx(
  input clk,
  input rst,
  output tx_en,
  output [7:0] txd
);

parameter LONG = 64;
parameter HUECO = 12;
parameter LATENCIA = 2;

reg [7:0] dato;
reg dir;
reg escribe;
reg envia;
reg ocupado;

reg [31:0] ident;
reg [15:0] carga;
reg [23:0] crc32;

always @(posedge clk) begin
  if (rst) begin
    dato <= 8'd0;
    dir <= 8'd0;
    escribe <= 1'b0;
    envia <= 1'b0;
    ocupado <= 1'b0;
    ident <= 32'd0;
    carga <= 16'd0;
    crc32 <= 24'd0;
  end else begin
    // Escribir datos en la trama
    if (escribe) begin
      dato <= dir ? carga[7:0] : 8'd0;
      dir <= dir + 1;
      if (dir == LONG - 1) begin
        escribe <= 1'b0;
      end
    end

    // Calcular CRC-32
    if (envia && crc32 == 24'd0) begin
      crc32 <= {crc32[15:0], crc32[23:16], 8'd0};
    end

    // Enviar trama
    if (envia) begin
      ocupado <= 1'b1;
      for (int i = LATENCIA; i < LONG + HUECO - LATENCIA; i++) begin
        txd <= crc32[23:16];
        crc32 <= {crc32[15:0], crc32[31:24]};
        if (i == LATENCIA) begin
          ident <= 1;
        end else if (i == LONG + HUECO - LATENCIA) begin
          envia <= 1'b0;
        end
      end
    end

    // Comprobar si se debe enviar la trama
    if (!envia && !ocupado) begin
      if (dato != 8'd0 || dir != LONG) begin
        envia <= 1'b1;
      end else if (crc32 == RESIDUO) begin
        ident <= ident + 1;
        dato <= 8'd0;
        dir <= 8'd0;
        escribe <= 1'b1;
      end
    end

    // Actualizar ocupado y tx_en
    if (envia) begin
      ocupado <= 1'b1;
      tx_en <= 1'b1;
    end else begin
      ocupado <= 1'b0;
      tx_en <= 1'b0;
    end
  end
end

// Entradas de configuración
parameter MAC_DST = 16'hFFFF_FFFF;
parameter MAC_SRC = 16'h20000030; // Corregido
parameter PUERTO_SRC = 16'd30000;
parameter PUERTO_DST = 16'd30001; // Corregido

// Constantes del CRC-32
parameter RESIDUO = 24'dDEBB20E3; // Corregido

endmodule
