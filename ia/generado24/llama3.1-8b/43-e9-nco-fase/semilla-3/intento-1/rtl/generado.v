module nco_fase #(parameter N=32, P=12, A=16) (
  input clk,
  input rst,
  input [N-1:0] fcw,
  input [P-1:0] desfase,
  output signed [A-1:0] seno,
  output signed [A-1:0] coseno
);

reg [P-2:0] fase;
reg [P-2:0] fase_truncada;

always @(posedge clk) begin
  if (rst) begin
    fase <= 0;
  end else begin
    fase <= (fase + desfase) % (1 << P);
  end
end

assign fase_truncada = fase[N-P+2:N];

reg [A-1:0] tabla_cuarto [P/4-1:0];
initial begin
  for (int i=0; i<P/4; i++) begin
    tabla_cuarto[i] = { tabla_cuarto[P/4][i*4+3], 
                        tabla_cuarto[P/4][i*4+2],
                        tabla_cuarto[P/4][i*4+1],
                        tabla_cuarto[P/4][i*4  ] };
  end
end

always @(posedge clk) begin
  if (rst) begin
    seno <= 0;
    coseno <= 0;
  end else begin
    case ({P{fase_truncada[N-P+2]}})
      {4{1'b0}}: begin
        seno <= tabla_cuarto[0][3];
        coseno <= tabla_cuarto[0][2];
      end
      {4{1'b1}}: begin
        seno <= tabla_cuarto[0][2];
        coseno <= -tabla_cuarto[0][3];
      end
      {4{1'b10}}: begin
        seno <= -tabla_cuarto[0][2];
        coseno <= -tabla_cuarto[0][1];
      end
      default: begin
        seno <= tabla_cuarto[0][1];
        coseno <= tabla_cuarto[0][0];
      end
    endcase
  end
end

reg [A-1:0] seno_tmp, coseno_tmp;
always @(posedge clk) begin
  if (rst) begin
    seno_tmp <= 0;
    coseno_tmp <= 0;
  end else begin
    {seno_tmp, coseno_tmp} <= nco_fase_calc({fcw, desfase});
  end
end

function [A-1:0] nco_fase_calc(input [N+P-1:0] fcw_desf);
  reg [N-1:0] fcw;
  reg [P-2:0] desfase;
  reg [P-2:0] fase_truncada;
  reg [A-1:0] tabla_cuarto [P/4-1:0];
  
  fcw = fcw_desf[N-1:N-P];
  desfase = fcw_desf[P+1:P];
  fase_truncada = (fcw % (1 << P)) >> (P-N);
  
  case ({P{fase_truncada[N-P+2]}})
    {4{1'b0}}: begin
      nco_fase_calc = tabla_cuarto[0][3];
    end
    {4{1'b1}}: begin
      nco_fase_calc = tabla_cuarto[0][2];
    end
    {4{1'b10}}: begin
      nco_fase_calc = -tabla_cuarto[0][2];
    end
    default: begin
      nco_fase_calc = tabla_cuarto[0][1];
    end
  endcase
  
endfunction

assign seno = seno_tmp;
assign coseno = coseno_tmp;

endmodule
