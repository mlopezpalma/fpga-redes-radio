module secded (
  input clk,
  input rst,
  input cod_val,
  input [K-1:0] dato,
  output reg [N-1:0] pal,
  output reg pal_val,
  input dec_val,
  input [N-1:0] recibida,
  output reg [K-1:0] corregido,
  output reg [R-1:0] sindrome,
  output err_simple,
  output err_doble,
  output dec_val_sal
);

parameter K = 64;
parameter R = 7; // menor R con 2^R >= K + R + 1
parameter N = 72; // K + R + 1

reg [K-1:0] d_r;
reg [N-1:0] r_r;
reg cv_r, dv_r;

function es_potencia(p);
input p;
output reg [15:0] resultado;

begin
  resultado[14] = p[14];
  resultado[13] = p[13];
  resultado[12] = p[12];
  resultado[11] = p[11];
  resultado[10] = p[10];
  resultado[9] = p[9];
  resultado[8] = p[8];
  resultado[7] = p[7];
  resultado[6] = p[6];
  resultado[5] = p[5];
  resultado[4] = p[4];
  resultado[3] = p[3];
  resultado[2] = p[2];
  resultado[1] = p[1];
  resultado[0] = p[0];

  if (p > 0 && ((p & (p - 1)) == 0)) begin
    return;
  end

  resultado[14] = 'b1;
end

function calcula_pos();
output reg [15:0] resultado;
reg [15:0] r;
integer cuenta;

begin
  for (p = 3; p < N; p = p + 1) begin
    if (~es_potencia(p)) begin
      r[cuenta] = {16{1'b0}, p};
      cuenta = cuenta + 1;
    end
  end
  resultado = {r[N-1], r[N-2]};
end

function a_bit(c);
input c;
output reg [0:0] resultado;

begin
  if (c) begin
    resultado[0] = 'b1;
  end else begin
    resultado[0] = 'b0;
  end
end

function paridad(v, j);
input [N-1:0] v;
input reg [15:0] j;
output reg [0:0] resultado;

reg a;

begin
  for (p = 1; p < N; p = p + 1) begin
    if ((j[14] == 'b1 && p[14]) || (j[13] == 'b1 && p[13])) begin
      a = ~a ^ v[p];
    end
  end
  resultado[0] = a;
end

always @(posedge clk) begin
  if (rst) begin
    d_r <= {K{1'b0}};
    r_r <= {N{1'b0}};
    cv_r <= 1'b0;
    dv_r <= 1'b0;
  end else begin
    // registros de entrada
    d_r <= dato;
    r_r <= recibida;
    cv_r <= cod_val & ~rst;
    dv_r <= dec_val & ~rst;

    // codificador
    reg [N-1:0] x;
    for (i = 0; i < K; i = i + 1) begin
      x[calcula_pos()[i]] = d_r[i];
    end
    for (j = 0; j < R; j = j + 1) begin
      x[2**j] = paridad(x, {16{1'b1}, j});
    end
    x[0] = ~^x[N-1:1];
    pal <= x;

    // decodificador
    reg [R-1:0] s;
    for (j = 0; j < R; j = j + 1) begin
      s[j] = paridad(r_r, {16{1'b1}, j});
    end
    reg pg, uno, dos;
    pg = ~^r_r;
    uno = pg & a_bit(s[N-1]);
    dos = ((~pg) & a_bit(s[0])) | (pg & a_bit(s >= N));
    reg [N-1:0] a_;
    a_ = r_r;
    if (uno == 1'b1) begin
      a_[to_integer(s)] = ~a_[to_integer(s)];
    end
    for (i = 0; i < K; i = i + 1) begin
      corregido[i] = a_[calcula_pos()[i]];
    end
    sindrome <= s;
    err_simple <= dv_r & uno;
    err_doble <= dv_r & dos;
    if (~rst) begin
      pal_val <= cv_r;
      dec_val_sal <= dv_r;
    end
  end
end

initial begin
  $readmemh("secded.hex", recibida);
end
