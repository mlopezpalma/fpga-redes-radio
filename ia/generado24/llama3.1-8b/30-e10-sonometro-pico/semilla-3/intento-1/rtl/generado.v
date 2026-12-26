module sonometro_pico #(parameter W = 16, K = 12) (
  input  clk,
  input  rst,
  input signed [W-1:0] x,
  output reg signed [W-1:0] nivel,
  output reg signed [W-1:0] pico,
  output reg signed [15:0] nivel_val
);

reg signed [W-1:0] x_reg;
reg signed [2*K-1:0] sum_x2, max_x2;

always @(posedge clk)
begin
  if (rst)
    begin
      x_reg <= #1 {<W{1'b0}};
      sum_x2 <= #1 {<2*K{1'b0}};
      max_x2 <= #1 {<2*K{1'b0}};
    end
  else
    begin
      x_reg <= #1 x;
      for (int i = 0; i < 2**K-1; i++)
        begin
          sum_x2[i+1] <= #1 sum_x2[i] + x_reg*x_reg;
          max_x2[i+1] <= #1 max_x2[i] > (x_reg*x_reg) ? max_x2[i] : (x_reg*x_reg);
        end
    end
end

always @(posedge clk)
begin
  if (rst)
    begin
      nivel <= #1 {<W{1'b0}};
      pico <= #1 {<W{1'b0}};
    end
  else
    begin
     nivel <= #1 a_db(sum_x2[2**K-1], K+2*W-3, 2*K);
      pico <= #1 a_db(max_x2[2**K-1], 2*W-3);
      nivel_val <= #1 (2*(sum_x2[2**K-1] >> W)) - (2**(W-1));
    end
end

// Conversor a dB
function signed [15:0] a_db (
  input  signed [2*K-1:0] s,
  input  integer ofs,
  input  integer a = 2 * W + K
);
  integer e, m;
  begin
    e = s.bit_length() - 1 if (s) else 0;
    norm = (s << (a - 1 - e)) & ((1 << a) - 1) if (s) else 0;
    m = (norm >> (a - 1 - T)) & ((1 << T) - 1);
    lr = (e << F) + tabla()[m] - (ofs << F);
    return (lr * C + (1 << (S-1))) >> S;
  end
endfunction

// Tabla de conversión log2 por el uno más alto y una tabla de 64 entradas con 8 bits fraccionarios.
integer T, F, S, C;
initial begin
  T = 6; // tamanio de la tabla
  F = 8; // número de decimales en la tabla
  S = 16; // número de decimales en el resultado
  C = round(10 * log10(2) * 16 * 2 ** S / 2 ** F);
end

function integer[] tabla (
  input  integer t = T,
  input  integer f = F
);
  begin
    return [for (i=0; i<2**t; i++) round(2**f * log2(1 + (i+0.5) / 2 ** t))];
  end
endfunction

endmodule
