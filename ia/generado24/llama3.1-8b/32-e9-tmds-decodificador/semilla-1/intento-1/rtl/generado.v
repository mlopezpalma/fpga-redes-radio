module tmds_dec(
    input clk,
    input rst,
    input [9:0] q,
    output reg [1:0] c,
    output reg [7:0] d,
    output reg de
);

reg [1:0] control;
reg [7:0] byte;

always @(posedge clk)
begin
    if (rst)
        begin
            de <= 0;
            c <= 2'b00;
            d <= 8'b00000000;
        end
    else
        begin
            case ({q[9], q[8]})
                10: // caracter de control, invierte el byte y deshace el XOR o XNOR
                    if (q[7])
                        d <= ~d;
                    else
                        begin
                            if (q[6])
                                d <= {^d[0], ^d[1], ^d[2], ^d[3], ^d[4], ^d[5], ^d[6], ^d[7]};
                            else
                                d <= {~d[0] & ~d[1], ~d[0] &  d[1],  d[0] & ~d[1],  d[0] &  d[1],
                                      ~d[2] & ~d[3], ~d[2] &  d[3],  d[2] & ~d[3],  d[2] &  d[3],
                                      ~d[4] & ~d[5], ~d[4] &  d[5],  d[4] & ~d[5],  d[4] &  d[5],
                                      ~d[6] & ~d[7], ~d[6] &  d[7],  d[6] & ~d[7],  d[6] &  d[7]};
                        end
                    de <= 1;
                default: // caracter no control, de = 0 y c = {C1, C0}
                    begin
                        if (q[9])
                            d <= q[8:1];
                        else
                            c <= q[8:7];
                        de <= 0;
                    end
            endcase
        end
end

endmodule
