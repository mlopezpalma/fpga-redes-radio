module costas #(parameter W=12, GP=14, GI=8) (
  input clk,
  input rst,
  input [W-1:0] ent_cos,
  input [W-1:0] ent_sen,
  output reg [W+15:0] sal_i,
  output reg [W+15:0] sal_q,
  output reg err,
  output reg [GI-1:0] frec
);

// NCO (Generador de Frecuencia)
nco #(parameter N=32, P=12, A=16) nco_inst (
  .clk(clk),
  .rst(rst),
  .fcw(fcw_r),
  .sample(sample_i)
);

// Reset síncrono
always @(posedge clk or posedge rst) begin
  if (rst) begin
    sal_i <= 'b0;
    sal_q <= 'b0;
    err <= 'b0;
    frec <= 'b0;
  end
end

// Etapa 1: productos ent·cos y ent·sen
always @(posedge clk or posedge rst) begin
  if (!rst) begin
    sal_i <= (ent_cos << W);
    sal_q <= -(ent_sen << W);
  end
end

// Etapa 2: selección de bits
assign sal_i = (sal_i + ent_cos)[W+15:15];
assign sal_q = (sal_q - ent_sen)[W+15:15];

// Etapa 3: cálculo de error
always @(posedge clk or posedge rst) begin
  if (!rst) begin
    err <= sgn(sal_i) * sal_q - qpsk * sgn(sal_q) * sal_i;
  end
end

// Etapa 4: actualización del frec y fcw
always @(posedge clk or posedge rst) begin
  if (!rst) begin
    frec <= frec + err << GI;
    fcw_r <= fcw0 + (err << GP) + frec;
  end
end

// Símbolo sgn(0)
function reg sgn(input reg [W-1:0] x);
  if (x == 'b0) begin
    return 'b1;
  end else begin
    return 'b0;
  end
endfunction

endmodule
