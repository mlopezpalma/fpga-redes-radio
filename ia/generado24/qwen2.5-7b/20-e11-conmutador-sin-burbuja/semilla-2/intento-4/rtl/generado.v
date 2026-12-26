module conmutador_sb #(parameter M=4, parameter S=2, parameter DW=16) (
    input wire clk,
    input wire rst,
    input wire [M*DW-1:0] s_tdata,
    input wire [M-1:0] s_tdest,
    input wire [M-1:0] s_tlast,
    input wire [M-1:0] s_tvalid,
    output reg [S-1:0] m_tready,
    output reg [DW-1:0] m_tdata,
    output reg m_tid,
    output reg m_tlast,
    output reg m_tvalid
);
    // Internal signals
    wire [M-1:0] valid;
    wire [M-1:0] dest;
    wire [M-1:0] last;
    reg [S-1:0] dueno_sal;
    reg [3:0] turno[M];
    reg compartido;
    reg fija;

    // Arbitro
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            m_tvalid <= 0;
            m_tdata <= 0;
            m_tid <= 0;
            m_tlast <= 0;
            m_tready <= 0;
            dueno_sal <= '0;
            for (integer i = 0; i < M; i = i + 1) begin
                turno[i] <= '0;
            end
            compartido <= 0;
            fija <= 0;
        end else begin
            // Compartido y fija
            if (!compartido) begin
                for (integer k = 0; k < S; k = k + 1) begin
                    m_tready[k] <= 0;
                end
            end

            // Determinar dueno_sal
            valid[0] <= s_tvalid[0];
            valid[1] <= s_tvalid[1];
            valid[2] <= s_tvalid[2];
            valid[3] <= s_tvalid[3];
            dest[0] <= s_tdest[0];
            dest[1] <= s_tdest[1];
            dest[2] <= s_tdest[2];
            dest[3] <= s_tdest[3];
            last[0] <= s_tlast[0];
            last[1] <= s_tlast[1];
            last[2] <= s_tlast[2];
            last[3] <= s_tlast[3];

            if (!compartido) begin
                for (integer i = 0; i < M; i = i + 1) begin
                    if (valid[i]) begin
                        m_tid <= i;
                        m_tdata <= s_tdata[(i+1)*DW-1:i*DW];
                        m_tlast <= last[i];
                        dueno_sal <= i;
                        for (integer k = 0; k < M; k = k + 1) begin
                            turno[k] <= {turno[k][3:0], 4'b1};
                        end
                    end else if (!dueno_sal) begin
                        m_tvalid <= 0;
                    end
                end
            end else begin
                for (integer i = 0; i < M; i = i + 1) begin
                    valid[i] <= s_tvalid[i];
                    dest[i] <= s_tdest[i];
                    last[i] <= s_tlast[i];
                    if (s_tvalid[i]) begin
                        m_tid <= i;
                        m_tdata <= s_tdata[(i+1)*DW-1:i*DW];
                        m_tlast <= s_tlast[i];
                        dueno_sal <= i;
                        for (integer k = 0; k < M; k = k + 1) begin
                            turno[k] <= {turno[k][3:0], 4'b1};
                        end
                    end
                end

                if (!any(m_tready)) begin
                    m_tvalid <= 1;
                    for (integer i = 0; i < M; i = i + 1) begin
                        valid[i] <= s_tvalid[i];
                        dest[i] <= s_tdest[i];
                        last[i] <= s_tlast[i];
                        if (s_tvalid[i]) begin
                            m_tid <= i;
                            m_tdata <= s_tdata[(i+1)*DW-1:i*DW];
                            m_tlast <= s_tlast[i];
                            dueno_sal <= i;
                            for (integer k = 0; k < M; k = k + 1) begin
                                turno[k] <= {turno[k][3:0], 4'b1};
                            end
                        end
                    end
                end else begin
                    m_tvalid <= 0;
                    dueno_sal <= '0;
                    for (integer i = 0; i < M; i = i + 1) begin
                        turno[i] <= {turno[i][3:0], 4'b1};
                    end
                end
            end

            // Prioridad fija o rotatoria
            if (fija && dueno_sal != '0) begin
                for (integer k = 0; k < S; k = k + 1) begin
                    if (s_tvalid[k]) begin
                        m_tid <= k;
                        m_tdata <= s_tdata[(k+1)*DW-1:k*DW];
                        m_tlast <= s_tlast[k];
                        dueno_sal <= k;
                        for (integer i = 0; i < M; i = i + 1) begin
                            turno[i] <= {turno[i][3:0], 4'b1};
                        end
                    end
                end
            end
        end
    end

endmodule
