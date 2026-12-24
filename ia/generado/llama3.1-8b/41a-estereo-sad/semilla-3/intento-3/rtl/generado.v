module estereo_sad #(parameter ANCHO=160, BPP=8, D=16) (
  input clk,
  input rst,

  // entradas
  input val_e,      // ciclo de píxel (val e = 1)
  input sof_e,      // primer píxel de la imagen (sof e = 1)
  input [BPP-1:0] izq_e, // píxel izquierdo
  input [BPP-1:0] der_e, // píxel derecho

  // salidas
  output dentro_s,
  output reg [15:0] disp_s,
  output reg [31:0] sad_s,

  output sof_s
);

reg [2:0] d;
reg [1:0] fila;
reg [BPP-1:0] izq, der;

assign sof_s = sof_e & val_e;

always @(posedge clk) begin
  if (rst) begin
    d <= 'b0;
    fila <= 'b0;
    izq <= 'b0;
    der <= 'b0;
  end else if (val_e) begin
    izq <= izq_e;
    der <= der_e;

    // calcular ventana 3x3 y SAD
    casez (fila)
      2'd2: begin
        d <= {izq[1], der[1]};
      end
      default: begin
        if (!izq[0] || !der[0]) begin
          d <= 'b0;
        end else if (d < D) begin
          d <= d + 1'd1;
        end else begin
          d <= D'd16; // máximo posible
        end
      end
    endcase

    // calcular SAD y disparidad
    casez (fila)
      2'd2: begin
        sad_s <= {izq[0], der[0]};
        disp_s <= izq[1] - der[1];
      end
      default: begin
        if (!izq[0] || !der[0]) begin
          sad_s <= 'b0;
          disp_s <= 'b0;
        end else if (d < D) begin
          // calcular SAD de la ventana 3x3 centrada en (y - 1, x - 1)
          casez ({fila, d})
            2'd2: sad_s <= {izq[0], der[0]};
            default: sad_s <= izq[d] + der[D-d-1];
          endcase

          // calcular disparidad
          if (d < D) begin
            disp_s <= izq[D-d-1] - der[D-d-1];
          end else begin
            disp_s <= 'b0;
          end
        end
      end
    endcase

    fila <= fila + 1'd1;

    // dentro: la ventana cae en la imagen si y >= 2 y x >= D+1
    within_s <= (fila > 2) & (d >= D+1);
  end
end

reg within_s;
assign dentro_s = within_s;

// ventana3x3 de hdl/28a-sobel con BPP = 16
wire [15:0] ventana3x3_izq, ventana3x3_der;
assign ventana3x3_izq = ventana3x3(izq_e[BPP-1:0], der_e[BPP-1:0]);
assign ventana3x3_der = ventana3x3(der_e[BPP-1:0], izq_e[BPP-1:0]);

// ventana 3x3 de hdl/28a-sobel con BPP = 16
module ventana3x3 (
  input [BPP-1:0] izq, der,
  output reg [15:0] ventana_izq, ventana_der
);

reg [1:0] r, c;

always @(posedge clk) begin
  casez (r)
    2'd0: begin
      casez (c)
        2'd0: ventana_izq <= izq[BPP-1:0];
        default: ventana_izq <= 'b0;
      endcase
    end
    default: begin
      if (!izq[0] || !der[0]) begin
        ventana_izq <= 'b0;
      end else begin
        casez (r)
          2'd1: begin
            casez (c)
              2'd0: ventana_izq <= izq[D-1:BPP-8];
              default: ventana_izq <= 'b0;
            endcase
          end
          default: begin
            if (D < r) begin
              // calcular SAD de la ventana w x w que termina en (y, x)
              casez ({r, c})
                2'd2: ventana_izq <= izq[D-1:BPP-8];
                default: ventana_izq <= izq[r-c-1:BPP-(r-c-1)];
              endcase
            end else begin
              ventana_izq <= 'b0;
            end
          end
        endcase
      end
    end
  endcase

  casez (r)
    2'd0: begin
      casez (c)
        2'd0: ventana_der <= der[BPP-1:0];
        default: ventana_der <= 'b0;
      endcase
    end
    default: begin
      if (!izq[0] || !der[0]) begin
        ventana_der <= 'b0;
      end else begin
        casez (r)
          2'd1: begin
            casez (c)
              2'd0: ventana_der <= der[D-1:BPP-8];
              default: ventana_der <= 'b0;
            endcase
          end
          default: begin
            if (D < r) begin
              // calcular SAD de la ventana w x w que termina en (y, x)
              casez ({r, c})
                2'd2: ventana_der <= der[D-1:BPP-8];
                default: ventana_der <= der[r-c-1:BPP-(r-c-1)];
              endcase
            end else begin
              ventana_der <= 'b0;
            end
          end
        endcase
      end
    end
  endcase

  r <= r + 1'd1;

  casez (r)
    2'd0: c <= c + 1'd1;
    default: c <= D < r ? c + 1'd1 : 'b0;
  endcase
end

endmodule
