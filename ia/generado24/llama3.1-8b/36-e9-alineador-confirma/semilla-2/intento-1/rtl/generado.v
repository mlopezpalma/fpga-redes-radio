module alineador_confirma(
  input clk,
  input rst,
  input [9:0] ent_val,
  input [9:0] ent,
  output reg [9:0] sal,
  output reg coma,
  output reg bloqueado,
  output reg [3:0] desfase
);

reg [36:0] prev, cur;
reg [3:0] pendiente, pend_val;

initial begin
  prev = {10'b00000000000, ent};
  cur = prev;
end

always @(posedge clk) begin
  if (rst) begin
    sal <= {10'b00000000000, ent_val};
    coma <= 1'b0;
    bloqueado <= 1'b0;
    desfase <= 4'b0000;
    pendiente <= 4'b0000;
    pend_val <= 1'b0;
  end else begin
    // Busca candidato en los diez desfases de dos palabras seguidas
    reg [3:0] h;
    for (i = 0; i < 10; i++) begin
      if ((candidato(prev[9], cur, i) >> 3) == {COMAS[7], COMAS[6], COMAS[5], COMAS[4],
                                                   COMAS[3], COMAS[2], COMAS[1], COMAS[0]}) ||
         (candidato(prev[9], cur, i) >> 3) == {COMAS[15], COMAS[14], COMAS[13], COMAS[12],
                                                 COMAS[11], COMAS[10], COMAS[9], COMAS[8]}) begin
        h = i;
      end
    end

    // Compara con el modelo
    reg [36:0] modelo1, modelo2;
    assign modelo1 = {candidato(prev[9], cur, desfase), 1'b0};
    assign modelo2 = {candidato(prev[9], cur, (desfase + 1)), 1'b1};

    if (h != 4'b0000) begin
      // Candidato encontrado en el desfase actual o nuevo
      if (!bloqueado || h == desfase) begin
        // Cambia de desfase si no está bloqueado o si la nueva candidatura es en el mismo desfase que la anterior
        desfase <= h;
        pendiente <= 4'b0000;
        pend_val <= 1'b0;
      end else if (pend_val && h == pendiente) begin
        // Cambia de desfase si está bloqueado, pero la nueva candidatura es en el mismo desfase que la anterior
        // y había una pendiente previa
        desfase <= h;
        pend_val <= 1'b0;
      end else if (h != pendiente) begin
        // Pone la pendiente a cero si no está bloqueado, pero la nueva candidatura no es en el mismo desfase que la anterior
        pendiente <= h;
        pend_val <= 1'b1;
      end

      // Borra la candidata si hay una coma en el desfase actual
      if (modelo2[9]) begin
        pendiente <= 4'b0000;
        pend_val <= 1'b0;
      end
    end else begin
      // No se encontró candidato, así que pone la pendiente a cero y la candidata a falso
      pendiente <= 4'b0000;
      pend_val <= 1'b0;
      coma <= 1'b0;
    end

    // Actualiza el estado
    prev <= cur;
    cur <= {ent, ent_val};
    sal <= modelo1;
    bloqueado <= (pend_val || (h != 4'b0000 && !bloqueado));
    coma <= (modelo2[9] || h != 4'b0000);
  end
end

// Función candidato
function [36:0] candidato;
input [9:0] a, b, d;
begin
  if ((b >> d) == {COMAS[7], COMAS[6], COMAS[5], COMAS[4],
                   COMAS[3], COMAS[2], COMAS[1], COMAS[0]}) ||
     (b >> d) == {COMAS[15], COMAS[14], COMAS[13], COMAS[12],
                  COMAS[11], COMAS[10], COMAS[9], COMAS[8]}) begin
    return a << 3;
  end else begin
    return 36'b0;
  end
end

// Constantes de comas
parameter [7:0] COMAS = {1, 0, 0, 0, 0, 0, 1, 1};
parameter [15:0] COMAS2 = {1, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0};

endmodule
