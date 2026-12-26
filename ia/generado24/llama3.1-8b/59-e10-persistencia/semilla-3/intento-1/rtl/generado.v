module persistencia #(parameter K=3) (
  input wire clk,
  input wire rst,
  input wire [1:0] val,
  output reg [1:0] val_sal,
  output reg alarma,
  output reg [1:0] tipo
);

reg [1:0] clase;
reg [1:0] prev_clase;
reg [1:0] n;

always @(posedge clk) begin
  if (rst) begin
    clase <= 'b00;
    prev_clase <= 'b00;
    n <= 'b00;
    alarma <= 'b0;
    tipo <= 'b00;
  end else begin
    prev_clase <= clase;
    n <= (n == K ? 'b00 : (clase == prev_clase) ? n + 1 : 'b01);
    
    if (n == K && clase != 'b00) begin
      alarma <= 'b1;
      tipo <= clase;
    end else if (n == K && clase == 'b00) begin
      alarma <= 'b0;
      tipo <= tipo; // conservar el valor de tipo en caso de que sea 0
    end
    
    clase <= val;
  end
end

assign val_sal = clase;

endmodule
