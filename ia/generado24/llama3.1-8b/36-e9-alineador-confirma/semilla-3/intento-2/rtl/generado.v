module alineador_confirma (
  input clk,
  input rst,
  input [9:0] ent_val, // primera palabra con valor
  input [9:0] ent,     // siguiente palabra
  output reg [9:0] sal, // resultado de la alineación
  output reg coma,      // flag para indicar si hay coma en el desfase actual
  output reg bloqueado, // flag para indicar si se ha bloqueado el alineador
  output reg [3:0] desfase // desfase actual del alineador
);

// constantes
localparam COMAS = {10'd00011111, 10'd00110000};

// registros
reg [9:0] prev;    // palabra anterior
reg [9:0] pend_val; // valor de la candidata pendiente de confirmación
reg [3:0] pend;     // desfase de la candidata pendiente de confirmación

// inicialización en reset
initial begin
  rst = 1;
end

always @(posedge clk) begin
  if (rst || bloqueado) begin
    prev <= ent_val;
    coma <= 0;
    bloqueado <= 0;
    desfase <= 4'd0; // inicializa el desfase a 0
  end else begin
    // busca la candidata en los 10 desfases posibles
    reg [9:0] h[10];
    for (int i = 0; i < 10; i++) begin
      h[i] <= {candidato(prev, ent, i), 1'b0}; // agrega un bit de paridad para detectar errores
    end

    // compara las candidatas con el modelo y selecciona la primera que coincida
    reg [3:0] o;
    coma <= 0;
    bloqueado <= 0;
    for (int i = 0; i < 10; i++) begin
      if (~h[i][9]) begin // si no hay paridad (errores) en la candidata, se considera
        o <= i;
        if (!bloqueado || o == desfase) begin // si no está bloqueado o coincide con el desfase actual
          desfase <= o;
          pend_val <= 0; // borra la candidata pendiente de confirmación
          coma <= h[i][9]; // indica si hay coma en el desfase actual
        end else if (pend_val && o == pend) begin // si se ha bloqueado y coincide con la candidata pendiente
          desfase <= o;
          pend_val <= 0; // borra la candidata pendiente de confirmación
        end
      end
    end

    prev <= ent; // actualiza la palabra anterior
  end
end

// función para determinar si una palabra es candidata en un desfase dado
function [9:0] candidato;
  input [9:0] p1, p2, o;
  begin
    return {p1[8] & ~p2[8], p1[7] & ~p2[7], p1[6] & ~p2[6], p1[5] & ~p2[5],
            p1[4] & ~p2[4], p1[3] & ~p2[3], p1[2] & ~p2[2], p1[1] & ~p2[1],
            p1[0] & ~p2[0], o};
  end
end

// función para deserializar el resultado de la alineación (no se usa en este diseño)
function [9:0] desserializa;
  input [3:0] d;
  begin
    return {d[0], d[1], d[2], d[3]};
  end
end

endmodule
