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
    localparam T = 2;
    reg [M-1:0] dueno;
    reg [S-1:0][T-1:0] turno;
    reg [M-1:0] ocupada;
    reg [M-1:0] valid;
    reg [M-1:0] last;
    reg [M-1:0] dest;
    reg [M*DW-1:0] paquete[M-1:0];
    reg [M-1:0] pos;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            dueno <= 0;
            turno[0] <= 0;
            turno[1] <= 0;
            ocupada <= 0;
            valid <= 0;
            last <= 0;
            dest <= 0;
            paquete <= 0;
            pos <= 0;
            m_tready <= 0;
            m_tdata <= 0;
            m_tid <= 0;
            m_tlast <= 0;
            m_tvalid <= 0;
        end else begin
            valid <= s_tvalid;
            last <= {M{1'b0}} + (s_tlast);
            dest <= {M{2'b0}} + ((s_tdest >> M));
            paquete <= {M{DW{1'b0}}};
            pos <= 0;

            for (integer i = 0; i < M; i = i + 1) begin
                if (valid[i]) begin
                    if (pos[i] == DW - 1) begin
                        m_tdata <= paquete[i];
                        m_tid <= dest[i];
                        m_tlast <= last[i];
                        m_tvalid <= 1;
                        pos[i] <= 0;
                        valid[i] <= 0;
                    end else begin
                        pos[i] <= pos[i] + 1;
                    end
                end
            end

            reg [S-1:0] mv, ml, mid;
            {mv, ml, mid} = salidas(valid, dest, paquete, last);
            m_tready <= (sr & mv);

            flanco(valid, dest, paquete, last, sr, (compartido == 0), (fija == 0));
        end
    end

    function [S-1:0] salidas(input [M-1:0] valid, input [M-1:0] dest, input [M*DW-1:0] paquete, input [M-1:0] last);
        reg [S-1:0] mv = 0;
        reg [S-1:0] ml = 0;
        reg [S-1:0] mid = 0;

        for (integer k = 0; k < S; k = k + 1) begin
            if ((ocupada[k]) && (m_tready[k])) begin
                mv[k] = 1;
                ml[k] = last[dest[k]];
                mid[k] = dest[k];
            end
        end

        return {mv, ml, mid};
    endfunction

    function void flanco(input [M-1:0] valid, input [M-1:0] dest, input [M*DW-1:0] paquete, input [M-1:0] last, input [S-1:0] sr, input compartido, input fija);
        reg [S-1:0] mv = salidas(valid, dest, paquete, last)[0];
        reg [S-1:0] ml = salidas(valid, dest, paquete, last)[1];
        reg [S-1:0] mid = salidas(valid, dest, paquete, last)[2];

        for (integer k = 0; k < S; k = k + 1) begin
            if ((mv[k]) && (sr[k])) begin
                ocupada[k] <= 0;
            end else if (!compartido) begin
                reg [M-1:0] g = elige({valid[i] && dest[i] == k for i in {0:M-1}}, turno[k], fija);
                if (g != -1) begin
                    dueno[g] <= k;
                    ocupada[k] <= 1;
                    turno[k] <= (g + 1) % M;
                end
            end else begin
                reg [M-1:0] g = elige({valid[i] for i in {0:M-1}}, turno[S], fija);
                if (g != -1) begin
                    dueno[g] <= k;
                    ocupada[k] <= 1;
                    turno[S] <= (g + 1) % M;
                end
            end
        end
    endfunction

    function [M-1:0] elige(input [M-1:0] peticiones, input turno, input fija);
        reg g = -1;

        if (!fija) begin
            for (integer k = 0; k < M; k = k + 1) begin
                if ((peticiones[k]) && (k == turno)) begin
                    g <= k;
                    break;
                end else if ((peticiones[k]) && (k != turno)) begin
                    g <= -1;
                    break;
                end
            end
        end else begin
            for (integer k = 0; k < M; k = k + 1) begin
                if (peticiones[k]) begin
                    g <= k;
                    break;
                end
            end
        end

        return g;
    endfunction
endmodule
