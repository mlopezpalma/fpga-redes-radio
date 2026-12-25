module conmutador_sb #(
    parameter M = 4,
    parameter S = 2,
    parameter DW = 16
) (
    input logic clk,
    input logic rst,
    input logic [M*DW-1:0] s_tdata,
    input logic [M-1:0] s_tdest,
    input logic [M-1:0] s_tlast,
    input logic [M-1:0] s_tvalid,
    output logic [S-1:0] m_tready,
    output logic [S-1:0] m_tvalid,
    output logic [DW-1:0] m_tdata,
    output logic [2:0] m_tid,
    input logic compartido,
    input logic fija
);

    // Variables para el estado actual y el próximo destino
    logic [M-1:0] current_dest;
    logic [S-1:0] next_valid;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            current_dest <= '0;
            next_valid <= '0;
        end else begin
            // Determinar el próximo destino basado en la lógica de prioridad fija o rotatoria
            case ({s_tdest[3], s_tdest[2], s_tdest[1], s_tdest[0]})
                4'b0001: next_valid = {next_valid[0], 1'b0, 1'b0, 1'b0};
                4'b0010: next_valid = {next_valid[1], 1'b0, 1'b0, 1'b0};
                4'b0100: next_valid = {next_valid[2], 1'b0, 1'b0, 1'b0};
                4'b1000: next_valid = {next_valid[3], 1'b0, 1'b0, 1'b0};
            endcase

            // Determinar el destino actual
            if (compartido && !fija) begin
                for (int j = 0; j < S; j++) begin
                    m_tready[j] = next_valid[j];
                end
            end else if (!compartido || fija) begin
                // Prioridad fija o turno rotatorio
                logic [S-1:0] valid_mask = {s_tvalid[3], s_tvalid[2], s_tvalid[1], s_tvalid[0]};
                for (int j = 0; j < S; j++) begin
                    if ((valid_mask & {j == current_dest}) && !m_tready[j]) m_tready[j] = 1'b1;
                end
            end
        end
    end

    always_comb begin
        m_tvalid = '0;
        m_tid = '0;
        m_tdata = '0;

        for (int i = 0; i < S; i++) begin
            if ({s_tvalid[3], s_tvalid[2], s_tvalid[1], s_tvalid[0]} & {i == s_tdest}) begin
                m_tid[i] = i;
                m_tdata = s_tdata;
                m_tvalid[i] = 1'b1;

                // Determinar la salida válida basado en compartido y fija
                if (compartido && !fija) begin
                    for (int j = 0; j < S; j++) begin
                        if (m_tvalid[j]) m_tready[j] = 1'b1;
                    end
                end else if (!compartido || fija) begin
                    // Prioridad fija o turno rotatorio
                    logic [S-1:0] valid_mask = {s_tvalid[3], s_tvalid[2], s_tvalid[1], s_tvalid[0]};
                    for (int j = 0; j < S; j++) begin
                        if ((valid_mask & {i == current_dest}) && !m_tready[j]) m_tready[j] = 1'b1;
                    end
                end
            end
        end
    end

endmodule
