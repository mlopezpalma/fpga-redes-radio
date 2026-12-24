// modulador QPSK con filtro de raíz de coseno alzado
module mod_qpsk(
  // entrada: símbolo Gray (0…3)
  input wire d,
  // salida: validez del FIR de I
  output reg iq_val,
  // salida: muestra de I
  output reg signed [15:0] i,
  // salida: muestra de Q
  output reg signed [15:0] q,
  // reloj y reset
  input wire clk,
  input wire rst
);

  localparam L = 4; // muestras por símbolo

  // estados del FSM
  enum {IDLE, PIDE} estado;

  // estado actual
  reg stato;

  // pide: solicitado un símbolo
  reg pide;

  // d: el símbolo Gray que se está enviando
  reg [1:0] d_reg;

  // i y q: muestras de I y Q en la salida
  reg signed [15:0] i_reg, q_reg;

  // coeficientes del FIR (leídos desde un archivo hexadecimal)
  wire signed [17:0] c;

  // mapeo Gray a (±1, ±1): bit 1 → I, bit 0 → Q
  assign {q_reg, i_reg} = {{~d_reg[0], d_reg[1]}, {~d_reg[1], d_reg[0]}};

  // inicialización
  initial begin
    stato = IDLE;
    pide = 0;
    d_reg = 0;
    iq_val = 0;
    i_reg = 0;
    q_reg = 0;
    c = 0;
  end

  // FSM
  always @(posedge clk) begin
    if (~rst) stato = IDLE;
    case (stato)
      IDLE: begin
        if (pide == 1) begin
          pide = 0;
          d_reg <= d;
          stato = PIDE;
        end
      end
      PIDE: begin
        i_reg <= {<16'd0, 1};
        q_reg <= {<16'd0, -1};
        iq_val <= 1;
        stato = IDLE;
      end
    endcase
  end

  // coeficientes del FIR (leídos desde un archivo hexadecimal)
  initial begin
    $readmemh("rrc_tx.hex", c);
  end

endmodule
