module axis_ganancia #(parameter W=16, parameter SH=8, parameter MODO=2) (
    input wire s_tvalid,
    input wire [W-1:0] s_tdata,
    output wire s_tready,
    input wire m_tvalid,
    output reg [W-1:0] m_tdata,
    output wire m_tlast,
    output wire m_tvalid_out
);

    // Ganancia de 16 bits con signo
    reg [15:0] g;
    assign g = 16'b0; // Inicialización, debe ser reemplazada por la señal real

    // Salida sat((x*g) >>> SH)
    wire signed [W-1:0] y;
    always @(*) begin
        if (g == 16'd0) begin
            y = s_tdata;
        end else begin
            y = {SH{1'b0}} + (s_tdata * g >> SH);
        end
    end

    // Saturación bit a bit
    wire signed [W-1:0] sat_y;
    always @(*) begin
        if (g == 16'd0) begin
            sat_y = s_tdata;
        end else begin
            sat_y = $signed({(W-1){y[W-1]}}, y);
        end
    end

    // TDATA de salida
    assign m_tdata = sat_y;

    // TLAST de salida
    assign m_tlast = s_tvalid & m_tready;

    // Manejo del modo
    reg r_val;
    always @(posedge s_tvalid or posedge m_tready) begin
        if (MODO == 2 && ~m_tready) begin
            r_val <= ~r_val;
        end
    end

    // TVALID de salida
    assign m_tvalid_out = s_tvalid & (~MODO || m_tready);

    // S_TREADY según el modo
    always @(*) begin
        if (MODO == 0) begin
            s_tready = 1'b1;
        end else if (MODO == 1) begin
            s_tready = ~m_tvalid_out;
        end else if (MODO == 2) begin
            s_tready = ~r_val;
        end
    end

endmodule
