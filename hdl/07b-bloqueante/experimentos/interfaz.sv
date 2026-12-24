// Una interfaz de SystemVerilog: un flujo con validez y dato, y sus dos vistas.
interface flujo #(parameter int W = 8);
  logic         val;
  logic [W-1:0] dato;
  modport fuente   (output val, dato);
  modport sumidero (input  val, dato);
endinterface

module etapa (input logic clk, flujo.sumidero e, flujo.fuente s);
  always_ff @(posedge clk) begin
    s.val  <= e.val;
    s.dato <= e.dato + 1'b1;
  end
endmodule

module con_interfaz (input  logic clk, input logic v, input logic [7:0] d,
                     output logic vo, output logic [7:0] q);
  flujo #(8) a ();
  flujo #(8) b ();
  assign a.val  = v;
  assign a.dato = d;
  etapa u (.clk(clk), .e(a), .s(b));
  assign vo = b.val;
  assign q  = b.dato;
endmodule
