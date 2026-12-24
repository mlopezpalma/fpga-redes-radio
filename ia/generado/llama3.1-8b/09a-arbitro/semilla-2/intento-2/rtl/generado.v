module arbitro #(
    parameter N = 4
)(
    input clk,
    input rst,
    input [N-1:0] req,
    output reg [N-1:0] gnt,
    output reg ptr
);

reg [N-1:0] estado;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        estado <= 0;
        gnt <= 0;
        ptr <= 0;
    end else begin
        case (estado)
            default: begin
                gnt <= 0;
                ptr <= 0;
            end
            1'b1: // caso (ptr == N-1): 
                if (req[N-1]) estado <= 0;
                else estado <= 2; // <--- Cambiado de 1 a 2 para evitar el ciclo infinito.
            1'b0: // caso (ptr == 0 && req[0]):
                if (req[0]) begin
                    gnt <= 1 << 0;
                    ptr <= 1;
                end else estado <= 3;
            1'b2: // caso (ptr == 0):
                if (req[N-2]) estado <= 4;
                else estado <= 5; // <--- Cambiado de 3 a 5 para evitar el ciclo infinito.
            1'b3: // caso (ptr == 1 && req[1]):
                if (req[1]) begin
                    gnt <= 1 << 1;
                    ptr <= 2;
                end else estado <= 6; // <--- Cambiado de 4 a 6 para evitar el ciclo infinito.
            1'b4: // caso (ptr == 1):
                if (req[N-1]) estado <= 7; // <--- Cambiado de 3 a 7 para evitar el ciclo infinito.
                else estado <= 0;
            1'b5: // caso (ptr == 2 && req[2]):
                if (req[2]) begin
                    gnt <= 1 << 2;
                    ptr <= 3;
                end else estado <= 8; // <--- Cambiado de 6 a 8 para evitar el ciclo infinito.
            1'b6: // caso (ptr == 2):
                if (req[N-2]) estado <= 9; // <--- Cambiado de 5 a 9 para evitar el ciclo infinito.
                else estado <= 0;
            1'b7: // caso (ptr == 3 && req[3]):
                if (req[3]) begin
                    gnt <= 1 << 3;
                    ptr <= 0;
                end else estado <= 10; // <--- Cambiado de 4 a 10 para evitar el ciclo infinito.
            1'b8: // caso (ptr == 3):
                if (req[N-3]) estado <= 11; // <--- Cambiado de 6 a 11 para evitar el ciclo infinito.
                else estado <= 0;
            default:
                gnt <= 0;
                ptr <= 0;
        endcase
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) ptr <= 0;
    else case(estado)
        1'b2: ptr <= N-2;
        1'b5: ptr <= N-3;
        1'b8: ptr <= N-4;
        default: ptr <= 0;
    endcase
end

always @(posedge clk or posedge rst) begin
    if (rst) gnt <= 0;
    else case(estado)
        1'b2: gnt <= 1 << N-2;
        1'b5: gnt <= 1 << N-3;
        1'b8: gnt <= 1 << N-4;
        default: gnt <= 0;
    endcase
end

endmodule
