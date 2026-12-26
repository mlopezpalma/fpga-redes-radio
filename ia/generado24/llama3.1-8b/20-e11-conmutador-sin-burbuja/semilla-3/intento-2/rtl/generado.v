module conmutador_sb #(parameter M=4, S=2, DW=16) (
    input clk,
    input rst,
    output logic [M*DW-1:0] s_tdata,
    output logic [S-1:0] s_tdest,
    output logic [S-1:0] s_tlast,
    output logic [S-1:0] s_tvalid,
    output logic [M-1:0] m_tready,

    input logic m_tdata,
    input logic [M-1:0] m_tid,
    input logic m_tlast,
    input logic m_tvalid
);

logic [M*DW-1:0] data;
logic [S-1:0] dest, last;
logic [S-1:0] valid, ready;

logic ocupada[S];
logic dueno[S];

always_ff @(posedge clk) begin
    if (rst) begin
        ocupada <= 'b0;
        dueno <= 'b0;
    end else begin
        // flanco de reloj
        for (int i = 0; i < S; i++) begin
            if (ocupada[i] && valid[dueno[i]]) begin
                ocupada[i] <= 1'b0;
            end
        end

        // asignación de peticiones y ganador por salida
        logic [M-1:0] peticion[S];
        for (int i = 0; i < S; i++) begin
            peticion[i] = 'b0;
            for (int j = 0; j < M; j++) begin
                if (!ocupada[j]) begin
                    peticion[i][j] <= valid[j];
                end
            end
        end

        logic [M-1:0] ganador[S];
        for (int i = 0; i < S; i++) begin
            ganador[i] = 'b0;
            if (!ocupada[i]) begin
                ganador[i] <= elige(peticion[i], turno[i], fija);
            end
        end

        // asignación de ocupada y dueno por entrada
        for (int i = 0; i < M; i++) begin
            if (!ocupada[dest[i]]) begin
                ocupada[dest[i]] <= 1'b1;
                dueno[dest[i]] <= i;
            end
        end

        // asignación de valid y ready por salida
        for (int i = 0; i < S; i++) begin
            if (!ocupada[i]) begin
                valid[i] <= m_tvalid && ganador[i];
                ready[i] <= m_tready[dueno[i]];
            end
        end

        // asignación de data por salida
        for (int i = 0; i < S; i++) begin
            if (!ocupada[i]) begin
                s_tdata[(i)*DW + DW-1: (i)*DW] <= m_tdata;
            end
        end

        // asignación de dest y last por salida
        for (int i = 0; i < S; i++) begin
            if (!ocupada[i]) begin
                s_tdest[i] <= dueno[i];
                s_tlast[i] <= m_tlast && ganador[i];
            end
        end

        // asignación de tvalid y tready por entrada
        for (int i = 0; i < M; i++) begin
            if (!ocupada[dest[i]]) begin
                s_tvalid[dest[i]] <= valid[i] || m_tvalid;
                m_tready[i] <= ~ready[dest[i]];
            end
        end
    end
end

function logic elige(input logic [M-1:0] peticion, input logic turno, input logic fija);
    if (fija) begin
        return peticion[turno];
    end else begin
        for (int i = 0; i < M; i++) begin
            if (peticion[i]) begin
                elige <= i;
            end
        end
    end
end

// salidas del conmutador
always_comb begin
    s_tvalid = 'b0;
    for (int i = 0; i < S; i++) begin
        if (!ocupada[i]) begin
            s_tvalid[i] <= valid[i];
        end
    end

    s_tdata = data;

    logic [S-1:0] last_salida;
    for (int i = 0; i < S; i++) begin
        if (!ocupada[i]) begin
            last_salida[i] <= m_tlast && ganador[i];
        end
    end

    s_tlast = last_salida;

    logic [S-1:0] dest_salida;
    for (int i = 0; i < S; i++) begin
        if (!ocupada[i]) begin
            dest_salida[i] <= dueno[i];
        end
    end

    s_tdest = dest_salida;

    logic [M-1:0] ready_maestro;
    for (int i = 0; i < M; i++) begin
        if (!ocupada[dest[i]]) begin
            ready_maestro[i] <= ~ready[dest[i]];
        end
    end

    m_tready = ~ready_maestro;
end

endmodule
