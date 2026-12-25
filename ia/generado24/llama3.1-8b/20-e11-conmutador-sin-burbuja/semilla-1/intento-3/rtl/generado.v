module conmutador_sb #(
    parameter M = 4,
    parameter S = 2,
    parameter DW = 16
) (
    input clk,
    input rst,

    // señales de entrada (maestros)
    input [M * DW - 1 : 0] s_tdata,
    input [M - 1 : 0] s_tdest,
    input [S - 1 : 0] s_tvalid,
    output reg [S - 1 : 0] m_tready,

    // señales de salida (esclavos)
    output reg [DW * S - 1 : 0] m_tdata,
    output reg [S - 1 : 0] m_tid,
    output reg [S - 1 : 0] m_tlast,
    output reg [S - 1 : 0] m_tvalid,

    // señales de control
    input logic compartido,
    input logic fija
);

reg [M - 1 : 0] ocupada;
reg [M - 1 : 0] dueno;
reg [S + 1 - 1 : 0] turno;

always @(posedge clk) begin
    if (rst) begin
        ocupada <= '0;
        dueno <= '0;
        turno <= '0;
    end else begin
        // actualiza el estado de la conmutación
        for (int i = 0; i < S; i++) begin
            if (s_tvalid[i] && !ocupada[dueno[i]]) begin
                ocupada[dueno[i]] <= 1;
                dueno[i] <= dueno[i];
                turno[S] <= (dueno[i] + 1) % M;
            end
        end

        // actualiza el estado de la conmutación compartida
        if (!compartido) begin
            for (int i = 0; i < S; i++) begin
                if (!ocupada[i]) begin
                    ocupada[dueno[i]] <= 1;
                    dueno[i] <= dueno[i];
                    turno[i] <= (dueno[i] + 1) % M;
                end
            end
        end

        // actualiza el estado de la conmutación fija
        if (!fija) begin
            for (int i = 0; i < S; i++) begin
                if (!ocupada[dueno[i]]) begin
                    ocupada[dueno[i]] <= 1;
                    dueno[i] <= dueno[i];
                    turno[S] <= (dueno[i] + 1) % M;
                end
            end
        end

        // actualiza las señales de salida
        m_tvalid <= '0;
        m_tid <= '0;
        m_tlast <= '0;
        for (int i = 0; i < S; i++) begin
            if (s_tvalid[i] && ocupada[dueno[i]]) begin
                m_tvalid[i] <= s_tvalid[i];
                m_tid[i] <= dueno[i];
                m_tlast[i] <= s_tlast[dueno[i]];
                m_tdata[i] <= s_tdata[(DW * dueno[i]) +: DW];
            end
        end

        // actualiza las señales de entrada
        for (int i = 0; i < M; i++) begin
            if (s_tvalid[i] && ocupada[dueno[i]]) begin
                m_tready[i] <= 1;
            end
        end
    end
end

assign compartido = fija;

always @(posedge clk) begin
    if (!fija) begin
        for (int i = 0; i < S; i++) begin
            if (s_tvalid[i] && !ocupada[dueno[i]]) begin
                ocupada[dueno[i]] <= 1;
                dueno[i] <= dueno[i];
                turno[S] <= (dueno[i] + 1) % M;
            end
        end
    end

    if (!compartido) begin
        for (int i = 0; i < S; i++) begin
            if (!ocupada[i]) begin
                ocupada[dueno[i]] <= 1;
                dueno[i] <= dueno[i];
                turno[i] <= (dueno[i] + 1) % M;
            end
        end
    end

    // actualiza las señales de salida
    m_tvalid <= '0;
    m_tid <= '0;
    m_tlast <= '0;
    for (int i = 0; i < S; i++) begin
        if (s_tvalid[i] && ocupada[dueno[i]]) begin
            m_tvalid[i] <= s_tvalid[i];
            m_tid[i] <= dueno[i];
            m_tlast[i] <= s_tlast[dueno[i]];
            m_tdata[i] <= s_tdata[(DW * dueno[i]) +: DW];
        end
    end

    // actualiza las señales de entrada
    for (int i = 0; i < M; i++) begin
        if (s_tvalid[i] && ocupada[dueno[i]]) begin
            m_tready[i] <= 1;
        end
    end
end

endmodule
