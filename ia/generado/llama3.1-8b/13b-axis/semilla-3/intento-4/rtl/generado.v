module axis_ganancia #(
  parameter W = 16,
  parameter SH = 8,
  parameter MODO = 2
) (
  input wire clk,
  input wire rst_n,

  // Entrada AXI-Stream (modo 0, 1 o 2)
  axis_stream_t m_axis,

  // Salida AXI-Stream (modo 2: skid)
  output wire s_axis_TVALID,
  output wire [W-1:0] s_axis_TDATA,
  output reg s_axis_TLAST,
  output reg s_axis_TREADY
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
    x_reg <= m_axis.TDATA[W - 1 : 0];
    g_reg <= m_axis.TDATA[15 : W];

    if (m_axis.TVALID && !r_val_reg) begin
      s_axis_TDATA[SH +: W - SH] <= {x_reg >> SH, 16'b0};
      s_axis_TVALID <= 1;
      s_axis_TLAST <= m_axis.TLAST;
      r_val_reg <= 1;
    end else if (m_axis.TVALID && r_val_reg) begin
      // MODO 2: skid
      if (MODO == 2) begin
        s_axis_TDATA[SH +: W - SH] <= {x_reg >> SH, 16'b0};
        s_axis_TVALID <= 1;
        s_axis_TLAST <= m_axis.TLAST;
        r_val_reg <= 0;
      end else begin
        // MODO 1 y 2 con la fuente siempre dispuesta (p = 1)
        s_axis_TDATA[SH +: W - SH] <= {x_reg >> SH, 16'b0};
        s_axis_TVALID <= 1;
        s_axis_TLAST <= m_axis.TLAST;
      end
    end else begin
      // MODO 2: skid
      if (MODO == 2) begin
        r_val_reg <= !m_axis.TREADY;
      end
    end

    // Salida TREADY en modo 1 y 2
    s_tready_reg <= (~r_val_reg) && (MODO != 0);
    s_axis_TREADY <= s_tready_reg;
  end
end

// Entrada TVALID de la salida no cambia mientras se espera TREADY
assign s_axis_TVALID = m_axis.TVALID;

endmodule
