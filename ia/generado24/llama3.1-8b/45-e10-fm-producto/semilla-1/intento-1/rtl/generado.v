// fm_producto.v
module fm_producto(
  input  wire clk,
  input  wire rst,
  input  wire [W-1:0] i_ent, q_ent, val_ent,
  output reg signed [W+1:0] val_sal,
  output reg signed [W+1:0] frec
);

// Multiplicador de 16 bits con 2 ciclos de reloj
module multiplicador(
  input  wire clk,
  input  wire rst,
  input  wire signed [15:0] a, b,
  output reg signed [31:0] producto
);
  always @(posedge clk)
    if (rst) producto <= 0;
    else begin
      if (producto[31])
        producto[30:16] <= {a[15], b[15]};
      else
        producto[30:16] <= {a[14:0], b[14:0]};
      producto[15:0] <= a * b;
    end
endmodule

// Etapa 1: I[n-1]·Q[n]
multiplicador multiplicador_1(
  .clk(clk),
  .rst(rst),
  .a(i_ent),
  .b(q_ent),
  .producto(producto_1)
);

// Etapa 2: Q[n-1]·I[n]
multiplicador multiplicador_2(
  .clk(clk),
  .rst(rst),
  .a(q_ent),
  .b(i_ent),
  .producto(producto_2)
);

// Etapa 3: I[n-1]·Q[n] - Q[n-1]·I[n]
reg signed [31:0] producto_1, producto_2;
reg signed [W+1:0] val_sal_reg;

always @(posedge clk)
  if (rst) begin
    producto_1 <= 0;
    producto_2 <= 0;
    val_sal_reg <= 0;
    frec <= 0;
  end else begin
    producto_1 <= producto_1 + producto_1[31:16];
    producto_2 <= producto_2 + producto_2[31:16];
    val_sal_reg <= (producto_1 - producto_2) >> (W-1);
    frec <= (val_ent * val_sal_reg) >> ((W+1)-1);
  end

assign val_sal = val_sal_reg;

endmodule
