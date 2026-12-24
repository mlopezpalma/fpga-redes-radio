// Filtro de Kalman de dos estados (40b): ángulo θ y sesgo b del giróscopo.
// Ángulo en «pasos»: 1 LSB del giróscopo durante una muestra (θ⁻ = θ + w − b).
// θ, b: 16 bits fraccionarios; P: 48 bits con FP = 16 fraccionarios.
// Un multiplicador de 25 × 48 bits y un divisor de un bit por ciclo,
// compartidos por una máquina de estados: unos 70 ciclos por muestra.
module kalman #(
  parameter integer Q00   = 43,         // pasos² por muestra
  parameter integer Q11   = 1024,       // en unidades de P (2^-16 pasos²)
  parameter integer R     = 9000000,    // pasos²: ruido del acelerómetro
  parameter integer P0    = 268435456,  // pasos²: P00 inicial
  parameter integer PB0   = 4194304,    // LSB²: P11 inicial
  parameter integer GAMMA = 16,         // umbral de y²/S
  parameter integer NREJ  = 10          // rechazos seguidos, como mucho
) (
  input  wire               clk,
  input  wire               rst,
  input  wire               val_ent,    // hay muestra
  input  wire signed [15:0] w,          // giróscopo (LSB)
  input  wire signed [31:0] z,          // ángulo del acelerómetro (pasos)
  output reg                val_sal,    // un ciclo: estimación nueva
  output reg  signed [31:0] theta,      // ángulo (pasos)
  output reg  signed [31:0] sesgo,      // sesgo, Q16.16 (LSB)
  output reg                anom,       // medida rechazada
  output reg         [23:0] k0          // ganancia del ángulo, Q0.24
);
  localparam FS = 16, FP = 16, WP = 48, KB = 24, SK = 4;
  localparam signed [WP-1:0] Q00S = Q00 * (48'sd1 <<< FP);
  localparam signed [WP-1:0] RS   = R   * (48'sd1 <<< FP);
  localparam signed [WP-1:0] P0S  = P0  * (48'sd1 <<< FP);
  localparam signed [WP-1:0] PB0S = PB0 * (48'sd1 <<< FP);
  localparam signed [72:0]   M_KB = 73'sd1 <<< (KB - 1);       // medio LSB
  localparam signed [72:0]   M_K1 = 73'sd1 <<< (KB + SK - 1);
  localparam signed [24:0]   KMAX = (25'sd1 <<< KB) - 1;      // |K| saturada

  reg signed [47:0] th, b, p00, p01, p11;    // estado y covarianza
  reg signed [47:0] thp, m00, m01, m11, y, s; // predicción e innovación
  reg               sat;                      // y no cabe en 25 bits
  reg        [3:0]  nrech;                    // rechazos seguidos
  reg signed [24:0] ma, k1;
  reg signed [47:0] mb;
  reg signed [72:0] mp;                       // producto registrado
  reg        [48:0] resto;                    // divisor: resto
  reg        [27:0] quo;                      // cociente, KB + SK bits
  reg        [5:0]  cnt;
  reg        [2:0]  c;                        // paso de los productos
  reg        [3:0]  est;
  localparam REPOSO = 0, PRED = 1, INNOV = 2, NIS1 = 3, NIS2 = 4,
             DIV0 = 5, DIV1 = 6, PROD = 7, FIN = 8;

  wire signed [31:0] yi   = y >>> FS;               // parte entera de y
  wire signed [72:0] r_kb = (mp + M_KB) >>> KB;     // productos redondeados
  wire signed [72:0] r_k1 = (mp + M_K1) >>> (KB + SK);
  wire signed [79:0] nis_y = mp <<< FP;             // y² en unidades de P
  wire signed [79:0] nis_s = GAMMA * s;
  wire        [48:0] r2   = {resto[47:0], 1'b0};    // paso de la división
  wire               baja = (r2 >= {1'b0, s});
  wire        [47:0] a01  = m01[47] ? -m01 : m01;   // |P01⁻|
  wire        [27:0] qn   = {quo[26:0], baja};
  wire signed [24:0] k1q  = {1'b0, qn[KB-1:0]};     // |K1| del divisor

  always @(posedge clk) mp <= ma * mb;              // el multiplicador

  always @(posedge clk) begin
    val_sal <= 1'b0;
    if (rst) begin
      est <= REPOSO;
      th  <= 0;  b <= 0;  k0 <= 0;  k1 <= 0;  nrech <= 0;
      p00 <= P0S;  p01 <= 0;  p11 <= PB0S;
    end else case (est)
      REPOSO: if (val_ent) begin                    // predicción
        thp <= th + $signed({{16{w[15]}}, w, 16'd0}) - b;
        m00 <= p00 - 2 * p01 + p11 + Q00S;
        m01 <= p01 - p11;
        m11 <= p11 + Q11;
        y   <= $signed({z, 16'd0});                    // y se completa en PRED
        est <= PRED;
      end
      PRED: begin                                    // innovación
        y   <= y - thp;
        s   <= m00 + RS;
        est <= INNOV;
      end
      INNOV: begin                                   // y² para la anomalía
        sat <= (yi[31:24] != {8{yi[24]}});
        ma  <= yi[24:0];  mb <= $signed(yi[24:0]);
        est <= NIS1;
      end
      NIS1: est <= NIS2;                             // espera al producto
      NIS2: if ((sat || nis_y > nis_s) && nrech < NREJ) begin  // rechazada
        th <= thp;  p00 <= m00;  p01 <= m01;  p11 <= m11;
        anom <= 1'b1;  nrech <= nrech + 1'b1;  est <= FIN;
      end else begin                                 // K0 = P00⁻ / S
        anom <= sat || nis_y > nis_s;  nrech <= 0;
        resto <= {1'b0, m00};  quo <= 0;  cnt <= KB;  est <= DIV0;
      end
      DIV0, DIV1: begin                              // un bit por ciclo
        resto <= baja ? r2 - {1'b0, s} : r2;
        quo <= qn;
        cnt <= cnt - 1'b1;
        if (cnt == 1 && est == DIV0) begin
          k0 <= qn[KB-1:0];
          if (a01 >= s) begin                        // |K1| ≥ 2^-SK: satura
            k1 <= m01[47] ? -KMAX : KMAX;
            c <= 0;  est <= PROD;
          end else begin                             // K1 = P01⁻ / S
            resto <= {1'b0, a01};  quo <= 0;  cnt <= KB + SK;  est <= DIV1;
          end
        end else if (cnt == 1) begin
          if (qn[KB+SK-1:KB] != 0)
            k1 <= m01[47] ? -KMAX : KMAX;
          else
            k1 <= m01[47] ? -k1q : k1q;
          c <= 0;  est <= PROD;
        end
      end
      PROD: begin                                    // cinco productos en cadena
        case (c)                                     // operandos del producto c
          0: begin ma <= {1'b0, k0};  mb <= y;   end
          1: begin ma <= k1;          mb <= y;   end
          2: begin ma <= {1'b0, k0};  mb <= m00; end
          3: begin ma <= {1'b0, k0};  mb <= m01; end
          4: begin ma <= k1;          mb <= m01; end
          default: ;
        endcase
        case (c)                                     // resultado del producto c − 2
          2: th  <= thp + r_kb[47:0];
          3: b   <= b   + r_k1[47:0];
          4: p00 <= m00 - r_kb[47:0];
          5: p01 <= m01 - r_kb[47:0];
          6: p11 <= m11 - r_k1[47:0];
          default: ;
        endcase
        c <= c + 1'b1;
        if (c == 6) est <= FIN;
      end
      FIN: begin
        theta <= th[47:16];  sesgo <= b[31:0];  val_sal <= 1'b1;
        est <= REPOSO;
      end
      default: est <= REPOSO;
    endcase
  end
endmodule
