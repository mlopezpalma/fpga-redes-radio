module fir_hls(
  input clk,
  input rst, // Sincrono, activo alto
  input [15:0] x_dato,
  input x_valido,
  output logic y_listo,
  output reg signed [15:0] y_dato
);

  reg signed [15:0] h[16];
  reg signed [15:0] linea[16];

  function signed [15:0] coef(input integer k);
    case (k)
      8'd0: coef = -32768;
      8'd1: coef = -32640;
      8'd2: coef = -32512;
      8'd3: coef = -32384;
      8'd4: coef = -32256;
      8'd5: coef = -32128;
      8'd6: coef = -32000;
      8'd7: coef = -31872;
      8'd8: coef = -31744;
      8'd9: coef = -31616;
      8'd10: coef = -31488;
      8'd11: coef = -31360;
      8'd12: coef = -31232;
      8'd13: coef = -31104;
      8'd14: coef = -30976;
      8'd15: coef = -30848;
      default: coef = 0;
    endcase
  endfunction

  // Inicialización de coeficientes
  initial begin
    for (int i = 0; i < 16; i++) begin
      h[i] = coef(i);
    end
  end

  // Procesamiento de la señal de entrada
  always_ff @(posedge clk) begin
    if (rst) begin
      y_dato <= 'b0;
      linea <= '{default: 'd0};
    end else if (x_valido) begin
      linea[15] <= x_dato;
      for (int i = 14; i >= 1; i--) begin
        linea[i] <= linea[i+1];
      end
      y_dato <= (linea[0]*h[0] + linea[1]*h[1] + linea[2]*h[2] + linea[3]*h[3] +
                linea[4]*h[4] + linea[5]*h[5] + linea[6]*h[6] + linea[7]*h[7] +
                linea[8]*h[8] + linea[9]*h[9] + linea[10]*h[10] + linea[11]*h[11] +
                linea[12]*h[12] + linea[13]*h[13] + linea[14]*h[14] + linea[15]*h[15]) >> 15;
      y_listo <= (y_dato >= 'd32767) && (y_dato <= 'd32768);
    end
  end

endmodule
