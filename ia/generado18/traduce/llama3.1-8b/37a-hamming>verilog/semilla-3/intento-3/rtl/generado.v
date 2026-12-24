module secded (
  input  clk,
  input  rst,
  input  cod_val,
  input  [K-1:0] dato,
  output [N-1:0] pal,
  output pal_val,
  input  dec_val,
  input  [N-1:0] recibida,
  output [K-1:0] corregido,
  output [R-1:0] sindrome,
  output err_simple,
  output err_doble,
  output dec_val_sal
);

parameter K = 64;
parameter R = 7;      // menor R con 2^R >= K + R + 1
parameter N = 72;     // K + R + 1

reg [K-1:0] d_r;
reg [N-1:0] r_r;
reg cv_r, dv_r;

function es_potencia(p);
input p;
output es_potencia;
es_potencia = (p > 0 && ((p << 15) | ~((p - 1) & (p - 1))) == 0);
endfunction

function calcula_pos();
input K;
output [K-1:0] posiciones_t;
posiciones_t pos;
integer i, cuenta;
for (i = 3; i < N; i++) begin
  if (!es_potencia(i)) begin
    pos[cuenta] = i;
    cuenta = cuenta + 1;
  end
end
return pos;
endfunction

reg [N-1:0] pal;
wire [R-1:0] s;

always @(posedge clk) begin
  if (rst == 1'b1)
    begin
      d_r <= '0;
      r_r <= '0;
      cv_r = 0;
      dv_r = 0;
    end
  else
    begin
      // codificador
      reg [N-1:0] x;
      for (int i = K - 1; i >= 0; i--) begin
        x[calcula_pos()[i]] = dato[i];
      end
      for (int j = R - 1; j >= 0; j--) begin
        x[1 << j] = paridad(x, j);
      end
      x[0] = ^x[N-1:1];
      pal <= x;

      // decodificador
      s = '0;
      for (int j = R - 1; j >= 0; j--) begin
        s[j] = paridad(r_r, j);
      end

      reg [N-1:0] a;
      reg uno, dos;
      a = r_r;
      uno = (r_r & (s < N)) | (~r_r & (s != 0));
      dos = dv_r & ((~r_r) & (s == 0) | (r_r & (s >= N)));
      if (uno)
        begin
          a[unsigned'(s)] <= ~a[unsigned'(s)];
        end

      for (int i = K - 1; i >= 0; i--) begin
        corregido[i] = a[calcula_pos()[i]];
      end

      sindrome <= s;
      err_simple <= dv_r & uno;
      err_doble <= dv_r & dos;

      pal_val <= cv_r;
      dec_val_sal <= dv_r;
    end
end

function paridad(v, j);
input [N-1:0] v;
input natural j;
output paridad;
reg a;
for (int p = 1; p < N; p++) begin
  if ((p << 15) & (j)) begin
    a = a ^ v[p];
  end
end
paridad = a;
endfunction

always @(posedge clk) begin
  cv_r <= cod_val && ~rst;
  dv_r <= dec_val && ~rst;
end

reg [N-1:0] x;

initial begin
  $readmemh("archivo.hex", x);
end

endmodule
