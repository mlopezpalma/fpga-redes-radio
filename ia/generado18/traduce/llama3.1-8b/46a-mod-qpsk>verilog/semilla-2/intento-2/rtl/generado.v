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
  xi <= mapa(d[1]) when toma else 2'b00;
  xq <= mapa(d[0]) when toma else 2'b00;
end

initial begin
  $readmemh("rrc_tx.hex", coef_i);
  $readmemh("rrc_tx.hex", coef_q);
end

wire [23:0] coef_i, coef_q;

always @(posedge clk)
begin
  if (rst == 1'b1) begin
    coef_i <= {25{1'b0}};
    coef_q <= {25{1'b0}};
  end
  else begin
    // calcular la salida del filtro
    reg [15:0] y_int;
    reg [7:0] frac;

    if (run == 1'b1) begin
      y_int = {16{1'b0}};

      for (int i = 0; i < 25; i++) begin
        if (coef_i[i] == 1'b1) begin
          frac <= (frac + coef_i[i]) >> 8;
        end
      end

      // calcular la salida del filtro
      y_int <= {16{1'b0}};
      for (int i = 0; i < 16; i++) begin
        if (i < 8) begin
          y_int[i] = frac[7];
        end
        else begin
          y_int[i] = 1'b0;
        end
      end

      // calcular la salida del filtro Q
      coef_q <= {25{1'b0}};
      for (int i = 0; i < 25; i++) begin
        if (coef_q[i] == 1'b1) begin
          frac <= (frac + coef_q[i]) >> 8;
        end
      end

      // calcular la salida del filtro Q
      y_int <= {16{1'b0}};
      for (int i = 0; i < 16; i++) begin
        if (i < 8) begin
          y_int[i] = frac[7];
        end
        else begin
          y_int[i] = 1'b0;
        end
      end

    end
  end
end

assign i = y_int;
assign q = y_int;

endmodule
