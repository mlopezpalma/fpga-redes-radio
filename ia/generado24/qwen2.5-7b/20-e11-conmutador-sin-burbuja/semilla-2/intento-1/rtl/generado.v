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
    reg [M-1:0] turno;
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
            turno <= '0;
            compartido <= 0;
            fija <= 0;
        end else begin
            // Compartido y fija
            if (compartido) begin
                if (!any(m_tready)) begin
                    m_tvalid <= 1;
                end else begin
                    m_tvalid <= 0;
                end
            end else begin
                for (integer i = 0; i < S; i = i + 1) begin
                    m_tready[i] <= 0;
                end
            end

            // Determinar dueno_sal
            if (!compartido) begin
                for (integer k = 0; k < S; k = k + 1) begin
                    if (s_tvalid[k] && s_tdest[k] == m_tid) begin
                        dueno_sal <= k;
                        turno[m_tid] <= {turno[m_tid][3:0], 4'b1};
                    end
                end
            end

            // Salidas combinacionales
            valid <= s_tvalid;
            dest <= s_tdest;
            last <= s_tlast;

            if (compartido) begin
                for (integer k = 0; k < S; k = k + 1) begin
                    m_tready[k] <= 0;
                    if (s_tvalid[k]) begin
                        m_tid <= k;
                        m_tdata <= s_tdata[(k+1)*DW-1:k*DW];
                        m_tlast <= s_tlast[k];
                        m_tvalid <= 1;
                        dueno_sal <= k;
                        turno[m_tid] <= {turno[m_tid][3:0], 4'b1};
                    end
                end
            end else begin
                for (integer i = 0; i < M; i = i + 1) begin
                    if (valid[i]) begin
                        m_tdata <= s_tdata[(dest[i]+1)*DW-1:dest[i]*DW];
                        m_tid <= dest[i];
                        m_tlast <= last[i];
                        m_tvalid <= 1;
                        dueno_sal[dest[i]] <= i;
                        turno[m_tid] <= {turno[m_tid][3:0], 4'b1};
                    end
                end
            end

            // Prioridad fija o rotatoria
            if (fija) begin
                for (integer k = 0; k < S; k = k + 1) begin
                    if (s_tvalid[k] && m_tready[k]) begin
                        dueno_sal <= k;
                        turno[m_tid] <= {turno[m_tid][3:0], 4'b1};
                    end
                end
            end
        end
    end

endmodule
