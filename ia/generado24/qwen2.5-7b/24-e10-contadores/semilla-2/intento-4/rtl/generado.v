module sdram_contadores #(
    parameter integer DATA_WIDTH = 32,
    parameter integer BANCOS = 4,
    parameter integer FILAS = 2048,
    parameter integer COLUMNAS = 256,
    parameter integer ANCHO = 32
) (
    input wire clk,
    input wire reset,
    output reg [DATA_WIDTH-1:0] n_acierto,
    output reg [DATA_WIDTH-1:0] n_cerrado,
    output reg [DATA_WIDTH-1:0] n_conflicto,
    output reg [DATA_WIDTH-1:0] n_ciclos
);
    typedef enum {IDLE, ACT, READ, WRITE} state_t;
    reg [2:0] state;
    wire [31:0] addr;

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= IDLE;
            n_acierto <= 0;
            n_cerrado <= 0;
            n_conflicto <= 0;
            n_ciclos <= 0;
        end else begin
            case (state)
                IDLE: begin
                    if (addr[31]) n_ciclos <= n_ciclos + 1;
                    state <= ACT;
                end
                ACT: begin
                    if (~addr[31]) begin
                        state <= READ;
                    end else begin
                        n_cerrado <= n_cerrado + 1;
                        state <= IDLE;
                    end
                end
                READ: begin
                    if (addr[31]) begin
                        state <= WRITE;
                    end else begin
                        n_acierto <= n_acierto + 1;
                        state <= IDLE;
                    end
                end
                WRITE: begin
                    if (addr[31]) begin
                        state <= ACT;
                    end else begin
                        n_conflicto <= n_conflicto + 1;
                        state <= IDLE;
                    end
                end
            endcase
        end
    end

endmodule
