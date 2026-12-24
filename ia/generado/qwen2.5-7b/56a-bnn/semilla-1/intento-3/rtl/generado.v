module bnn #(
    parameter N0=784,
    parameter N1=128,
    parameter N2=10,
    parameter S=16,
    parameter P=8,
    parameter BT=10
) (
    input clk,
    input rst,
    input [S-1:0] ent_dato,
    input ent_val,
    output reg val_sal,
    output reg [3:0] clase,
    output reg [15:0] punt
);
    localparam Q1 = -(-N1 / P);
    localparam Q2 = -(-N2 / P);
    localparam C1 = -(-N0 / S);
    localparam C2 = -(-N1 / S);

    typedef enum {IDLE, CAPA1, CAPA2, FIN} state_t;
    reg [P-1:0] neuronas[P-1:0];
    reg [BT-1:0] cuenta[P-1:0];
    reg [BT-1:0] umbral[P-1:0];
    state_t state = IDLE;

    // Acceso a los pesos desde w.hex
    reg [S-1:0] peso_hex[P-1][S-1:0];

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= IDLE;
            val_sal <= 0;
            clase <= 4'b0000;
            punt <= 16'd0;
            for (int i = 0; i < P; i = i + 1) begin
                neuronas[i] <= 0;
                cuenta[i] <= 0;
                umbral[i] <= 0;
                peso_hex[i][S-1:0] <= 0;
            end
        end else if (state == IDLE && ent_val) begin
            state <= CAPA1;
        end else if (state == CAPA1 && C1 > 0) begin
            for (int i = 0; i < P; i = i + 1) begin
                neuronas[i] <= $signed(ent_dato ^ peso_hex[i][S-1:0]);
                cuenta[i] <= popcount(neuronas[i]);
            end
            state <= CAPA1;
        end else if (state == CAPA1 && C1 == 0) begin
            for (int j = 0; j < P; j = j + 1) begin
                if (cuenta[j] >= t_hex[P*j][BT-1:0]) begin
                    neuronas[j] <= 1;
                end else begin
                    neuronas[j] <= 0;
                end
            end
            state <= CAPA2;
        end else if (state == CAPA2 && C2 > 0) begin
            for (int i = 0; i < P; i = i + 1) begin
                neuronas[i] <= $signed(neuronas[i] ^ peso_hex[P*Q1+P*i+i][S-1:0]);
                cuenta[i] <= popcount(neuronas[i]);
            end
            state <= CAPA2;
        end else if (state == CAPA2 && C2 == 0) begin
            for (int k = 0; k < N2; k = k + 1) begin
                punt <= punt + neuronas[k];
            end
            val_sal <= 1;
            clase <= {3{z_hex[9][k:8]}} & {4{z_hex[9][7:k]}};
        end else if (state == FIN && ent_val) begin
            state <= IDLE;
        end
    end

endmodule

// Módulo para popcount sintetizable
module popcount #(
    parameter BT=10,
    parameter S=16
) (
    input [S-1:0] x,
    output reg [BT-1:0] y
);
    always_comb begin
        y = 0;
        for (int i = 0; i < S; i = i + 1) begin
            if (x[i]) begin
                y = y + 1;
            end
        end
    end
endmodule

// Módulo para la red BNN completo
module bnn_complete #(
    parameter N0=784,
    parameter N1=128,
    parameter N2=10,
    parameter S=16,
    parameter P=8,
    parameter BT=10
) (
    input clk,
    input rst,
    input [S-1:0] ent_dato,
    input ent_val,
    output reg val_sal,
    output reg [3:0] clase,
    output reg [15:0] punt
);
    localparam Q1 = -(-N1 / P);
    localparam Q2 = -(-N2 / P);
    localparam C1 = -(-N0 / S);
    localparam C2 = -(-N1 / S);

    typedef enum {IDLE, CAPA1, CAPA2, FIN} state_t;
    reg [P-1:0] neuronas[P-1:0];
    reg [BT-1:0] cuenta[P-1:0];
    reg [BT-1:0] umbral[P-1:0];
    state_t state = IDLE;

    // Acceso a los pesos desde w.hex
    reg [S-1:0] peso_hex[P-1][S-1:0];

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= IDLE;
            val_sal <= 0;
            clase <= 4'b0000;
            punt <= 16'd0;
            for (int i = 0; i < P; i = i + 1) begin
                neuronas[i] <= 0;
                cuenta[i] <= 0;
                umbral[i] <= 0;
                peso_hex[i][S-1:0] <= 0;
            end
        end else if (state == IDLE && ent_val) begin
            state <= CAPA1;
        end else if (state == CAPA1 && C1 > 0) begin
            for (int i = 0; i < P; i = i + 1) begin
                neuronas[i] <= $signed(ent_dato ^ peso_hex[i][S-1:0]);
                cuenta[i] <= popcount(neuronas[i]);
            end
            state <= CAPA1;
        end else if (state == CAPA1 && C1 == 0) begin
            for (int j = 0; j < P; j = j + 1) begin
                if (cuenta[j] >= t_hex[P*j][BT-1:0]) begin
                    neuronas[j] <= 1;
                end else begin
                    neuronas[j] <= 0;
                end
            end
            state <= CAPA2;
        end else if (state == CAPA2 && C2 > 0) begin
            for (int i = 0; i < P; i = i + 1) begin
                neuronas[i] <= $signed(neuronas[i] ^ peso_hex[P*Q1+P*i+i][S-1:0]);
                cuenta[i] <= popcount(neuronas[i]);
            end
            state <= CAPA2;
        end else if (state == CAPA2 && C2 == 0) begin
            for (int k = 0; k < N2; k = k + 1) begin
                punt <= punt + neuronas[k];
            end
            val_sal <= 1;
            clase <= {3{z_hex[9][k:8]}} & {4{z_hex[9][7:k]}};
        end else if (state == FIN && ent_val) begin
            state <= IDLE;
        end
    end

endmodule
