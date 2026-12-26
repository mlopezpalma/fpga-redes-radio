module tmds_dec(
    input clk,
    input rst,
    output reg de,
    output [1:0] c,
    output [7:0] d,
    input [9:0] q
);

reg [7:0] byte;
reg [3:0] control;

always @(posedge clk) begin
    if (rst) begin
        de <= 1'b0;
        c <= 2'b00;
        byte <= 8'h00;
        control <= 4'h0;
    end else begin
        case (q[9:8])
            2'b01: begin // caracter de control
                de <= 1'b0;
                c <= {q[7], q[6]};
                byte <= 8'h00;
                control <= q[5:4];
            end
            default: begin
                de <= 1'b1;
                case (control)
                    4'h0: // caracter de control "0"
                        d <= ~byte;
                    4'h1: // caracter de control "1"
                        d <= byte; 
                    4'h2: begin
                        if (q[8]) // XOR
                            d <= q[7:0] ^ byte;
                        else // XNOR
                            d <= ~(q[7:0] ^ byte);
                    end
                    default:
                        $error("Control code %h not implemented", control);
                endcase
            end
        endcase
    end
end

always @(posedge clk) begin
    if (rst) begin
        d <= 8'h00;
    end else begin
        if (~de)
          d <= d;
        else
          d <= (q[9] ? ~d : (q[8] ? q[7:0] ^ d : ~(q[7:0] ^ d)));
    end
end

endmodule
