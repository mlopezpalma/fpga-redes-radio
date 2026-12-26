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
    reg [BANCOS-1:0] fila_abierta;
    reg [BANCOS-1:0] t_pre;
    reg [BANCOS-1:0] t_act;
    reg [BANCOS-1:0] t_esc;
    wire [DATA_WIDTH-1:0] dato_leido;
    reg [2:0] tck_min_cl2;

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= IDLE;
            n_acierto <= 32'b0;
            n_cerrado <= 32'b0;
            n_conflicto <= 32'b0;
            n_ciclos <= 32'b0;
            fila_abierta <= BANCOS'd(0);
            t_pre <= BANCOS'd(0);
            t_act <= BANCOS'd(0);
            t_esc <= BANCOS'd(0);
        end else begin
            case (state)
                IDLE: begin
                    if (addr[31]) n_ciclos <= n_ciclos + 1;
                    state <= ACT;
                end
                ACT: begin
                    if (~addr[31]) begin
                        t_pre <= {BANCOS{clk}};
                        fila_abierta <= addr[29:28];
                        state <= READ;
                    end else begin
                        n_cerrado <= n_cerrado + 1;
                        state <= IDLE;
                    end
                end
                READ: begin
                    if (addr[31]) begin
                        dato_leido <= '0;
                        t_pre <= {BANCOS{clk}};
                        fila_abierta <= BANCOS'd(0);
                        state <= WRITE;
                    end else begin
                        n_acierto <= n_acierto + 1;
                        state <= IDLE;
                    end
                end
                WRITE: begin
                    if (addr[31]) begin
                        t_esc <= {BANCOS{clk}};
                        fila_abierta <= BANCOS'd(0);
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
