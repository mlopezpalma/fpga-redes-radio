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

always @(posedge clk) begin
  if (rst_n == 1'b0) begin
    y <= 'x;
    desb <= 'x;
  end else begin
    case (a[2:0])
      3'd3: begin
        // Salida con latencia de 3 ciclos
        y <= {b[FO+FB-1:FO], a[WB+FA-1:WB]};
      end
      default: begin
        // Redondear producto
        localparam K = FA + FB - FO;
        case (modo)
          4'd0: begin
            // Truncar
            y <= {b[K-1:FO], a[WB+FB-1:WB]};
          end
          4'd1: begin
            // Al más cercano con empates hacia arriba
            y <= {(a[WB+FB-1:WB] + (1 << K)) >> K};
          end
          4'd2: begin
            // Convergente con empates a la par
            y <= {b[K-1:FO]};
          end
          4'd3: begin
            // Empates lejos de cero
            y <= {(b[K-1:FO] - (1 << K)) >> K};
          end
        endcase

        // Ajustar producto
        case (sat)
          1'b0: begin
            // No saturar
            y <= y;
          end
          default: begin
            // Saturar al máximo o mínimo
            y <= ((y > 0) ? {WO{1'b1}} : {WO{-1'b1}});
          end
        endcase

        desb <= (y < -1 << (WO-1) || y > (1 << (WO-1)) - 1);
      end
    endcase
  end
end

// Constante de latencia
localparam LATENCIA = 3;

endmodule
