module mac(
  input  wire       clk,
  input  wire [1:0] clr_en, // Cambiado a clr_en para reflejar la señal combinada
  input  wire [15:0] a, b,
  output reg [39:0] acc,
  output reg        val
);

  // Registro de acumulador con signo
  reg signed [39:0] producto;

  always @(posedge clk) begin
    if (clr_en[1]) begin
      acc <= 0;
      val <= 0;
    end else begin
      if (clr_en[0]) begin
        producto = a * b;
        acc <= producto;
        val <= 1;
      end else begin
        if (~val) begin
          acc <= {40{1'b1}} + acc - (1 << 40);
        end
        val <= 1;
      end
    end
  end

endmodule
