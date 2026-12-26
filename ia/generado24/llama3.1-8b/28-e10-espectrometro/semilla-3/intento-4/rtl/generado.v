module espectrometro #(parameter N = 64, W = 16, L = 2) (
  input  wire clk,
  input  wire rst,
  input  wire [W-1:0] ent_val,
  input  wire [W-1:0] ent_re,
  input  wire [W-1:0] ent_im,

  output reg [(W*2 + L - 1):0] sal_pot,
  output reg [$clog2(N)-1:0] sal_k,

  output reg [W-1:0] sal_val
);

  // Instancia de la FFT de 28 bits
  fft #(.N(N), .W(W)) fft_inst (
    .clk(clk),
    .rst(rst),
    .ent_val(ent_val),
    .ent_re(ent_re),
    .ent_im(ent_im),

    .sal_k(sal_k),
    .sal_pot(sal_pot)
  );

  // RAM de N palabras para acumular los espectros
  reg [N-1:0] ram [(W*2 + L - 1):0];

  // Variable para contar las tramas completas
  reg [L-1:0] contador_tramas;

  // Símbolo de sincronización para la salida del espectro acumulado
  reg sal_acumulado = 1'b0;

  always @(posedge clk) begin
    if (rst) begin
      ram <= '{default_nettype none};
      contador_tramas <= L'd0;
      sal_acumulado <= 1'b0;
    end else begin
      // Actualizar el valor de la trama actual en la RAM
      for (int i = 0; i < N; i++) begin
        if (ent_val[i] != ram[i][W-1:0]) begin
          // Si ha habido un cambio, actualizar la suma del espectro acumulado
          sal_pot[W*2 + L - 1:W] <= sal_pot[W*2 + L - 1:W] + {ram[i][W-1:0], ram[i][W-1:0]};
        end
      end

      // Contar las tramas completas y actualizar el espectro acumulado
      if (contador_tramas < L) begin
        contador_tramas <= contador_tramas + 1;
      end else begin
        sal_acumulado <= 1'b1;
        for (int i = 0; i < N; i++) begin
          // Actualizar la suma del espectro acumulado en la RAM
          ram[i][W*2 + L - 1:W] <= {ram[i][W-1:0], ram[i][W-1:0]};
        end
      end

      // Sincronizar la salida del espectro acumulado cada 2^L tramas
      if (sal_acumulado) begin
        sal_val <= $signed(sal_pot[W*2 + L - 1:W]);
        sal_acumulado <= 1'b0;
      end
    end
  end

endmodule // espectrometro
