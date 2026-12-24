module svpwm(
  input  logic clk,
  input  logic rst,

  // Entrada: (valfa, vbeta) con signo de W bits
  input  signed [15:0] val_ent,
  input  signed [15:0] vbeta,

  // Salida: tres comparaciones de 0 a 2^B y el PWM centrado
  output logic ca,
  output logic cb,
  output logic cc,
  output logic pwm,

  // Pico en el centro del ciclo
  output logic pico
);

// Parámetros
parameter W = 16;
parameter B = 11;
parameter C3 = 56756;

// Clarke inversa con √3/2 en Q0.16 (redondeo sumando 2^15 y desplazando 16)
function [31:0] clarke_inversa;
  input signed [15:0] valfa, vbeta;
  begin
    clarke_inversa = {(C3 * vbeta + (1 << 15)) >> 16};
  end
endfunction

// Secuencia cero v0 = −(máx+mín)/2 con desplazamiento aritmético
function [31:0] secuencia_cero;
  input signed [15:0] valfa, vbeta;
  begin
    max_val = $signed'(valfa > vbeta ? valfa : vbeta);
    min_val = $signed'(-valfa < -vbeta ? -valfa : -vbeta);
    secuencia_cero = {(max_val + min_val) >> 1};
  end
endfunction

// Cálculo de c con redondeo a [0, 2^B]
function [31:0] calcular_c;
  input signed [15:0] valfa, vbeta;
  begin
    clarke = clarke_inversa(val_ent, vbeta);
    v0 = secuencia_cero(clarke[1], clarke[0]);
    c = (clarke + v0 + ((1 << (W - B - 1)) - 1)) >> W - B;
  end
endfunction

// Latencia de 6 ciclos de val_ent a val_sal con ca, cb, cc
reg [31:0] val_ent_reg, val_sal_reg;
assign {ca, cb, cc} = {val_ent_reg[2], val_ent_reg[1], val_ent_reg[0]};
always @(posedge clk)
  begin
    if (rst)
      begin
        val_ent_reg <= 'b0;
        val_sal_reg <= 'b0;
      end
    else
      begin
        val_ent_reg <= val_ent;
        val_sal_reg <= val_ent_reg;
      end
  end

// Portadora triangular de B bits 0…2^B−1, 2^B−1…0 (periodo 2·2^B)
reg [31:0] portadora;
always @(posedge clk)
  begin
    if (rst)
      begin
        portadora <= 'b0;
      end
    else
      begin
        portadora <= {portadora[1], portadora[0]};
      end
  end

// Comparaciones cargadas al empezar el periodo
reg [31:0] comparaciones_reg;
always @(posedge clk)
  begin
    if (rst)
      begin
        comparaciones_reg <= 'b0;
      end
    else
      begin
        comparaciones_reg <= calcular_c(val_ent, vbeta);
      end
  end

// PWM = portadora < c, registrado
assign pwm = (portadora < comparaciones_reg);

// Pico en el centro del ciclo
reg [31:0] pico_reg;
always @(posedge clk)
  begin
    if (rst)
      begin
        pico_reg <= 'b0;
      end
    else
      begin
        pico_reg <= (portadora == comparaciones_reg);
      end
  end

assign pico = pico_reg;

endmodule
