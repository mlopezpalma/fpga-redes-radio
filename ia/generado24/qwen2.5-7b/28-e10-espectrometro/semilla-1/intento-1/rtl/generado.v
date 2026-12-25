module espectrometro #(
    parameter N=64,
    parameter W=16,
    parameter L=2
)(input wire clk, rst,
  input wire [W-1:0] ent_val,
  input wire [W-1:0] ent_re,
  input wire [W-1:0] ent_im,
  output reg sal_val,
  output reg [log2(N)-1:0] sal_k,
  output reg [2*W+L-1:0] sal_pot
);
  import fft_28a from "hdl/28a-fft"; // Importa el módulo FFT

  parameter N_LOG = $clog2(N);
  reg [N_LOG-1:0] k;
  wire [W-1:0] re, im;
  wire [2*W+L-1:0] pot;
  reg [2*N_LOG-1:0] ram[N-1:0];
  reg [log2(N)-1:0] cnt;

  // Instancia la FFT
  fft_28a #(.N(N), .W(W)) fft_inst (
    .clk(clk),
    .rst(rst),
    .re(re),
    .im(im),
    .ent_val(ent_val),
    .ent_re(ent_re),
    .ent_im(ent_im)
  );

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      sal_val <= 0;
      k <= 0;
      cnt <= 0;
    end else begin
      // Calcula la potencia |X[k]|² = re² + im²
      pot <= {W{1'b0}} + re * re + im * im;

      if (cnt == N-1) begin
        // Suma los valores en la RAM de N palabras
        reg [2*W+L-1:0] sum;
        sum <= 0;
        for (integer i = 0; i < N; i = i + 1) begin
          sum <= sum + ram[i];
        end

        // Actualiza la RAM con el valor de potencia actual
        ram[k] <= pot;

        if (cnt == (N-1) && (ent_val == 0)) begin
          sal_val <= 1;
          sal_k <= k;
          sal_pot <= sum;
          cnt <= 0;
          k <= k + 1;
        end else begin
          cnt <= cnt + 1;
        end
      end
    end
  end
endmodule
