// 49b-rx-axis: la ruta de recepción entre el bus del AD9361 y el DMA.
// 49a desentrama el canal 1; dos CIC de 29a (R = 8, N = 4) diezman I y Q, y
// una etapa AXI-Stream entrega {Q, I} en 32 bits con TLAST cada PAQ muestras.
// El bus no se puede parar: si el DMA no está listo, la muestra se pierde y
// se cuenta en «desborde».
module rx_axis #(
    parameter R = 8, N = 4, PAQ = 256
) (
    input  wire        clk,
    input  wire        rst,
    input  wire        modo2r,
    input  wire [5:0]  d_r, d_f,
    input  wire        fr_r, fr_f,
    output reg  [31:0] m_axis_tdata,
    output reg         m_axis_tvalid,
    output reg         m_axis_tlast,
    input  wire        m_axis_tready,
    output reg  [15:0] desborde,
    output wire        eng
);
    wire signed [11:0] i0, q0, i1, q1;
    wire               val, err;
    lvds_iq des (.clk(clk), .rst(rst), .modo2r(modo2r), .d_r(d_r), .d_f(d_f),
                 .fr_r(fr_r), .fr_f(fr_f), .i0(i0), .q0(q0), .i1(i1), .q1(q1),
                 .val(val), .err(err), .eng(eng));

    wire signed [15:0] yi, yq;
    wire               yv, yv_q;
    cic_dec #(.R(R), .N(N), .M(1), .WIN(12), .WOUT(16)) cic_i
        (.clk(clk), .rst(rst), .x(i0), .x_val(val), .y(yi), .y_val(yv));
    cic_dec #(.R(R), .N(N), .M(1), .WIN(12), .WOUT(16)) cic_q
        (.clk(clk), .rst(rst), .x(q0), .x_val(val), .y(yq), .y_val(yv_q));

    // etapa AXI-Stream: un registro; sin sitio, la muestra nueva se descarta
    reg [$clog2(PAQ)-1:0] n;
    wire libre = !m_axis_tvalid || m_axis_tready;
    always @(posedge clk)
        if (rst) begin
            m_axis_tvalid <= 1'b0;
            m_axis_tlast  <= 1'b0;
            desborde      <= 16'd0;
            n             <= 0;
        end else begin
            if (m_axis_tready) m_axis_tvalid <= 1'b0;
            if (yv) begin
                if (libre) begin
                    m_axis_tdata  <= {yq, yi};
                    m_axis_tvalid <= 1'b1;
                    m_axis_tlast  <= (n == PAQ - 1);
                    n             <= (n == PAQ - 1) ? 0 : n + 1'b1;
                end else if (desborde != 16'hFFFF) begin
                    desborde <= desborde + 1'b1;
                end
            end
        end
endmodule
