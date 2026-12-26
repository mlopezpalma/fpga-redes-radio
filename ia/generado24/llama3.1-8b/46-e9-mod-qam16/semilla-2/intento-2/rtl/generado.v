module mod_qam16 #(parameter L = 4) (
  input clk,
  input rst,
  input [3:0] d,
  output reg pide,
  output signed [15:0] i, q,
  output iq_val
);

// Parámetros del FIR de raíz de coseno alzado
localparam N = L + 1;
localparam A = {N{1'b1}};
localparam B = {L{-2'b10}};
localparam C = {L{0'b00}};
localparam D = {L{0'b00}};

// Instancia del FIR de raíz de coseno alzado
wire signed [15:0] i_q;
fir fir_module (
  .clk(clk),
  .rst(rst),
  .d({1'b1, d[3:0]}),
  .c({A, B, C, D}),
  .q(i_q)
);

// Mapeo Gray para 16-QAM
localparam NIVEL = {4{1'b1}, 3'b001, 2'b11, -3'b110};

assign pide = (d[0] == 0 && d[1] == 0);
assign iq_val = (pide == 1);

always @(posedge clk) begin
  if (rst) begin
    i <= {16{1'b0}};
    q <= {16{1'b0}};
  end else begin
    case (d)
      4'b0000: begin
        i <= {{15{1'b0}}, 3};
        q <= {{15{1'b0}}, -3};
      end
      4'b0001: begin
        i <= {{15{1'b0}}, 1};
        q <= {{15{1'b0}}, -1};
      end
      4'b0011: begin
        i <= {{15{1'b0}}, -1};
        q <= {{15{1'b0}}, 1};
      end
      4'b0110: begin
        i <= {{15{1'b0}}, -3};
        q <= {{15{1'b0}}, 3};
      end
    endcase
  end
end

assign {i, q} = (pide == 1) ? {i_q, i_q} : {16{1'b0}};

endmodule
