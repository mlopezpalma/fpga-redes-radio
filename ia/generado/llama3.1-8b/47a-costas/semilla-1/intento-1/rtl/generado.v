// costas.v

module costas (
  input  wire             clk,
  input  wire             rst,
  input  wire [W-1:0]     pii,   // in-phase component of received signal
  input  wire [W-1:0]     pis,   // in-phase component of received signal (previous cycle)
  input  wire [GP-1:0]    pqs,   // quadrature component of received signal
  input  wire [GI-1:0]    qpsk,  // quadrature component of received signal (previous cycle)
  output reg [W-1:0]      sal_i, // in-phase component of estimated frequency
  output reg [W-1:0]      sal_q, // quadrature component of estimated frequency
  output wire             err    // error between estimated and actual frequencies
);

// Registros para frecuencia y fcw
reg [GI-1:0] frec;
reg [GP-1:0] fcw_r;

// Instancia nco
nco #(.N(32), .P(W), .A(16)) nco_inst (
  .clk(clk),
  .rst(rst),
  .fcw(fcw_r),
  .sal(sal_i, sal_q)
);

// Etapa 1: productos ent·cos y ent·sen
reg [W-1:0] prod_i;
reg [W-1:0] prod_q;

assign prod_i = pii * qpsk;
assign prod_q = pqs * pis;

// Etapa 2: selección de sal_i y sal_q
assign sal_i = (pii + pqs)[W+15:15];
assign sal_q = (pqc - pis)[W+15:15];

// Etapa 3: cálculo del error
reg [1:0] sgn;
wire [W-1:0] err_temp;

assign sgn = (sal_i == 'b0) ? 2'b01 : 2'b10;
assign err_temp = sgn * sal_q - qpsk * sgn * sal_i;

// Etapa 4: actualización de frecuencia y fcw
always @(posedge clk)
begin
  if (rst)
    frec <= 'b0;
  else
    frec <= frec + err_temp <<< GI;

  fcw_r <= fcw0 + (err_temp <<< GP) + frec[GI-1:0];
end

assign err = err_temp;

endmodule

// nco.v

module nco #(
  parameter N = 32,
  parameter P = 12,
  parameter A = 16
) (
  input  wire             clk,
  input  wire             rst,
  input  wire [P-1:0]     fcw,
  output reg [N-1:0]      sal
);

// Registros para la frecuencia y el ángulo
reg [A-1:0] theta;
reg [A-1:0] theta_r;

always @(posedge clk)
begin
  if (rst)
    theta <= 'b0;
  else
    theta <= theta + fcw[15:0];
end

assign sal = sin(theta) <<< N;

endmodule
