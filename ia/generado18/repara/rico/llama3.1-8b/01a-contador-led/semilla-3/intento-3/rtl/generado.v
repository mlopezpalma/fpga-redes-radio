module led_respira #(parameter N = 25, parameter W = 8) (
  input  logic clk,
  input  logic rst,
  output logic [N-1:0] cuenta,
  output logic led_parpadeo,
  output logic led_respira
);

  // Contador libre de N bits
  reg [N-1:0] cuenta_reg;

  always @(posedge clk) begin
    if (rst) begin
      cuenta_reg <= 0;
    end else begin
      cuenta_reg <= cuenta_reg + 1;
    end
  end

  // Salidas registradas
  assign led_parpadeo = (cuenta_reg >> (N-1)) & 1;

  always_comb begin
    logic [W-1:0] brillo_val;
    if ((cuenta_reg[N-1]) & 1)
      brillo_val = ~((cuenta_reg >> (N-W-2)) & ((1 << W) - 1));
    else
      brillo_val = (cuenta_reg >> (N-W-2)) & ((1 << W) - 1);
    logic [W-1:0] cuenta_less_brillo;
    for (int i=0; i<W; i++) begin
      cuenta_less_brillo[i] = (cuenta_reg[W-1-i] < brillo_val[W-1-i]);
    end
    led_respira = |cuenta_less_brillo;
  end

endmodule
