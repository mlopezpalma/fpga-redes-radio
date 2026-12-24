// 13b-axis: etapa AXI-Stream que multiplica cada muestra por una ganancia,
// y = sat((x * g) >>> SH), con contrapresión (TREADY). MODO elige el registro:
//   0 «espera»:    s_tready = registro vacío; da como mucho un dato cada 2 ciclos
//   1 «segmentado»: s_tready = vacío o m_tready; caudal 1, pero TREADY pasa
//                   de la salida a la entrada por lógica combinacional
//   2 «skid»:      registro de salida y otro de reserva; caudal 1 y s_tready
//                   sale directamente de un biestable
module axis_ganancia #(
    parameter W = 16, SH = 8, MODO = 2
) (
    input  wire                clk,
    input  wire                rst,
    input  wire signed [15:0]  ganancia,      // Q7.8 con SH = 8
    input  wire signed [W-1:0] s_axis_tdata,
    input  wire                s_axis_tlast,
    input  wire                s_axis_tvalid,
    output wire                s_axis_tready,
    output reg  signed [W-1:0] m_axis_tdata,
    output reg                 m_axis_tlast,
    output reg                 m_axis_tvalid,
    input  wire                m_axis_tready
);
    // ---- el cálculo: un producto (DSP), un desplazamiento y la saturación
    localparam MAXV = (1 << (W - 1)) - 1;
    wire signed [W+15:0] p = s_axis_tdata * ganancia;
    wire signed [W+15:0] d = p >>> SH;
    wire signed [W-1:0]  y = (d >  MAXV)     ? MAXV :
                             (d < -MAXV - 1) ? -MAXV - 1 : d[W-1:0];

    reg signed [W-1:0] r_dato;                // registro de reserva (skid)
    reg                r_last, r_val;
    wire entra = s_axis_tvalid & s_axis_tready;
    wire sale  = m_axis_tvalid & m_axis_tready;

    generate
    if (MODO == 0) begin : espera
        assign s_axis_tready = ~m_axis_tvalid;
        always @(posedge clk)
            if (rst) m_axis_tvalid <= 1'b0;
            else if (sale) m_axis_tvalid <= 1'b0;
            else if (entra) begin
                m_axis_tvalid <= 1'b1;
                m_axis_tdata  <= y;
                m_axis_tlast  <= s_axis_tlast;
            end
    end else if (MODO == 1) begin : segmentado
        assign s_axis_tready = ~m_axis_tvalid | m_axis_tready;
        always @(posedge clk)
            if (rst) m_axis_tvalid <= 1'b0;
            else if (s_axis_tready) begin
                m_axis_tvalid <= s_axis_tvalid;
                if (s_axis_tvalid) begin
                    m_axis_tdata <= y;
                    m_axis_tlast <= s_axis_tlast;
                end
            end
    end else begin : skid
        assign s_axis_tready = ~r_val;        // solo depende de un biestable
        always @(posedge clk)
            if (rst) begin
                m_axis_tvalid <= 1'b0;
                r_val <= 1'b0;
            end else if (~m_axis_tvalid | m_axis_tready) begin
                if (r_val) begin              // primero sale lo guardado
                    m_axis_tdata  <= r_dato;
                    m_axis_tlast  <= r_last;
                    m_axis_tvalid <= 1'b1;
                    r_val <= 1'b0;
                end else begin
                    m_axis_tvalid <= entra;
                    if (entra) begin
                        m_axis_tdata <= y;
                        m_axis_tlast <= s_axis_tlast;
                    end
                end
            end else if (entra) begin         // salida parada: a la reserva
                r_dato <= y;
                r_last <= s_axis_tlast;
                r_val  <= 1'b1;
            end
    end
    endgenerate
endmodule
