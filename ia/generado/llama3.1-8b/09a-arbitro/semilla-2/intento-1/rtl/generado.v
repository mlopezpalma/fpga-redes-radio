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
        caso (estado):
            default: begin
                gnt <= 0;
                ptr <= 0;
            end
            caso (ptr == N-1): begin
                if (req[N-1]) estado <= 0;
                else estado <= 1;
            end
            caso (ptr == 0 && req[0]): begin
                gnt <= 1 << 0;
                ptr <= 1;
            end
            caso (ptr == 0): begin
                if (req[N-2]) estado <= 3;
                else estado <= 2;
            end
            caso (ptr == 1 && req[1]): begin
                gnt <= 1 << 1;
                ptr <= 2;
            end
            caso (ptr == 1): begin
                if (req[N-1]) estado <= 3;
                else estado <= 0;
            end
            caso (ptr == 2 && req[2]): begin
                gnt <= 1 << 2;
                ptr <= 3;
            end
            caso (ptr == 2): begin
                if (req[N-2]) estado <= 3;
                else estado <= 0;
            end
            caso (ptr == 3 && req[3]): begin
                gnt <= 1 << 3;
                ptr <= 0;
            end
            caso (ptr == 3): begin
                if (req[N-3]) estado <= 3;
                else estado <= 0;
            end
        esac
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) ptr <= 0;
    else case(estado)
        1: ptr <= N-2;
        2: ptr <= N-3;
        3: ptr <= N-4;
        default: ptr <= 0;
    endcase
end

always @(posedge clk or posedge rst) begin
    if (rst) gnt <= 0;
    else case(estado)
        1: gnt <= 1 << N-2;
        2: gnt <= 1 << N-3;
        3: gnt <= 1 << N-4;
        default: gnt <= 0;
    endcase
end

endmodule
