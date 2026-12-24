module mod_qpsk (
  input clk,
  input rst,
  input [1:0] d,
  output pide,
  output signed [15:0] i,
  output signed [15:0] q,
  output iq_val
);

parameter L = 4; // muestras por símbolo

reg run, xv, toma;
reg [3:0] ph;
wire [1:0] xi, xq;

function mapa(b);
input b;
output signed [1:0];
begin
  if (b == 1'b1) begin
    return -2'd1;
  end
  else begin
    return 2'd1;
  end
end

assign pide = toma;

always @(posedge clk)
begin
  if (rst == 1'b1) begin
    run <= 1'b0; ph <= 4'd0; xv <= 1'b0;
  end
  else begin
    run <= 1'b1; xv <= run;
    if (run == 1'b1) begin
      ph <= (ph == L-1 ? 4'd0 : ph + 1);
    end
  end

  // mapeo Gray en el ciclo del símbolo; ceros en los L-1 siguientes
  xi <= mapa(d[1]) when toma else {2'b00};
  xq <= mapa(d[0]) when toma else {2'b00};
end

initial begin
  $readmemh("rrc_tx.hex", coef_i);
  $readmemh("rrc_tx.hex", coef_q);
end

fir_ts u_i (
  .clk(clk),
  .rst(rst),
  .x(xi),
  .x_val(xv),
  .y(i),
  .y_val(iq_val)
);

fir_ts u_q (
  .clk(clk),
  .rst(rst),
  .x(xq),
  .x_val(xv),
  .y(q),
  .y_val(1'b0) // no se usa la salida y_val en este módulo
);

reg [23:0] coef_i;
reg [23:0] coef_q;

endmodule

module fir_ts (
  input clk,
  input rst,
  input [1:0] x,
  input x_val,
  output signed [15:0] y,
  output y_val
);

parameter N = 25; // número de coeficientes del filtro
parameter WX = 2; // anchura de la entrada (bits)
parameter WC = 18; // anchura de los coeficientes (bits)
parameter FRAC = 4; // número de bits de fracción en la salida
parameter WA = 21; // anchura de la salida (bits)
parameter WO = 16; // anchura de la salida (bits)
parameter SIMETRICO = 1; // filtro simétrico o no
parameter COEF = "rrc_tx.hex"; // archivo con los coeficientes del filtro

reg [N-1:0] coef;

initial begin
  $readmemh(COEF, coef);
end

wire [WX-1:0] x_shifted;
assign x_shifted = {x[WX-2], x};

always @(posedge clk)
begin
  if (rst == 1'b1) begin
    y <= {WA{1'b0}};
  end
  else begin
    // calcular la salida del filtro
    reg [FRAC-1:0] frac;
    frac = coef[0];
    for (int i = 1; i < N; i++) begin
      if (coef[i][WC-1] == 1'b1) begin
        frac += coef[i][WC-1:FRAC+1] << FRAC;
      end
    end

    // calcular la parte entera de la salida
    reg [WA-1:0] y_int;
    y_int = {WA{1'b0}};
    for (int i = 0; i < WA; i++) begin
      if (i < FRAC) begin
        y_int[i] = frac[FRAC-1];
      end
      else begin
        y_int[i] = 1'b0;
      end
    end

    // calcular la parte fraccionaria de la salida
    reg [WO-1:0] y_frac;
    y_frac = {WO{1'b0}};
    for (int i = 0; i < WO; i++) begin
      if (i >= FRAC) begin
        y_frac[i-FRAC] = frac[FRAC-1];
      end
    end

    // combinar las partes entera y fraccionaria de la salida
    reg [WA+WO-1:0] y_comb;
    y_comb = {y_int, y_frac};
  end
end

assign y = y_comb[WA+:WO];
assign y_val = x_val;

endmodule
