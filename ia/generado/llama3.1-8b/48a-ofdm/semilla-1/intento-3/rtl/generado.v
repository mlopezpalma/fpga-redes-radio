// ofdm_tx.v

module ofdm_tx #(
  parameter A = 16384,
  parameter AP = 23170
) (
  input clk,
  input rst_n,
  input [31:0] d, // datos QPSK Gray ±A
  output reg[31:0] y_k // salida de la IFFT (ahora es una reg)
);

// instanciar ifft64
ifft64 #(.M(64)) ifft_i (
  .clk(clk),
  .rst(rst_n), // corregido rst_n a rst
  .din(d_in), // entrada de la IFFT
  .dout(y_k) // salida de la IFFT
);

// trama de 80 ciclos
reg [31:0] subportadora;
reg [3:0] k;
reg [2:0] t;

always @(posedge clk)
begin
  if (t < 64)
    begin
      subportadora = d[(k * 4 + 1) - 1];
      case (k)
        7: subportadora = subportadora + AP;
        21: subportadora = subportadora - AP;
        43: subportadora = subportadora + AP;
        57: subportadora = subportadora - AP;
        default: subportadora = 0;
      endcase
      d_in <= {subportadora, 32'h0}; // corregido a una asignación de valor
    end
  else
    begin
      ent_val = 0; // prefijo de 16 ciclos
      if (t == 64)
        begin
          y_k = 0;
          for (int i = 48; i <= 63; i++)
            begin
              d_in <= {y_k[i * 4 + 1], 32'h0};
              // leer de la BRAM
              case (i)
                48: y_k[i * 4 + 1] <= bram[0];
                49: y_k[i * 4 + 1] <= bram[1];
                50: y_k[i * 4 + 1] <= bram[2];
                51: y_k[i * 4 + 1] <= bram[3];
                52: y_k[i * 4 + 1] <= bram[4];
                53: y_k[i * 4 + 1] <= bram[5];
                54: y_k[i * 4 + 1] <= bram[6];
                55: y_k[i * 4 + 1] <= bram[7];
                56: y_k[i * 4 + 1] <= bram[8];
                57: y_k[i * 4 + 1] <= bram[9];
                58: y_k[i * 4 + 1] <= bram[10];
                59: y_k[i * 4 + 1] <= bram[11];
                60: y_k[i * 4 + 1] <= bram[12];
                61: y_k[i * 4 + 1] <= bram[13];
                62: y_k[i * 4 + 1] <= bram[14];
                63: y_k[i * 4 + 1] <= bram[15];
              endcase
            end
        end
    end
end

// BRAM de 2 × 64 palabras
reg [31:0] bram [15:0];

always @(posedge clk)
begin
  if (t < 16)
    begin
      bram[t * 4 + 1] <= d[(k * 4 + 1) - 1];
    end
end

// contador de ciclos
reg [7:0] t_cnt;

always @(posedge clk)
begin
  if (rst_n == 0)
    begin
      t_cnt <= 8'h00;
    end
  else
    begin
      t_cnt <= t_cnt + 1;
      if (t_cnt == 80)
        begin
          t_cnt <= 8'h00;
        end
    end
end

// salida de la trama
reg [31:0] y_k_out;

always @(posedge clk)
begin
  if (t >= 64)
    begin
      y_k_out = y_k;
    end
end

endmodule
