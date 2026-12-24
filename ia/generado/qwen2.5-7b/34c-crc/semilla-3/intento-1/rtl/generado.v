module crc_paralelo #(
    parameter W = 32,
    parameter POLY = 32'h04C11DB7,
    parameter INIT = 32'h00000000,
    parameter XOROUT = 32'h00000000,
    parameter D = 8,
    parameter REFLEJADO = 1
) (
    input wire clk,
    input wire rst,
    input wire [W-1:0] data_in,
    output reg [W-1:0] crc_out,
    output reg residuo_ok
);
    localparam LFSR_LEN = $clog2(D);
    
    typedef struct packed {
        logic [LFSR_LEN-1:0] idx;
        logic [W-1:0] state;
    } lfsr_t;
    
    wire [D-1:0] data_in_reg;
    assign data_in_reg = {data_in, {D{1'b0}}};
    
    reg [LFSR_LEN-1:0] idx_reg;
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            idx_reg <= 0;
            crc_out <= INIT;
        end else begin
            crc_out <= crc_out ^ XOROUT;
            if (idx_reg == D-1) begin
                idx_reg <= 0;
            end else begin
                idx_reg <= idx_reg + 1;
            end
        end
    end
    
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            for (integer i = 0; i < D; i = i + 1) begin
                lfsr_t lfsr_i = '{
                    idx: i,
                    state: data_in_reg[i]
                };
                unique casez ({REFLEJADO, POLY[idx_reg], lfsr_i.state})
                    // Implementación del LFSR aquí
                    // Esto se debe completar con las ecuaciones logicas para cada caso
                    3'b100: begin
                        if (REFLEJADO) begin
                            lfsr_i.state = lfsr_i.state ^ 1;
                        end else begin
                            lfsr_i.state = lfsr_i.state ^ POLY[idx_reg];
                        end
                    end
                    // Otros casos del LFSR
                endcase
            end
        end
    end
    
endmodule
