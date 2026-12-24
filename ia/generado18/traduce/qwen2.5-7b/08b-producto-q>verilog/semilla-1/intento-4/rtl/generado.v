module producto_q #
  ( parameter W = 16, parameter F = 15 )
  (
    input  wire clk,
    input  wire rst,
    input  wire [W-1:0] a,
    input  wire [W-1:0] b,
    output reg  [W-1:0] y
  );
  localparam L = W - F - 1;

  reg [2*L+1:0] p;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      p <= 0;
      y <= 0;
    end else begin
      // etapa 1: producto exacto (un DSP)
      p <= a * b;
      
      // etapa 2: vuelta al formato de salida
      y <= $signed(p[L+L+F-1:0]);
    end
  end
endmodule

module test_producto_q;
  parameter W = 16;
  parameter F = 15;

  reg clk;
  reg rst;
  wire [W-1:0] a;
  wire [W-1:0] b;
  reg [W-1:0] y;

  // Instancia del módulo
  producto_q #(.W(W), .F(F)) uut (
    .clk(clk),
    .rst(rst),
    .a(a),
    .b(b),
    .y(y)
  );

  // Clock generation
  always #5 clk = ~clk;

  initial begin
    // Reset signal
    rst <= 1;
    a <= 0;
    b <= 0;
    #20; // Wait for reset to complete

    rst <= 0;
    a <= 8'h3A; // 58 in decimal
    b <= 8'h46; // 70 in decimal
    #10;

    $display("a = %d, b = %d, y = %d", a, b, y);
    
    // Add more test cases as needed
    #100;
    $finish;
  end

endmodule
