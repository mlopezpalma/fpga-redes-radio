module axis_ganancia #(
  parameter W = 16, // Ancho de los datos (bits)
  parameter SH = 8, // Desplazamiento hacia la derecha (bits)
  parameter MODO = 2 // Modo de funcionamiento del módulo
) (
  input wire signed [W-1:0] m_tdata, // Datos de entrada en modo segmentado o skid
  input wire m_tvalid, // TVALID de entrada
  output reg signed [W-1:0] s_tdata, // Datos de salida
  output reg s_tvalid, // TVALID de salida
  output reg s_tready, // TREADY de salida
  output reg r_val, // Valor del registro de salida (skid)
  input wire m_tlast, // TLAST de entrada
  input wire [W-1:0] x, // Datos en modo espera
  input wire signed [15:0] g, // Ganancia en modo espera
  output reg tready, // TREADY para el registro de salida (skid)
  input wire clk, // Reloj del sistema
  input wire rst_n // Reset asincrono
);

// Registro de salida (skid) con valor y TVALID
reg [W-1:0] s_tdata_reg;
reg s_tvalid_reg;

// Biestable para sincronizar la salida con la entrada en modo skid
reg tready_reg;

always @(posedge clk or posedge rst_n) begin
  // Reset asincrono
  if (~rst_n) begin
    r_val <= 1'b0;
    s_tdata_reg <= 0;
    s_tvalid_reg <= 1'b0;
    tready_reg <= 1'b0;
  end

  // MODO 2 (skid)
  else if (MODO == 2) begin
    r_val <= ~m_tvalid;
    s_tdata_reg <= {x * g >> SH};
    s_tvalid_reg <= m_tlast & m_tvalid;
    tready_reg <= ~r_val;
  end

  // MODO 1 (segmentado)
  else if (MODO == 1) begin
    s_tdata_reg <= {m_tdata * g >> SH};
    s_tvalid_reg <= m_tvalid | m_tlast;
    tready_reg <= m_tready & ~s_tvalid_reg;
  end

  // MODO 0 (espera)
  else if (MODO == 0) begin
    s_tdata_reg <= {x * g >> SH};
    s_tvalid_reg <= m_tlast & m_tvalid;
    tready_reg <= 1'b0; // Vacío para evitar TREADY activo sin datos
  end

  // Actualizar las salidas
  s_tdata <= s_tdata_reg;
  s_tvalid <= s_tvalid_reg;
  s_tready <= tready_reg;
end

// Sincronización de la salida con el reloj del sistema (modo skid)
always @(posedge clk or posedge rst_n) begin
  if (~rst_n) begin
    tready <= 1'b0;
  end

  // MODO 2 (skid)
  else if (MODO == 2 && ~r_val) begin
    tready <= tready_reg;
  end
end

// Entrada de TREADY en modo segmentado o skid
input wire m_tready;

endmodule // axis_ganancia
