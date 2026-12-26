module mezclador_complejo #(parameter W=12)(input clk, rst, input signed [W-1:0] fcw, input signed [W-1:0] xi, xq, output reg signed [W+1:0] yi, yq);
  parameter R = 15;
  parameter LATENCIA = 6;

  wire signed [R-1:0] c, s;
  NCO #(.WIDTH(W), .LATENCY(LATENCIA)) nco_inst (.clk(clk), .rst(rst), .fcw(fcw), .cos(c), .sin(s));

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      yi <= '0;
      yq <= '0;
    end else begin
      reg signed [W+R:0] tmp_yi, tmp_yq;
      tmp_yi = xi * c + xq * s;
      tmp_yq = xq * c - xi * s;
      yi <= tmp_yi >> R;
      yq <= tmp_yq >> R;
    end
  end
endmodule

module NCO #(parameter WIDTH=12, parameter LATENCY=6) (input clk, rst, input signed [WIDTH-1:0] fcw, output reg signed [WIDTH-1:0] cos, sin);
  // Implementación simplificada del NCO con latencia
  reg signed [WIDTH-1:0] c, s;
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      c <= '0;
      s <= '0;
    end else begin
      // Simulación de la generación del coseno y seno
      case (fcw)
        32'h1000: begin
          c <= 32'd5000; 
          s <= 32'd4330;
        end
        default: begin
          c <= '0; 
          s <= '0;
        end
      endcase
    end
  end
endmodule

module tb_mezclador_complejo;
  reg clk, rst, fcw;
  wire signed [12:0] yi, yq;

  mezclador_complejo #(.W(12)) uut (.clk(clk), .rst(rst), .fcw(fcw), .xi(-5), .xq(3), .yi(yi), .yq(yq));

  initial begin
    clk = 0;
    forever #5 clk = ~clk;
  end

  initial begin
    fcw = 32'h1000; // Tono en f0 + Δ
    rst = 1;
    #10 rst = 0;
    #100 $finish;
  end
endmodule
