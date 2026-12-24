// Rasgos de modulación (60b) de un bloque de LB salidas del DDC, bit a bit como
// modelo.rasgos(). Llega una salida cada 32 ciclos: un multiplicador hace sus 23
// productos en 23 ciclos (plegado). Al final, 10 log2 de Mitchell en serie.
module rasgos #(
  parameter WY = 18, SHX = 2, SP = 6,     // bits del DDC y desplazamientos
  parameter DESC = 16, LB = 256,          // salidas descartadas y medidas
  parameter WACC = 48                    // bits de las sumas
) (
  input  wire                 clk,
  input  wire                 rst,
  input  wire                 ini,        // empieza un bloque (con el reset del DDC)
  input  wire                 y_val,
  input  wire signed [WY-1:0] y_i,
  input  wire signed [WY-1:0] y_q,
  output reg                  f_val,      // un ciclo: rasgos listos
  output reg  [63:0]          f           // el rasgo k en el byte k
);
  localparam WX = WY - SHX, LGL = $clog2(LB);

  // ---- muestra actual y las 8 anteriores (los retardos m = 1, 2, 4, 8)
  reg signed [WX-1:0] a, b, ha [1:8], hb [1:8];
  reg [9:0] ns;                            // salidas desde ini (satura)
  reg       acumula, cerrando;
  reg [1:0] est;                           // 0: espera, 1: acumula, 2: logaritmos
  reg [4:0] t;                             // paso del producto (0..22)
  reg       pasos, ult;
  integer m;
  always @(posedge clk) begin
    if (y_val) begin
      for (m = 8; m > 1; m = m - 1) begin
        ha[m] <= ha[m-1];  hb[m] <= hb[m-1];
      end
      ha[1] <= a;  hb[1] <= b;
      a <= y_i >>> SHX;  b <= y_q >>> SHX;
    end
    if (rst || ini) begin
      ns <= 0;  pasos <= 1'b0;
    end else begin
      if (y_val && ns != 10'h3FF) ns <= ns + 1'b1;
      if (y_val && est == 2'd1 && ns >= DESC && ns < DESC + LB) begin
        pasos <= 1'b1;  t <= 0;  ult <= (ns == DESC + LB - 1);
      end else if (pasos) begin
        if (t == 22) pasos <= 1'b0;
        t <= t + 1'b1;
      end
    end
  end

  // ---- operandos del paso t y el producto (un DSP de 18 × 18)
  reg  signed [17:0] pq, c2r, c2i;         // p', c2' de esta muestra
  reg  signed [17:0] op1, op2;
  reg  [1:0]         il;                    // retardo: 1, 2, 4, 8
  always @(*) begin
    il = (t - 5'd3) >> 2;
    case (t)
      5'd0:  begin op1 = a;   op2 = a;   end
      5'd1:  begin op1 = b;   op2 = b;   end
      5'd2:  begin op1 = a;   op2 = b;   end
      5'd19: begin op1 = pq;  op2 = pq;  end
      5'd20: begin op1 = c2r; op2 = c2r; end
      5'd21: begin op1 = c2i; op2 = c2i; end
      5'd22: begin op1 = c2r; op2 = c2i; end
      default: case ((t - 5'd3) & 2'd3)  // a·a_m, b·b_m, b·a_m, a·b_m
        2'd0:    begin op1 = a; op2 = ha[1 << il]; end
        2'd1:    begin op1 = b; op2 = hb[1 << il]; end
        2'd2:    begin op1 = b; op2 = ha[1 << il]; end
        default: begin op1 = a; op2 = hb[1 << il]; end
      endcase
    endcase
  end
  reg signed [35:0] pr;
  reg [4:0]         tp;
  reg               vp, up;
  always @(posedge clk) begin
    pr <= op1 * op2;
    tp <= t;  vp <= pasos && !rst && !ini;  up <= ult;
  end

  // ---- sumas: una (o dos) por paso
  reg signed [WACC-1:0] sp, sq, s2r, s2i, s4p, s4r, s4i, n1r, n1i;
  reg signed [WACC-1:0] rr [0:3], ri [0:3];
  reg signed [35:0]     aa;
  wire signed [WACC-1:0] P  = pr;            // extensión de signo
  wire signed [36:0]     pt = aa + pr;       // p = a² + b²
  wire signed [36:0]     dt = aa - pr;       // a² − b²
  wire [36-SP:0]         ps = pt >>> SP;
  wire [16:0]            pqn = (ps > 17'h1FFFF) ? 17'h1FFFF : ps[16:0];
  function signed [17:0] sat18(input signed [36:0] v);
    sat18 = (v > 131071) ? 18'sd131071 : (v < -131072) ? -18'sd131072 : v[17:0];
  endfunction
  wire [1:0] jl = (tp - 5'd3) >> 2;
  always @(posedge clk) begin
    cerrando <= 1'b0;
    if (rst || ini) begin
      sp <= 0;  sq <= 0;  s2r <= 0;  s2i <= 0;  s4p <= 0;  s4r <= 0;  s4i <= 0;
      n1r <= 0;  n1i <= 0;
      for (m = 0; m < 4; m = m + 1) begin rr[m] <= 0;  ri[m] <= 0; end
    end else if (vp) begin
      case (tp)
        5'd0:  begin sp <= sp + P;  s2r <= s2r + P;  aa <= pr; end
        5'd1:  begin
          sp <= sp + P;  s2r <= s2r - P;
          pq <= {1'b0, pqn};  sq <= sq + pqn;  c2r <= sat18(dt >>> SP);
        end
        5'd2:  begin s2i <= s2i + 2 * P;  c2i <= sat18((2 * pr) >>> SP); end
        5'd19: s4p <= s4p + P;
        5'd20: s4r <= s4r + P;
        5'd21: s4r <= s4r - P;
        5'd22: begin s4i <= s4i + 2 * P;  cerrando <= up; end
        default: case ((tp - 5'd3) & 2'd3)
          2'd0: begin rr[jl] <= rr[jl] + P;  if (jl == 0) n1r <= n1r + P; end
          2'd1: begin rr[jl] <= rr[jl] + P;  if (jl == 0) n1r <= n1r - P; end
          2'd2: begin ri[jl] <= ri[jl] + P;  if (jl == 0) n1i <= n1i + P; end
          default: begin ri[jl] <= ri[jl] - P;  if (jl == 0) n1i <= n1i + P; end
        endcase
      endcase
    end
  end

  // ---- logaritmos de Mitchell en serie: módulo en dos etapas y normalización
  reg  [3:0]      il2;                       // operando 0..9
  reg  [WACC-1:0] v, xa, ya, mx, mn;
  reg  [5:0]      e;
  reg  [1:0]      fase;                      // 0: |u|, |v|; 1: máx, mín; 2: carga
  reg             norm;
  reg  [10:0]     lgs [0:9];
  reg  signed [WACC-1:0] opu, opv;           // (u, v); un escalar es (u, 0)
  always @(*) begin
    opv = 0;
    case (il2)
      4'd0: opu = sp;    4'd1: begin opu = s2r;  opv = s2i; end
      4'd3: opu = s4p;   4'd2: begin opu = s4r;  opv = s4i; end
      4'd4: opu = sq;    4'd9: begin opu = n1r;  opv = n1i; end
      default: begin opu = rr[il2 - 4'd5];  opv = ri[il2 - 4'd5]; end
    endcase
  end
  function [7:0] sat8(input signed [14:0] x);
    sat8 = (x < 0) ? 8'd0 : (x > 255) ? 8'd255 : x[7:0];
  endfunction
  function signed [14:0] d(input [10:0] x, input [10:0] y);
    d = 15'sd255 + $signed({4'b0, x}) - $signed({4'b0, y});
  endfunction
  wire signed [14:0] k2 = 2 * ($signed({4'b0, lgs[3]}) + (LGL << 5)
                               - 2 * $signed({4'b0, lgs[4]}));
  always @(posedge clk) begin
    f_val <= 1'b0;
    if (rst) begin
      est <= 2'd0;  norm <= 1'b0;
    end else if (ini) begin
      est <= 2'd1;  norm <= 1'b0;
    end else if (est == 2'd1 && cerrando) begin
      est <= 2'd2;  il2 <= 0;  norm <= 1'b0;  fase <= 0;
    end else if (est == 2'd2) begin
      if (!norm) begin                       // |(u,v)| ≈ máx + 3/8·mín
        fase <= fase + 1'b1;
        if (fase == 0) begin
          xa <= opu[WACC-1] ? -opu : opu;  ya <= opv[WACC-1] ? -opv : opv;
        end else if (fase == 1) begin
          mx <= (xa > ya) ? xa : ya;  mn <= (xa > ya) ? ya : xa;
        end else begin
          v <= mx + (mn >> 2) + (mn >> 3);  e <= WACC - 1;
          norm <= 1'b1;  fase <= 0;
        end
      end else if (v[WACC-1] || e == 0) begin  // normalizado: e y 5 bits
        lgs[il2] <= (v == 0) ? 11'd0 : {e[5:0], v[WACC-2 -: 5]};
        norm <= 1'b0;
        if (il2 == 9) est <= 2'd3;
        il2 <= il2 + 1'b1;
      end else begin
        v <= v << 1;  e <= e - 1'b1;
      end
    end else if (est == 2'd3) begin
      f <= {sat8(d(lgs[9], lgs[0])), sat8(d(lgs[8], lgs[0])),
            sat8(d(lgs[7], lgs[0])),
            sat8(d(lgs[6], lgs[0])), sat8(d(lgs[5], lgs[0])), sat8(k2),
            sat8(d(lgs[2], lgs[3])), sat8(d(lgs[1], lgs[0]))};
      f_val <= 1'b1;
      est <= 2'd0;
    end
  end
endmodule
