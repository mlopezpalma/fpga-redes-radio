module axis_ganancia #(
  parameter W = 16,
  parameter SH = 8,
  parameter MODO = 2
) (
  input wire clk,
  input wire rst_n,

  // Entrada AXI-Stream (modo 0, 1 o 2)
  axis_stream_t m_axis [
    (MODO == 0 ? 1 : 3)
  ],

  // Salida AXI-Stream (modo 2: skid)
  axis_stream_t s_axis [

    // MODO 2: skid
    (MODO == 2 ? 1 : 0)
  ]
);

// Registros de estado
reg signed [W - 1 : 0] x_reg;
reg signed [15 : 0] g_reg;

// Biestable para modo 2
reg r_val_reg, s_tready_reg;

always @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    x_reg <= 'b0;
    g_reg <= 'b0;
    r_val_reg <= 'b0;
    s_tready_reg <= 'b0;
  end else begin
    // Operación de ganancia con saturación (bit a bit)
    x_reg <= m_axis[0].TDATA[W - 1 : 0];
    g_reg <= m_axis[0].TDATA[15 : W];

    if (m_axis[0].TVALID && !r_val_reg) begin
      s_axis[0].TDATA[SH +: W - SH] <= {x_reg >> SH, 16'b0};
      s_axis[0].TVALID <= 1;
      s_axis[0].TLAST <= m_axis[0].TLAST;
      r_val_reg <= 1;
    end else if (m_axis[0].TVALID && r_val_reg) begin
      // MODO 2: skid
      if (MODO == 2) begin
        s_axis[0].TDATA[SH +: W - SH] <= {x_reg >> SH, 16'b0};
        s_axis[0].TVALID <= 1;
        s_axis[0].TLAST <= m_axis[0].TLAST;
        r_val_reg <= 0;
      end else begin
        // MODO 1 y 2 con la fuente siempre dispuesta (p = 1)
        s_axis[0].TDATA[SH +: W - SH] <= {x_reg >> SH, 16'b0};
        s_axis[0].TVALID <= 1;
        s_axis[0].TLAST <= m_axis[0].TLAST;
      end
    end else begin
      // MODO 2: skid
      if (MODO == 2) begin
        r_val_reg <= !m_axis[0].TREADY;
      end
    end

    // Salida TREADY en modo 1 y 2
    s_tready_reg <= (~r_val_reg) && (MODO != 0);
  end
end

// Entrada TVALID de la salida no cambia mientras se espera TREADY
assign s_axis[0].TVALID = m_axis[0].TVALID;

endmodule
