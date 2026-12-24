// axis_ganancia.v

module axis_ganancia #(
    parameter W = 16,
    parameter SH = 8,
    parameter MODO = 2
) (
    input wire clk,
    input wire rst_n,

    // Entrada AXI-Stream
    axis_t m_axis [0].tdata(x),
    axis_t m_axis [0].tvalid(m_tvalid),

    // Salida AXI-Stream
    output reg signed [W-1:0] s_axis [0].tdata(y),
    output wire s_axis [0].tvalid(s_tvalid),
    output wire s_axis [0].tlast(s_tlstrm),

    // Entrada MODO 2 (skid)
    input wire r_val,
    output reg signed [W-1:0] skid,

    // Salida MODO 2 (skid)
    output wire skid_valid
);

// Registro de salida vacío en MODO 0
reg [W-1:0] s_axis_0_tdata_empty;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        s_axis_0_tdata_empty <= '0;
    end else begin
        // En MODO 0, la salida vacía no cambia mientras se espera TREADY
        s_axis_0_tdata_empty <= m_axis [0].tvalid ? m_axis [0].tdata : s_axis_0_tdata_empty;
    end
end

// Registro de salida con ganancia en MODO 1 y 2
reg signed [W-1:0] s_axis_0_tdata;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        s_axis_0_tdata <= '0;
    end else begin
        // En MODO 1 y 2, la salida con ganancia no cambia mientras se espera TREADY
        s_axis_0_tdata <= m_axis [0].tvalid ? (m_axis [0].tdata * g) >>> SH : s_axis_0_tdata;
    end
end

// Registro de salida vacío en MODO 2 (skid)
reg [W-1:0] skid_empty;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        skid_empty <= '0;
    end else begin
        // En MODO 2, la salida vacía no cambia mientras se espera TREADY
        skid_empty <= m_axis [0].tvalid ? m_axis [0].tdata : skid_empty;
    end
end

// Registro de salida con ganancia en MODO 2 (skid)
reg signed [W-1:0] skid_data;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        skid_data <= '0;
    end else begin
        // En MODO 2, la salida con ganancia no cambia mientras se espera TREADY
        skid_data <= m_axis [0].tvalid ? (m_axis [0].tdata * g) >>> SH : skid_data;
    end
end

// Biestable para MODO 2 (skid)
reg skid_valid_reg;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        skid_valid_reg <= '0;
    end else begin
        // En MODO 2, la salida vacía no cambia mientras se espera TREADY
        skid_valid_reg <= m_axis [0].tvalid ? ~r_val : skid_valid_reg;
    end
end

// Salidas
assign s_axis [0].tdata = MODO == 1 || MODO == 2 ? s_axis_0_tdata : s_axis_0_tdata_empty;
assign s_axis [0].tvalid = m_axis [0].tvalid && (MODO == 0 || skid_valid_reg);
assign s_axis [0].tlast = m_axis [0].tvalid && m_axis [0].tlast;

// Entrada MODO 2 (skid)
assign skid = MODO == 2 ? skid_data : '0;
assign skid_valid = MODO == 2 ? skid_valid_reg : '0;

endmodule
