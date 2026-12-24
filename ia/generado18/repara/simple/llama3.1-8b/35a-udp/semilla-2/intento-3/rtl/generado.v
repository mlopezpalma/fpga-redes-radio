module udp_tx(
  input clk,
  input rst,
  output reg txd,
  output reg tx_en,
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

reg [7:0] txd_hueco;

always @(posedge clk) begin
  if (rst) begin
    txd_hueco <= 'h00;
  end else if (tx_en_reg == 1'b1 && envia != 1'b1) begin
    txd_hueco <= 'h12;
  end
end

reg [7:0] tx_dato;

always @(posedge clk) begin
  if (rst) begin
    tx_dato <= 'h00;
  end else if (envia) begin
    tx_dato <= txd_byte;
  end
end

wire tx_en_wire = tx_en_reg;

assign txd = tx_dato;
assign tx_en = tx_en_wire;

reg [7:0] crc_paralelo;
always @(posedge clk) begin
  if (rst) begin
    crc_paralelo <= 'h00000000;
  end else if (envia) begin
    crc_paralelo[0] <= crc[0];
    crc_paralelo[1] <= crc[1];
    crc_paralelo[2] <= crc[2];
    crc_paralelo[3] <= crc[3];
  end
end

reg [7:0] txd_crc;

always @(posedge clk) begin
  if (rst) begin
    txd_crc <= 'h00;
  end else if (envia && crc_paralelo != 'h00000000) begin
    txd_crc <= {crc_paralelo[3], crc_paralelo[2:0]};
  end
end

always @(posedge clk) begin
  if (rst) begin
    tx_en <= 1'b0;
  end else if (envia) begin
    tx_en <= 'b1;
  end
end

reg [7:0] txd_hueco_reg;

always @(posedge clk) begin
  if (rst) begin
    txd_hueco_reg <= 'h00;
  end else if (envia && tx_en_wire == 1'b1 && envia != 1'b1) begin
    txd_hueco_reg <= 'h12;
  end
end

always @(posedge clk) begin
  if (rst) begin
    txd <= 'b0;
  end else if (envia) begin
    txd <= tx_en_wire & ~tx_dato[7];
  end
end

endmodule
