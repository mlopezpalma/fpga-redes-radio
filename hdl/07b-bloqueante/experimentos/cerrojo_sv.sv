// La misma lógica con always_comb: la herramienta sabe que debía ser
// combinacional y el cerrojo es un error.
module cerrojo_sv (input logic en, input logic [3:0] d, output logic [3:0] q);
  always_comb begin
    if (en) q = d;
  end
endmodule
