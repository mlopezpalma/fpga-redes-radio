module axis_ganancia #(
    parameter W = 16, // Width of input data and gain
    parameter SH = 8, // Shift amount for saturation
    localparam MODO = 2 // Mode: 0 - empty ready, 1 - tready or m_tready, 2 - skid buffer with one extra element
) (
    input wire s_aclk,
    input wire s_aresetn,
    input wire [W-1:0] s_axis_tdata,
    output reg s_axis_tvalid,
    input wire s_axis_tlast,
    input wire s_axis_tready,
    output reg m_axis_tvalid,
    output reg [W-1:0] m_axis_tdata,
    output reg m_axis_tlast,
    input wire m_axis_tready
);
    reg [W-1:0] buffer;
    reg r_val;

    always @(posedge s_aclk or negedge s_aresetn) begin
        if (!s_aresetn) begin
            s_axis_tvalid <= 0;
            m_axis_tvalid <= 0;
            buffer <= 0;
            r_val <= 0;
        end else begin
            // Skid Buffer Mode (MODO = 2)
            if (MODO == 2 && !m_axis_tready) begin
                r_val <= ~r_val;
            end

            s_axis_tvalid <= 1'b0;
            m_axis_tdata <= 0;
            m_axis_tlast <= 0;

            // Fill buffer on valid data and ready in skid mode
            if (MODO == 2 && s_axis_tready) begin
                buffer <= s_axis_tdata;
                r_val <= 1;
            end

            // Valid output when tready is high or in MODO 1
            if ((MODO == 1 || m_axis_tready) && s_axis_tlast) begin
                s_axis_tvalid <= 1;
                buffer <= s_axis_tdata;
            end

            if (s_axis_tlast && MODO == 2) begin // Skid buffer mode, last element
                r_val <= 0;
            end

            if ((MODO == 1 || m_axis_tready) && s_axis_tvalid) begin
                m_axis_tvalid <= 1;
                m_axis_tdata <= (buffer * {W{s_axis_tdata[W-1]}}) >> SH; // Saturation and shift
                m_axis_tlast <= s_axis_tlast;

                if (MODO == 2 && r_val) begin // Skid buffer mode, last element
                    buffer <= 0;
                end
            end

            // Mode 0: Wait for ready
            if (MODO == 0 && s_axis_tready) begin
                m_axis_tvalid <= 1;
                m_axis_tdata <= buffer >> SH; // Saturation and shift
                m_axis_tlast <= s_axis_tlast;
            end
        end
    end

endmodule
