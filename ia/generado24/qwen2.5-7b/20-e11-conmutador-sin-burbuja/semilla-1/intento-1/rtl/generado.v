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
    output logic [2:0] m_tid
);

    typedef struct packed {
        logic [M-1:0] valid;
        logic [M-1:0] dest;
        logic [M-1:0] last;
        logic [S-1:0] ready;
    } input_t;

    typedef struct packed {
        logic [S-1:0] valid;
        logic [2*S-1:0] data;
        logic [S-1:0] last;
        logic [S-1:0] id;
    } output_t;

    input_t inputs [M];
    output_t outputs [S];

    logic [M-1:0] current_dest;
    logic [M-1:0] next_dest;
    logic [S-1:0] current_valid;
    logic [S-1:0] next_valid;
    logic [2*S-1:0] current_data;
    logic [S-1:0] current_last;
    logic [S-1:0] current_id;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            current_dest <= '0;
            next_dest <= '0;
            current_valid <= '0;
            next_valid <= '0;
            current_data <= '0;
            current_last <= '0;
            current_id <= '0;
            m_tready <= '0;
            m_tvalid <= '0;
            m_tdata <= '0;
            m_tid <= '0;
        end else begin
            if (inputs[0].valid[0] && inputs[1].valid[1] && inputs[2].valid[2] && inputs[3].valid[3]) begin
                case ({inputs[0].dest[0], inputs[1].dest[1], inputs[2].dest[2], inputs[3].dest[3]})
                    4'b0001: next_dest = 4'b0001;
                    4'b0010: next_dest = 4'b0010;
                    4'b0100: next_dest = 4'b0100;
                    4'b1000: next_dest = 4'b1000;
                endcase
            end else begin
                case ({inputs[3].dest[3], inputs[2].dest[2], inputs[1].dest[1], inputs[0].dest[0]})
                    4'b0001: next_dest = 4'b0001;
                    4'b0010: next_dest = 4'b0010;
                    4'b0100: next_dest = 4'b0100;
                    4'b1000: next_dest = 4'b1000;
                endcase
            end
        end
    end

    always_comb begin
        current_valid = '0;
        current_data = '0;
        current_last = '0;
        current_id = '0;

        for (int i = 0; i < M; i++) begin
            if (inputs[i].valid[i]) begin
                current_valid |= inputs[i].valid << i;
                current_data |= inputs[i].dest << (i * DW);
                current_last |= inputs[i].last << i;
                current_id |= (i << 2) | {2{inputs[i].last}};
            end
        end

        m_tready = '0;

        for (int j = 0; j < S; j++) begin
            if (current_valid[j]) begin
                outputs[j] = '{valid: current_valid[j], data: current_data, last: current_last[j], id: current_id[j]};
                m_tready[j] = '1;
            end
        end

        for (int i = 0; i < M; i++) begin
            if (current_valid[i]) begin
                inputs[i].valid[i] = '0;
            end
        end
    end

endmodule
