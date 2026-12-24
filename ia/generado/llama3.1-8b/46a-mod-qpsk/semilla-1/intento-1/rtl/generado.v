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
    case (stato)
      IDLE: begin
        if (~rst) stato = PIDE;
      end
      PIDE: begin
        pide = 1;
        stato = IDLE;
      end
    endcase
  end

  // mapeo Gray a (±1, ±1): bit 1 → I, bit 0 → Q
  assign {q_reg, i_reg} = {{~d[0], d[1]}, {~d[1], d[0]}};

  // FIR de raíz de coseno alzado: convolución exacta en int64, redondeo y saturación
  assign iq_val = (|c) ? 1 : 0;

  // coeficientes del FIR (leídos desde un archivo hexadecimal)
  initial begin
    $readmemh("rrc_tx.hex", c);
  end

  // FIR de raíz de coseno alzado: convolución exacta en int64, redondeo y saturación
  assign i = fir(d_reg[1:0], c, 4, 16);
  assign q = fir(d_reg[1:0], c, 4, 16);

  // FIR de raíz de coseno alzado: convolución exacta en int64, redondeo y saturación
  function reg signed [15:0] fir(
    input wire signed [1:0] x,
    input wire signed [17:0] c,
    input wire reg frac,
    output reg wo
  );
    reg signed [63:0] acc;
    begin
      acc = {<32'd0, x} * {<32'd0, c};
      fir = (acc + (1 << (frac - 1))) >> frac;
    end
  endfunction

endmodule
