module tmds (
  input clk,
  input rst,
  input de,
  input [1:0] c, // C1 y C0
  input [7:0] d, // Dato de 8 bits
  output reg [9:0] q   // Carácter de salida de 10 bits con q[0] en el bit menos significativo
);
  reg [9:0] q_m;     // Etapa 1: mínimo número de transiciones para q_m
  wire [8:0] q_m_x;  // Etapa 1: XOR o XNOR encadenadas según la norma
  reg [7:0] cnt;    // Cnt con signo, de -8 a 8

  assign q_m_x = (cnt == 4 && d[0]) ? ~(q_m[0]) : ~|q_m;
  always @(posedge clk)
    if (rst) begin
      q <= 'b0;
      cnt <= 'b0;
    end else begin
      // Etapa 1: mínimo número de transiciones para q_m
      q_m[8] <= d[7];
      for (int i = 7; i >= 0; i--) begin
        q_m[i] <= (q_m_x[i+1]) ^ d[i];
      end

      // Etapa 2: inversión de q_m según la disparidad acumulada cnt y la de q_m
      if ((cnt == 8 || cnt == -8) && q_m[7]) begin
        for (int i = 0; i < 8; i++) begin
          q[i] <= ~q_m[i];
        end
      end else if (cnt != 0 && q_m[7]) begin
        for (int i = 0; i < 8; i++) begin
          q[i] <= q_m[i];
        end
      end

      // Actualizar cnt según la disparidad de q_m y el valor actual de cnt
      if (q_m[7]) begin
        cnt <= cnt + (q_m[8] ? -1 : 1);
      end else begin
        cnt <= cnt - (q_m[8] ? 1 : -1);
      end

      // Actualizar q cuando se transmite un carácter de control
      if (!de) begin
        case ({c, d[7]})
          2'b00: q <= 'b1101010100;
          2'b01: q <= 'b0010101011;
          2'b10: q <= 'b0101010100;
          2'b11: q <= 'b1010101011;
        endcase
      end else begin
        // Etapa 1: mínimo número de transiciones para q_m
        q_m[8] <= d[7];
        for (int i = 7; i >= 0; i--) begin
          q_m[i] <= (d[i]) ^ ((q_m[i+1]) ^ d[i]);
        end

        // Etapa 2: inversión de q_m según la disparidad acumulada cnt y la de q_m
        if ((cnt == 8 || cnt == -8) && q_m[7]) begin
          for (int i = 0; i < 8; i++) begin
            q[i] <= ~q_m[i];
          end
        end else if (cnt != 0 && q_m[7]) begin
          for (int i = 0; i < 8; i++) begin
            q[i] <= q_m[i];
          end
        end

        // Actualizar cnt según la disparidad de q_m y el valor actual de cnt
        if (q_m[7]) begin
          cnt <= cnt + (q_m[8] ? -1 : 1);
        end else begin
          cnt <= cnt - (q_m[8] ? 1 : -1);
        end

        // Actualizar q según la disparidad de q_m y el valor actual de cnt
        if ((cnt == 8 || cnt == -8) && q_m[7]) begin
          for (int i = 0; i < 10; i++) begin
            if (i < 8) begin
              q[i] <= ~q_m[i];
            end else begin
              q[i] <= d[i-8];
            end
          end
        end else if (cnt != 0 && q_m[7]) begin
          for (int i = 0; i < 10; i++) begin
            if (i < 8) begin
              q[i] <= q_m[i];
            end else begin
              q[i] <= d[i-8];
            end
          end
        end

        // Actualizar cnt según la disparidad de q_m y el valor actual de cnt
        if (q_m[7]) begin
          cnt <= cnt + (q_m[8] ? -1 : 1);
        end else begin
          cnt <= cnt - (q_m[8] ? 1 : -1);
        end
      end
    end
endmodule
