module correlador #(
  parameter LN = 6,
  parameter B  = 8,
  parameter W  = 2 * B + LN
) (
  input clk,
  input rst,
  input val,
  input signed [B-1:0] x,
  output reg signed [W-1:0] y,
  output listo
);

  localparam N = 1 << LN;

  reg [LN-1:0] k;
  reg [B-1:0] c[N-1:0];
  reg [B-1:0] p2;
  reg [W-1:0] accu;

  // Leemos los coeficientes de la ROM
  initial begin
    $readmemh("coef.hex", c);
  end

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      k <= 0;
      accu <= 0;
      listo <= 0;
    end else begin
      if (val) begin
        if (k < N-1) begin
          p2 <= x * c[k];
          k <= k + 1;
          if (k == N-1) begin
            accu <= {accu[W-B-1:0], p2[B-1:0]};
            listo <= 0;
          end else begin
            accu <= {accu[W-B-1:0], 0};
            listo <= 0;
          end
        end else if (k == N) begin
          y <= accu;
          k <= 0;
          listo <= 1;
        end else begin
          p2 <= 0;
          k <= k + 1;
        end
      end else begin
        p2 <= 0;
        k <= k + 1;
      end
    end
  end

endmodule
