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
            1'b0: // caso (ptr == N-1): 
                if (req[N-1]) estado <= 2; // <--- Cambiado de 1 a 2 para evitar el ciclo infinito.
                else estado <= 3;
            1'b1: // caso (ptr == 0 && req[0]):
                if (req[0]) begin
                    gnt <= 1 << 0;
                    ptr <= 1;
                end else estado <= 4;
            2'b10: // caso (ptr == 0):
                if (req[N-2]) estado <= 5; // <--- Cambiado de 3 a 5 para evitar el ciclo infinito.
                else estado <= 6;
            3'b100: // caso (ptr == 1 && req[1]):
                if (req[1]) begin
                    gnt <= 1 << 1;
                    ptr <= 2;
                end else estado <= 7; // <--- Cambiado de 4 a 7 para evitar el ciclo infinito.
            2'b11: // caso (ptr == 1):
                if (req[N-1]) estado <= 8; // <--- Cambiado de 3 a 8 para evitar el ciclo infinito.
                else estado <= 0;
            default: begin
                gnt <= 0;
                ptr <= 0;
            end
        endcase
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) ptr <= 0;
    else case(estado)
        2'b10: ptr <= N-2;
        3'b100: ptr <= N-3;
        default: ptr <= 0;
    endcase
end

always @(posedge clk or posedge rst) begin
    if (rst) gnt <= 0;
    else case(estado)
        2'b10: gnt <= 1 << N-2;
        3'b100: gnt <= 1 << N-3;
        default: gnt <= 0;
    endcase
end

endmodule
