module udp_tx(
  input clk,
  input rst,
  output txd,
  output tx_en,
  input [7:0] dato,
  input dir,
  input escribe,
  input ocupado,
  input envia
);

reg [31:0] crc;

always @(posedge clk) begin
  if (rst) begin
    crc <= 'h00000000;
  end else if (envia) begin
    for (int i = 0; i < 32; i++) begin
      if ((crc[31 - i] ^ dato[7]) & 1) begin
        crc[30 - i] <= (crc[29 - i] >> 1) ^ 'hedb8_8320;
      end else begin
        crc[30 - i] <= crc[29 - i] >>> 1;
      end
    end
  end
end

reg [7:0] txd_dato;

always @(posedge clk) begin
  if (rst) begin
    txd_dato <= 'h00;
  end else if (escribe && dir == 0) begin
    txd_dato <= dato;
  end
end

reg tx_en_reg;

always @(posedge clk) begin
  if (rst) begin
    tx_en_reg <= 1'b0;
  end else if (envia) begin
    tx_en_reg <= 'b1;
  end
end

reg [7:0] txd_byte;

always @(posedge clk) begin
  if (rst) begin
    txd_byte <= 'h55;
  end else if (tx_en_reg == 1'b1 && txd_dato != 'h00) begin
    txd_byte <= txd_dato;
  end
end

reg [31:0] fcs;

always @(posedge clk) begin
  if (rst) begin
    fcs <= 'h00000000;
  end else if (envia) begin
    for (int i = 0; i < 32; i++) begin
      if ((fcs[31 - i] ^ txd_byte[7]) & 1) begin
        fcs[30 - i] <= (fcs[29 - i] >> 1) ^ 'hedb8_8320;
      end else begin
        fcs[30 - i] <= fcs[29 - i] >>> 1;
      end
    end
  end
end

reg [7:0] txd_fcs;

always @(posedge clk) begin
  if (rst) begin
    txd_fcs <= 'h00;
  end else if (envia && fcs != 'h00000000) begin
    txd_fcs <= {fcs[24], fcs[23:16], fcs[15:8]};
  end
end

reg ocupado;

always @(posedge clk) begin
  if (rst) begin
    ocupado <= 1'b0;
  end else if (envia) begin
    ocupado <= 1'b1;
  end else if (!envia) begin
    ocupado <= 1'b0;
  end
end

reg [7:0] txd_hueco;

always @(posedge clk) begin
  if (rst) begin
    txd_hueco <= 'h00;
  end else if (tx_en_reg == 1'b1 && envia != 1'b1) begin
    txd_hueco <= 'h12;
  end
end

reg [7:0] ocupado_dato;

always @(posedge clk) begin
  if (rst) begin
    ocupado_dato <= 'h00;
  end else if (!envia && ocupado != 1'b0) begin
    ocupado_dato <= ocupado;
  end
end

reg [7:0] txd_final;

always @(posedge clk) begin
  if (rst) begin
    txd_final <= 'h00;
  end else if (envia && !tx_en_reg) begin
    txd_final <= txd_dato;
  end
end

assign txd = tx_en_reg ? txd_byte : txd_final;

assign tx_en = envia ? 1'b1 : 1'b0;

endmodule
