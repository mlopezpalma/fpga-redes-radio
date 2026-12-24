// Medidor del HC-SR04 (solución del ejercicio 10 del capítulo 40).
// Dispara 10 µs cada 60 ms, cuenta los ciclos de eco y da d = N·M·2^-S mm.
module ultrasonidos #(
  parameter T_DISP  = 270,              // ciclos de disparo (10 µs a 27 MHz)
  parameter PERIODO = 1620000,          // ciclos entre disparos (60 ms)
  parameter TMAX    = 675000,           // eco más largo (25 ms): fuera de alcance
  parameter M       = 6659,             // mm por ciclo · 2^S (20 °C, 27 MHz)
  parameter S       = 20
) (
  input  wire        clk,
  input  wire        rst,
  input  wire        eco,               // patilla ECHO (asíncrona)
  output reg         disparo,           // patilla TRIG
  output reg         val_sal,           // un ciclo: distancia nueva
  output reg  [15:0] dist_mm            // 0xFFFF: sin eco
);
  reg  [1:0]  sinc;                     // sincronizador de dos biestables
  reg         e_ant;
  reg  [20:0] t;                        // tiempo dentro del periodo
  reg  [19:0] n;                        // ciclos de eco
  wire        e = sinc[1];
  wire [35:0] prod = n * M + (36'd1 << (S - 1));
  wire [15:0] mm   = (prod[35:S] > 16'hFFFE) ? 16'hFFFE : prod[S+15:S];

  always @(posedge clk) begin
    sinc    <= {sinc[0], eco};
    e_ant   <= e;
    val_sal <= 1'b0;
    if (rst) begin
      t <= 0;  n <= 0;  disparo <= 1'b0;
    end else begin
      t       <= (t == PERIODO - 1) ? 21'd0 : t + 1'b1;
      disparo <= (t < T_DISP);
      if (e && !e_ant)
        n <= 1;                         // flanco de subida: empieza
      else if (e && n != TMAX)
        n <= n + 1'b1;                  // cuenta hasta TMAX
      if (!e && e_ant) begin            // flanco de bajada: distancia
        dist_mm <= (n == TMAX) ? 16'hFFFF : mm;
        val_sal <= 1'b1;
      end
    end
  end
endmodule
