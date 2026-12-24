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
            // Skid buffer mode (MODO == 2)
            if (MODO == 2 && !m_axis_tready) begin
                r_val <= ~r_val;
            end

            // Handle s_axis_tdata and tvalid
            if (s_axis_tready) begin
                if (MODO != 0) begin
                    buffer <= s_axis_tdata;
                    if (s_axis_tlast) begin
                        s_axis_tvalid <= 1;
                    end else begin
                        s_axis_tvalid <= 0;
                    end
                end
            end

            // Handle m_axis_tready and tvalid
            if (m_axis_tready || MODO == 1) begin
                m_axis_tvalid <= 1;
                m_axis_tdata <= buffer >> SH;
                m_axis_tlast <= s_axis_tlast;

                if (s_axis_tlast && MODO == 2) begin // Skid buffer mode, last element
                    r_val <= 0;
                end

                if (MODO == 2) begin // Skid buffer mode
                    buffer <= 0;
                end
            end else if (MODO == 0 && s_axis_tready) begin // Wait for ready
                m_axis_tvalid <= 1;
                m_axis_tdata <= buffer >> SH;
                m_axis_tlast <= s_axis_tlast;
            end

            // Set s_axis_tvalid to 0 when no data is available in skid buffer mode (MODO == 2)
            if (!s_axis_tready && MODO == 2) begin
                s_axis_tvalid <= 0;
            end
        end
    end

endmodule
