// Cruce de dominios de reloj de clk (dominio A) a clk_b (dominio B):
//  1) un nivel, con un sincronizador de N biestables;
//  2) un pulso de un ciclo, con un biestable de conmutación en A y un
//     detector de flanco en B;
//  3) un dato de D bits, con petición y reconocimiento de dos fases.
// Cada dominio tiene su reset síncrono: rst en A y rst_b en B.
module sincronizador #(
  parameter N = 2,   // biestables de cada sincronizador
  parameter D = 8    // bits del dato
) (
  input  wire         clk,      // dominio A
  input  wire         rst,
  input  wire         nivel_a,
  input  wire         pulso_a,
  input  wire         envia_a,  // pide enviar dato_a (si no está ocupado)
  input  wire [D-1:0] dato_a,
  output wire         ocupado_a,
  input  wire         clk_b,    // dominio B
  input  wire         rst_b,
  output wire         nivel_b,
  output wire         pulso_b,
  output reg  [D-1:0] dato_b,
  output reg          valido_b
);
  reg         rec_b;                     // reconocimiento (dominio B)

  // ---------------------------------------------------- dominio A
  reg         nivel_r, conm_a, pet_a;
  reg [D-1:0] dato_r;                    // estable mientras dura el envío
  (* ASYNC_REG = "TRUE" *) reg [N-1:0] s_rec;   // reconocimiento hacia A
  assign ocupado_a = pet_a ^ s_rec[N-1];
  always @(posedge clk) begin
    nivel_r <= nivel_a;                  // la fuente sale de un biestable
    if (rst) begin
      conm_a <= 1'b0;
      pet_a  <= 1'b0;
      s_rec  <= 0;
    end else begin
      conm_a <= conm_a ^ pulso_a;        // cada pulso cambia el nivel
      s_rec  <= {s_rec[N-2:0], rec_b};
      if (envia_a && !ocupado_a) begin
        dato_r <= dato_a;
        pet_a  <= ~pet_a;                // petición: un cambio de nivel
      end
    end
  end

  // ---------------------------------------------------- dominio B
  (* ASYNC_REG = "TRUE" *) reg [N-1:0] s_niv, s_conm, s_pet;
  reg conm_ant, pet_ant;
  assign nivel_b = s_niv[N-1];
  assign pulso_b = s_conm[N-1] ^ conm_ant;   // detector de flanco
  always @(posedge clk_b) begin
    if (rst_b) begin
      s_niv  <= 0;  s_conm  <= 0;  s_pet   <= 0;
      conm_ant <= 1'b0;  pet_ant <= 1'b0;  rec_b <= 1'b0;
      valido_b <= 1'b0;
    end else begin
      s_niv    <= {s_niv[N-2:0],  nivel_r};
      s_conm   <= {s_conm[N-2:0], conm_a};
      s_pet    <= {s_pet[N-2:0],  pet_a};
      conm_ant <= s_conm[N-1];
      pet_ant  <= s_pet[N-1];
      valido_b <= s_pet[N-1] ^ pet_ant;      // ha llegado una petición
      if (s_pet[N-1] ^ pet_ant)
        dato_b <= dato_r;                    // dato_r lleva N ciclos quieto
      rec_b    <= s_pet[N-1];                // reconocimiento: devuelve el nivel
    end
  end
endmodule
