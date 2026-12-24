// Codificador Widmer y Franaszek (1983)
module c8b10b (
  input clk,
  input rst,

  // Entrada del byte de datos
  input [7:0] dato,

  // Entrada del bit K
  input k,

  // Salida del símbolo codificado
  output reg [9:0] cod,

  // Salida del valor RD tras el símbolo (RD− o RD+)
  output reg rd,
  output reg [1:0] cod_rd,

  // Entrada de la disparidad acumulada
  input dec_ent_val,

  // Entrada del símbolo a decodificar
  input [9:0] dec_ent,

  // Salida del byte decodificado
  output reg [7:0] dec_dato,

  // Salida del bit K decodificado
  output reg k_dec,

  // Salida del error de código
  output err_cod,

  // Salida del error de disparidad
  output err_disp
);

// Sub-bloque desequilibrado (D.x.y)
reg [3:0] sub_des;

// Comenzamos con la disparidad acumulada RD− tras el reset
always @(posedge clk or posedge rst) begin
  if (rst) begin
    rd <= 0;
  end else begin
    // Desequilibrio en el sub-bloque desequilibrado
    sub_des[3:0] <= {sub_des[2:0], dato[4]};
    // Completamos el sub-bloque desequilibrado
    case ({dato[7:5], dato[4]})
      3'b011: begin
        sub_des[3:0] <= ~sub_des[3:0];
      end
      default: ;
    endcase

    // RD+ si el sub-bloque desequilibrado es desequilibrado o D.07
    rd <= (sub_des[3] ^ sub_des[2]) | (dato[7] == 1);

    // Completamos el símbolo codificado
    case ({k, dato[4]})
      5'b00001: begin
        cod[9:6] <= {rd, sub_des[2], sub_des[3]};
        cod[5:0] <= A7;
      end
      default: ;
    endcase

    // RD tras el símbolo (RD− o RD+)
    case ({k, dato[4]})
      5'b00001: begin
        cod_rd <= rd;
      end
      default: ;
    endcase
  end
end

// Completamos la salida del símbolo codificado
always @(posedge clk or posedge rst) begin
  if (rst) begin
    cod[9:0] <= 0;
  end else begin
    // K.28.y o D.x.P7
    case ({k, dato[4]})
      5'b00111: begin
        cod[8:6] <= {rd, sub_des[2], sub_des[3]};
        cod[5:0] <= T4_K[dato[7]];
      end
      default: ;
    endcase

    // K.28.y o D.x.P7 (completamos la salida del símbolo)
    case ({k, dato[4]})
      5'b00111: begin
        cod_rd[1] <= rd;
      end
      default: ;
    endcase
  end
end

// Completamos la salida del símbolo codificado (RD tras el símbolo)
always @(posedge clk or posedge rst) begin
  if (rst) begin
    cod_rd[0] <= 0;
  end else begin
    // K.28.y o D.x.P7
    case ({k, dato[4]})
      default: ;
    endcase

    // D.x.P7 (completamos la salida del símbolo)
    case ({k, dato[4]})
      default: ;
    endcase
  end
end

// Decodificador
reg [3:0] err_cod_reg;
reg [3:0] err_disp_reg;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    dec_dato <= 0;
    k_dec <= 0;
    err_cod_reg <= 0;
    err_disp_reg <= 0;
  end else begin
    // Completamos la salida del símbolo codificado
    case ({dec_ent[9:8], dec_ent_val})
      2'b00: begin
        dec_dato <= dec_ent[7:0];
        k_dec <= dec_ent[8];
        err_cod_reg <= 1;
        err_disp_reg <= 0;
      end
      default: ;
    endcase

    // Completamos la salida del símbolo codificado (RD tras el símbolo)
    case ({dec_ent[9:8], dec_ent_val})
      2'b00: begin
        err_disp_reg <= dec_ent[9];
      end
      default: ;
    endcase

    // Actualizar errores
    err_cod <= err_cod_reg;
    err_disp <= err_disp_reg;
  end
end

// Definición de A7 y T4_K
reg [3:0] A7;
reg [3:0] T4_K;

initial begin
  // Valor inicial de A7
  A7 <= 4'b0111;

  // Valor inicial de T4_K
  for (int i = 0; i < 8; i++) begin
    case (i)
      0: T4_K[3] <= 1;
      1: T4_K[2] <= 1;
      2: T4_K[1] <= 1;
      3: T4_K[0] <= 1;
      default: ;
    endcase
  end
end

endmodule
