module c8b10b(
  input  wire        clk,
  input  wire        rst,
  input  wire [7:0]  dato,
  input  wire [1:0]  k,
  output reg [9:0]  cod,
  output reg [1:0]  rd
);

reg [4:0] x;
reg [2:0] y;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    rd <= 0;
    x <= 0;
    y <= 0;
  end else begin
    // Codificador 8b/10b de Widmer y Franaszek
    case ({k, dato[7:5]})
      4'b1101: begin
        x <= dato[4:0];
        y <= dato[2:0];
        rd <= 0;
      end
      default: begin
        // Desequilibrio en RD−
        if (x == 17 || x == 18 || x == 20) begin
          x <= A7;
          y <= {A7[1:0], 1'b0};
          rd <= 0;
        end else if (y == 3 && k == 1) begin
          // Desequilibrio en RD+
          x <= A7;
          y <= {A7[1:0], 1'b0};
          rd <= 1;
        end else begin
          x <= dato[4:0];
          y <= dato[2:0];
        end
      end
    endcase

    // Complementa el desequilibrio en RD+
    if (rd == 1) begin
      case ({x, y})
        5'b101011, 5'b110111, 5'b100111, 5'b010111: x <= ~x;
        default: ;
      endcase
    end

    // Decodificador
    case (cod)
      10'b0000000000: begin
        // Desequilibrio en RD+
        if (y == 3 && k == 1) begin
          rd <= 1;
        end else begin
          rd <= 0;
        end
      end
      default: ;
    endcase

    // Codifica el símbolo
    case ({k, dato[7:5]})
      4'b1101: cod <= {T6[x], T4_K[y]};
      default: cod <= {T6[x], T4_D[y]};
    endcase
  end
end

// Decodificador (ROM)
reg [10:0] dec_tabla [1023:0];
initial begin
  for (int i = 0; i < 1024; i++) begin
    int w;
    assign w = palabra_rom(i);
    dec_tabla[i] = {w[10], w[9], w[8], w[7], w[6], w[5], w[4], w[3], w[2], w[1], w[0]};
  end
end

// Decodificador (ROM)
wire [10:0] dec_cod;
reg [1:0] dec_rd;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    dec_cod <= 11'b00000000000;
    dec_rd <= 2'b00;
  end else begin
    // Decodificador
    case ({k, dato[7:5]})
      4'b1101: begin
        dec_cod <= {dec_tabla[dato][10], dec_tabla[dato][9]};
        dec_rd <= 0;
      end
      default: begin
        // Desequilibrio en RD+
        if (y == 3 && k == 1) begin
          dec_cod <= {dec_tabla[K28_6][10], dec_tabla[K28_6][9]};
          dec_rd <= 1;
        end else begin
          dec_cod <= {dec_tabla[dato][10], dec_tabla[dato][9]};
        end
      end
    endcase

    // Compara el resultado con la ROM
    if (dec_cod != cod) begin
      $error("Error en el decodificador: %b != %b", dec_cod, cod);
    end
  end
end

// Decodifica el símbolo
reg [1:0] err_cod;
reg [1:0] err_disp;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    err_cod <= 2'b00;
    err_disp <= 2'b00;
  end else begin
    // Decodificador
    case ({k, dato[7:5]})
      4'b1101: begin
        err_cod <= 0;
        err_disp <= 0;
      end
      default: begin
        // Desequilibrio en RD+
        if (y == 3 && k == 1) begin
          err_cod <= 1;
          err_disp <= 0;
        end else begin
          err_cod <= 0;
          err_disp <= 0;
        end
      end
    endcase

    // Compara el resultado con la ROM
    if (err_cod != dec_rd || err_disp != rd) begin
      $error("Error en el decodificador: %b != %b", {err_cod, err_disp}, {dec_rd, rd});
    end
  end
end

// Codifica el símbolo
reg [9:0] cod_val;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    cod_val <= 1;
  end else begin
    // Codificador
    case ({k, dato[7:5]})
      4'b1101: begin
        cod_val <= 0;
      end
      default: ;
    endcase

    // Compara el resultado con la ROM
    if (cod != dec_cod) begin
      $error("Error en el codificador: %b != %b", cod, dec_cod);
    end
  end
end
