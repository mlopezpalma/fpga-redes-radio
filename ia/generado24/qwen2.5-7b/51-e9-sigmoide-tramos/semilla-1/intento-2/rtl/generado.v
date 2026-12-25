module sigmoide(
    input wire clk, rst,
    input wire [11:0] a,
    output reg [7:0] y,
    output reg val_sal
);
    parameter LATENCIA = 3;
    reg [15:0] c [0:15], d [0:15];
    integer k, f;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 8'b0;
            val_sal <= 0;
        end else begin
            case ({val_sal, {LATENCIA{1'b0}}})
                4'b00zz: begin
                    k = (a + 2048) >> 8;
                    f = a & 255;
                    c[k] <= $signed(c[k] + d[k] * f / 256);
                end
                4'b10zz: begin
                    y <= c[(a + 2048) >> 8];
                    val_sal <= 1;
                end
                4'bz0z: begin
                    y <= (y + 128) / 256;
                    if (y > 255) y <= 255;
                end
            endcase
        end
    end

    initial begin
        $readmemh("base.hex", c);
        $readmemh("pendiente.hex", d);
    end
endmodule
