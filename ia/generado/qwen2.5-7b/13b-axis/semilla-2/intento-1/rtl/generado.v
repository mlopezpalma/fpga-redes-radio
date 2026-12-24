module axis_ganancia #(parameter W=16, parameter SH=8, parameter MODO=2) (
    input wire s_tvalid,
    input wire [W-1:0] s_tdata,
    output reg s_tready,
    input wire m_tvalid,
    input wire [W-1:0] m_tdata,
    output reg m_tready,
    output reg m_tlast,
    output reg [W-1:0] y
);
    reg [W-1:0] x;
    reg [W-1:0] g;
    reg [W+SH-1:0] d;
    reg [W-1:0] maxv, minv, sat_d;

    always @(*) begin
        if (MODO == 2) begin
            s_tready = ~r_val;
        end else if (MODO == 1) begin
            s_tready = m_tready & ~s_tvalid;
        end else begin
            s_tready = 1'b0;
        end
    end

    always @(posedge m_tvalid or posedge s_tvalid) begin
        if (m_tvalid) begin
            x <= {W{m_tdata[W-2:0]}}; // Sign extend
            g <= {W{m_tdata[W-1]}};
        end else if (s_tvalid) begin
            x <= {W{s_tdata[W-2:0]}}; // Sign extend
        end
    end

    always @(posedge s_tvalid or posedge m_tvalid) begin
        if (MODO == 2) begin
            d = {{SH{g[W-1]}}, x * g} >> SH;
            maxv = {W+1{1'b1}} - 1;
            minv = -maxv - 1;
            sat_d = max(minv, min(maxv, d));
        end else begin
            d = {{SH{g[W-1]}}, x * g} >> SH;
        end
    end

    always @(posedge m_tvalid or posedge s_tvalid) begin
        if (MODO == 2) begin
            y <= {W{sat_d[W-2:0]}}; // Sign extend
            r_val = 1'b1;
        end else begin
            y <= d[W-1:0];
        end
    end

    always @(posedge m_tvalid or posedge s_tvalid) begin
        if (MODO == 2) begin
            #1; // Small delay to ensure r_val is stable before m_tready is asserted
            m_tready <= 1'b1;
        end else begin
            m_tready <= 1'b0;
        end
    end

    always @(posedge s_tvalid or posedge m_tvalid) begin
        if (MODO == 2) begin
            #1; // Small delay to ensure r_val is stable before s_tready is asserted
            s_tready <= ~r_val;
        end else begin
            s_tready <= 1'b0;
        end
    end

    always @(posedge m_tvalid or posedge s_tvalid) begin
        if (MODO == 2) begin
            #1; // Small delay to ensure r_val is stable before m_tlast is asserted
            m_tlast <= ~r_val;
        end else begin
            m_tlast <= 0;
        end
    end
endmodule
