// Tambor de Karplus-Strong (ejercicio 26.10), a partir de 31b: el LFSR
// avanza en cada muestra y su bit 0 cambia el signo de la media.
//   y[n] = ruido                          d muestras tras «pulsa»
//   y[n] = ±g·(y[n-d] + y[n-d+1]) / 2     después, signo al azar
// g sin signo en Q0.16, redondeo al más cercano. Ruido: LFSR de 16 bits.
// Una muestra cada 3 ciclos de clk como mucho. rst no borra la memoria.
module tambor #(
  parameter W  = 16,                    // bits de y
  parameter AW = 10                     // periodo máximo: 2^AW - 1 muestras
) (
  input  wire                 clk,
  input  wire                 rst,
  input  wire                 val_ent,  // toca calcular una muestra
  input  wire                 pulsa,    // con val_ent: empieza una nota
  input  wire        [AW-1:0] d,        // periodo en muestras (2 o más)
  input  wire        [15:0]   g,        // amortiguamiento, Q0.16
  output reg                  val_sal,
  output reg  signed [W-1:0]  y
);
  reg  signed [W-1:0]  mem [0:(1<<AW)-1];  // la cuerda
  reg         [AW-1:0] wp, cuenta;         // escritura; ruido que queda
  reg         [15:0]   lfsr;
  reg  signed [W-1:0]  q, ant;             // y[n-d+1] y y[n-d]
  reg  signed [W-1:0]  ruido;
  reg                  exc;                // esta muestra es de ruido
  reg                  neg;                // cambia el signo de la media
  reg  signed [W+17:0] p;                  // (q + ant)·g: un DSP
  reg                  v1, v2;
  wire        [AW-1:0] ra = wp - d + 1'b1;
  wire signed [W+17:0] pr = (p + (1 <<< 16)) >>> 17;   // ·g/2, redondeado
  wire signed [W-1:0]  yn = exc ? ruido : neg ? -pr[W-1:0] : pr[W-1:0];
  integer i;
  initial for (i = 0; i < (1<<AW); i = i + 1) mem[i] = 0;

  always @(posedge clk) begin               // la BRAM
    if (val_ent) q <= mem[ra];
    if (v2)      mem[wp] <= yn;
  end

  always @(posedge clk) begin
    if (rst) begin
      v1 <= 1'b0;  v2 <= 1'b0;  val_sal <= 1'b0;
      wp <= 0;  cuenta <= 0;  lfsr <= 16'hACE1;  ant <= 0;  exc <= 1'b0;
      neg <= 1'b0;
    end else begin
      v1 <= val_ent;  v2 <= v1;  val_sal <= v2;
      if (val_ent) begin                    // etapa 0: ¿ruido o cuerda?
        exc    <= pulsa || (cuenta != 0);
        cuenta <= pulsa ? d - 1'b1 : (cuenta != 0) ? cuenta - 1'b1 : cuenta;
        ruido  <= $signed(lfsr) >>> 1;
        neg    <= lfsr[0];
        lfsr   <= (lfsr >> 1) ^ (lfsr[0] ? 16'hB400 : 16'h0000);
      end
      if (v1) begin                         // etapa 1: media por g
        p   <= (q + ant) * $signed({1'b0, g});
        ant <= q;
      end
      if (v2) begin                         // etapa 2: y[n] sale
        y  <= yn;
        wp <= wp + 1'b1;
      end
    end
  end
endmodule
