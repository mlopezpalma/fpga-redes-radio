module coma_fija(
  input  logic       clk,
  input  logic [WA-1:0] a,
  input  logic [WB-1:0] b,
  input  logic        modo,
  input  logic        sat,
  input  logic        rst,
  output logic [WO-1:0] y,
  output logic        desb
);

// Definición de constantes
parameter WA = 16;
parameter FA = 15;
parameter WB = 16;
parameter FB = 15;
parameter WO = 16;
parameter FO = 15;

// Registros
reg [WA+WB-1:0] producto;
reg [FA+FB-FO-1:0] desvio;
reg [WO-1:0] ajustado;
reg [WO-1:0] y_salida;
reg [1:0] modo_int;
reg [1:0] sat_int;

// Comportamiento
always @(posedge clk)
  if (rst) begin
    producto <= '0;
    desvio <= '0;
    ajustado <= '0;
    modo_int <= '0;
    sat_int <= '0;
  end
  else begin
    modo_int <= modo;
    sat_int <= sat;

    // Calculo del producto
    producto <= a * b;

    // Determinación del desvío y la salida
    if (modo == TRUNCAR) begin
      ajustado <= producto[WA+WB-1:WA+WB-FO];
    end else if (modo == ARRIBA) begin
      case (producto[FA+FB-FO])
        0: ajustado <= producto[FA+FB-FO];
        1: ajustado <= producto[FA+FB-FO] + (1 << FA+FB-FO-1);
        default: ajustado <= producto[FA+FB-FO] - (1 << FA+FB-FO-1);
      endcase
    end else if (modo == CONVERGENTE) begin
      case (producto[FA+FB-FO])
        0: ajustado <= producto[FA+FB-FO];
        1: ajustado <= producto[FA+FB-FO] + (1 << FA+FB-FO-1);
        default: ajustado <= producto[FA+FB-FO] - (1 << FA+FB-FO-1);
      endcase
    end else if (modo == LEJOS) begin
      case (producto[FA+FB-FO])
        0: ajustado <= producto[FA+FB-FO];
        1: ajustado <= producto[FA+FB-FO] + (1 << FA+FB-FO-1);
        default: ajustado <= producto[FA+FB-FO] - (1 << FA+FB-FO-1);
      endcase
    end

    // Ajuste de la salida
    if (sat) begin
      case (modo_int)
        TRUNCAR: y_salida <= ajustado;
        ARRIBA: y_salida <= ajustado[WO-1];
        CONVERGENTE: y_salida <= ajustado[WO-1];
        LEJOS: y_salida <= ajustado[WO-1];
      endcase
    end else begin
      case (modo_int)
        TRUNCAR: y_salida <= ajustado;
        ARRIBA: y_salida <= ajustado[WO-1];
        CONVERGENTE: y_salida <= ajustado[WO-1];
        LEJOS: y_salida <= ajustado[WO-1];
      endcase
    end

    // Desbordamiento
    if (y_salida > (1 << WO - 1)) begin
      desb <= '1;
    end else begin
      desb <= '0;
    end

    // Salidas
    y <= {y_salida, producto[WA+WB-FO-1:WO]};
  end

endmodule
