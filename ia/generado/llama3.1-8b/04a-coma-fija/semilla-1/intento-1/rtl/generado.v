// Módulo con la función de multiplicación en coma fija
module coma_fija(
  input  wire clk,
  input  wire rst_n,

  // Entradas
  input  signed [WA-1:0] a,     // a = Q·.FA (bits fraccionarios)
  input  signed [WB-1:0] b,     // b = Q·.FB (bits fraccionarios)
  input  wire [3:0] modo,       // modo de redondeo (truncar, al más cercano con empates hacia arriba,
                                // convergente con empates a la par, empates lejos de cero)
  input  wire sat,              // saturación al máximo o mínimo

  // Salidas
  output signed [WO-1:0] y,     // producto en coma fija (bits fraccionarios)
  output reg desb               // desbordado (1 si el resultado no cabe en WO bits)
);

// Constantes
localparam WA = 16;
localparam FA = 15;
localparam WB = 16;
localparam FB = 15;
localparam WO = 16;
localparam FO = 15;

// Registros de latencia
reg [LATENCIA:0] val_ent_a, val_ent_b, val_ent_mod, val_ent_sat;
reg [LATENCIA:0] val_sal_y, val_sal_desb;

always @(posedge clk) begin
  // Registro de entrada
  if (rst_n == 1'b0) begin
    val_ent_a <= 'x;
    val_ent_b <= 'x;
    val_ent_mod <= 'x;
    val_ent_sat <= 'x;
  end else begin
    val_ent_a[2:0] <= a;
    val_ent_b[2:0] <= b;
    val_ent_mod <= modo;
    val_ent_sat <= sat;
  end

  // Registro de salida
  if (rst_n == 1'b0) begin
    val_sal_y <= 'x;
    val_sal_desb <= 'x;
  end else begin
    case (val_ent_a[2:0])
      3'd3: val_sal_y[WO-1:0] <= {val_ent_b[FO+FA-1:FO], val_ent_a[FB+WB-1:FB]};
      default: val_sal_y[WO-1:0] <= 'x;
    endcase
    case (val_ent_mod)
      4'd0: val_sal_desb <= 1'b0; // truncar
      4'd1: val_sal_desb <= 1'b0; // al más cercano con empates hacia arriba
      4'd2: val_sal_desb <= 1'b0; // convergente con empates a la par
      4'd3: val_sal_desb <= 1'b0; // empates lejos de cero
    endcase
  end

  // Salidas
  y[WO-1:0] <= val_sal_y[WO-1:0];
  desb <= val_sal_desb;
end

// Función de multiplicación en coma fija
function [FO+FA-1:0] redondea (
  input signed [WA-1:0] a,
  input signed [WB-1:0] b,
  input wire [3:0] modo,
  input signed [FO+FA-1:0] k
);
  case (modo)
    4'd0: begin
      // Truncar
      redondea <= {k[FO+FA-1:FO], a[FB+WB-1:FB]};
    end
    4'd1: begin
      // Al más cercano con empates hacia arriba
      redondea <= {k[FO+FA-1:FO],
                   (a[FB+WB-1:FB] + (1 << k)) >> k};
    end
    4'd2: begin
      // Convergente con empates a la par
      redondea <= {k[FO+FA-1:FO], b[FB+WB-1:FB]};
    end
    4'd3: begin
      // Empates lejos de cero
      redondea <= {k[FO+FA-1:FO],
                   (b[FB+WB-1:FB] - (1 << k)) >> k};
    end
  endcase
endfunction

function [WO-1:0] ajusta (
  input signed [WO-1:0] s,
  input wire sat
);
  case (sat)
    1'b0: begin
      // No saturar
      ajusta <= s;
    end
    default: begin
      // Saturar al máximo o mínimo
      ajusta <= ((s > 0) ? {WO{1'b1}} : {WO{-1'b1}});
    end
  endcase
endfunction

// Función de multiplicación en coma fija
function [WO-1:0] multiplica (
  input signed [WA-1:0] a,
  input signed [WB-1:0] b,
  input wire [3:0] modo,
  input wire sat,
  output reg desb
);
  // Redondear producto
  localparam K = FA + FB - FO;
  multiplica <= {redondea(a, b, modo, K)[FO+FA-1:FO],
                 a[FB+WB-1:FB] * b[FB+WB-1:FB]};
  
  // Ajustar producto
  desb <= (multiplica < -1 << (WO-1) || multiplica > (1 << (WO-1)) - 1);
  multiplica <= ajusta(multiplica, sat);
endfunction

// Comportamiento del módulo
always @(posedge clk) begin
  case (val_ent_a[2:0])
    LATENCIA'd3: begin
      // Salida con latencia de 3 ciclos
      y[WO-1:0] <= val_sal_y[WO-1:0];
      desb <= val_sal_desb;
    end
    default: begin
      // Calcular producto con multiplicación en coma fija
      multiplica(val_ent_a, val_ent_b, val_ent_mod, val_ent_sat, WA, FA, WB, FB, WO, FO);
      y[WO-1:0] <= multiplica;
      desb <= (multiplica < -1 << (WO-1) || multiplica > (1 << (WO-1)) - 1);
    end
  endcase
end

endmodule
