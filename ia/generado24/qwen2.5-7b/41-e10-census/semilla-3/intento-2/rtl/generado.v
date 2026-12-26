module estereo_census #(parameter ANCHO=160, parameter D=16, parameter DW=$clog2(D)) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire [7:0] izq_e,
    input wire [7:0] der_e,
    output reg val_s,
    output reg sof_s,
    output reg dentro_s,
    output reg [DW-1:0] disp_s,
    output reg [3:0] coste_s
);
    typedef enum {IDLE, CODIGO_CENSO_LEFT, CODIGO_CENSO_RIGHT, COSTE_HAMMING} state_t;
    reg [2:0] r_y, r_x;
    reg [14:0] c_izq, c_der;
    reg [3:0] coste;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            dentro_s <= 0;
            disp_s <= 0;
            coste_s <= 4'b0000;
            r_y <= 3'd2;
            r_x <= 9'd1;
        end else if (val_e) begin
            case (r_x)
                2: c_izq[15] <= izq_e < izq_e[7:0];
                3: c_izq[14] <= izq_e[6:0] < izq_e;
                4: c_izq[13] <= izq_e[5:0] < izq_e[6:0];
                5: c_izq[12] <= izq_e[4:0] < izq_e[5:0];
                6: c_izq[11] <= izq_e[3:0] < izq_e[4:0];
                7: c_izq[10] <= izq_e[2:0] < izq_e[3:0];
                8: c_izq[9]  <= izq_e[1:0] < izq_e[2:0];
                9: c_izq[8]  <= izq_e[0]   < izq_e[1:0];
                10: begin
                    c_der[3:0] <= der_e ^ der_e >> 4;
                    c_der[7:4] <= der_e[6:2] ^ der_e[5:3] >> 4;
                    c_der[11:8] <= der_e[10:7] ^ der_e[9:8] >> 4;
                    c_der[15:12] <= der_e[14:11] ^ der_e[13:12] >> 4;
                end
            endcase

            if (r_x == ANCHO - D) begin
                val_s <= 1;
                sof_s <= 1;
                dentro_s <= 1;
                disp_s <= $signed(c_izq ^ c_der);
                coste_s <= {3'b0, disp_s[DW-2:0]};
            end else if (r_x == ANCHO - 1) begin
                val_s <= 0;
                sof_s <= 0;
                dentro_s <= 0;
                r_y <= r_y + 1;
                r_x <= 9'd1;
            end else begin
                r_x <= r_x + 1;
            end
        end
    end
endmodule
