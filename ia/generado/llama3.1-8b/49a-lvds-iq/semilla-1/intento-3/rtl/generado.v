// lvds_iq.v

module lvds_iq(
  // entradas
  input wire clk,
  input wire rst,

  // LVDS de recepción
  input wire [5:0] d_r,    // flanco de subida
  input wire [5:0] d_f,    // flanco de bajada

  input wire [1:0] fr_r,   // bits de trama en el flanco de subida
  input wire [1:0] fr_f,   // bits de trama en el flanco de bajada

  // modo 2R2T (canal 1 seguido del canal 2)
  input wire modo2r,

  // salidas
  output reg signed[11:0] i0_out,
  output reg signed[11:0] q0_out,
  output reg signed[11:0] i1_out,
  output reg signed[11:0] q1_out,

  output reg [1:0] val_out,   // valor de la trama (1 si toda la trama es correcta)
  output reg err_out,         // error en la trama (1 ciclo si la trama falla estando enganchado)

  output reg eng_out          // enganchado
);

// registro para las entradas del LVDS
reg [5:0] r_r, r_f;
reg [1:0] r_frr, r_frf;

// registro para el par alineado {d_r, d_f} o {d_f anterior, d_r}
reg [5:0] a, b;
reg fase; // 0 si la trama sube en el flanco de subida, 1 si lo hace en el de bajada

// registro para las muestras
reg signed[11:0] im, qm;
reg signed[11:0] ti0, tq0;

// registro para el bit de enganchado y la trama buena o mala
reg pos, eng, buena;
reg [1:0] i0, q0, i1, q1;
reg val, err;

// registro para el bit de baja en la trama
reg pv;

// registro para el bit anterior de baja en la trama
reg fb_ant;

// registro para los bits de trama en el par alineado {d_r, d_f} o {d_f anterior, d_r}
reg [1:0] fa, fb;
reg p_frf; // bits de trama en el flanco de bajada del último par

function reg signed[11:0] s12 (input reg signed[11:0] v);
  if (v[11]) begin
    return v - 2048;
  end else begin
    return v;
  end
endfunction

initial begin
  // reset a cero
  rst = 1'b1;
  clk = 1'b0;
  modo2r = 1'b0;

  #10
  rst = 1'b0;

end

always @(posedge clk) begin
  if (rst == 1'b1) begin
    // reset a cero
    r_r <= 6'b000000;
    r_f <= 6'b000000;
    r_frr <= 2'b00;
    r_frf <= 2'b00;

    a <= 6'b000000;
    b <= 6'b000000;
    fase <= 1'b0;

    im <= 12'b000000000000;
    qm <= 12'b000000000000;
    ti0 <= 12'b000000000000;
    tq0 <= 12'b000000000000;

    pos <= 1'b0;
    eng <= 1'b0;
    buena <= 1'b0;
    i0 <= 12'b000000000000;
    q0 <= 12'b000000000000;
    i1 <= 12'b000000000000;
    q1 <= 12'b000000000000;

    val <= 2'b00;
    err <= 1'b0;

    pv <= 1'b0;
    fb_ant <= 1'b0;
    fa <= 2'b00;
    fb <= 2'b00;
    p_frf <= 2'b00;
  end else begin
    // registro de las entradas del LVDS
    r_r <= d_r;
    r_f <= d_f;

    // registro para el par alineado {d_r, d_f} o {d_f anterior, d_r}
    if (fase == 1'b0) begin
      a <= r_r;
      b <= r_f;
      fa <= fr_r;
      fb <= fr_f;
      p_frf <= r_frf;
    end else begin
      a <= r_f;
      b <= r_r;
      fa <= r_frr;
      fb <= r_frf;
      p_frf <= 2'b00;
    end

    // registro para las muestras
    if (fb == 1'b0) begin
      im <= s12(a << 6 | b);
      qm <= s12(qm << 6 | fa);
      ti0 <= im;
      tq0 <= qm;
      i0 <= ti0;
      q0 <= tq0;

      if (pv == 1'b1) begin
        pos <= pos + 1;
        eng <= buena & (pos != 3 ? 1'b0 : 1'b1);
        val <= eng & buena;
      end
    end else begin
      i1 <= im;
      q1 <= qm;

      if (pv == 1'b1) begin
        pos <= pos + 1;
        eng <= buena & (pos != 3 ? 1'b0 : 1'b1);
        val <= eng & buena;
      end
    end

    // registro para el bit de baja en la trama
    pv <= fa & fb;

    // registro para el bit anterior de baja en la trama
    if (pv == 1'b0) begin
      fb_ant <= fb;
    end else begin
      fb_ant <= 1'b0;
    end

    // registro para las muestras
    if (fb == 1'b0 && pv == 1'b1) begin
      fase <= 1'b1 - fase;
      pos <= 0;

      im <= s12(im << 6 | a);
      qm <= s12(qm << 6 | b);
      ti0 <= im;
      tq0 <= qm;
      i0 <= ti0;
      q0 <= tq0;

      buena <= fb_ant & fa;
    end

    // registro para el bit de baja en la trama
    pv <= pv & (fb == 1'b0);

    // registro para el bit anterior de baja en la trama
    fb_ant <= fb_ant & (~pv | fb);
  end
end

// salida del diseño
assign i0_out = i0;
assign q0_out = q0;
assign i1_out = i1;
assign q1_out = q1;

assign val_out = val;
assign err_out = err;

assign eng_out = eng;

endmodule
