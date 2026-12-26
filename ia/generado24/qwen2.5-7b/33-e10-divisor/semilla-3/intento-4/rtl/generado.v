module divisor #(parameter WX=24, parameter WN=15) (
    input wire clk,
    input wire rst,
    input wire inicio,
    input wire [WX-1:0] x,
    input wire [WN-1:0] n,
    output reg listo,
    output reg [WX-1:0] q
);

parameter LATENCIA_EXTRA = 1;

reg [WX-1:0] sx;
reg [WN-1:0] nx;
reg [WX-1:0] mask;
reg [WX-1:0] shift;
integer i;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        q <= {WX{1'b0}};
        listo <= 1'b0;
        sx <= {WX{1'b0}};
        nx <= {WN{1'b0}};
        mask <= {WX{1'b0}};
        shift <= {WX{1'b0}};
    end else if (inicio) begin
        q <= {WX{1'b0}};
        listo <= 1'b0;
        sx <= x;
        nx <= n;
        mask <= {WX{1'b0}};
        shift <= {WX{1'b0}};
    end else if (~listo) begin
        if (nx == 0) begin
            q <= {WX{1'b1}}; // Si n es cero, el cociente es 2^WX - 1
            listo <= 1'b1;
        end else if (sx < nx) begin
            sx <= sx + nx;
            mask <= mask | nx;
            shift <= {{WX-1{1'b0}}, 1'b1};
            q <= q + shift;
        end else if (sx >= nx) begin
            sx <= sx - nx;
            mask <= mask | nx;
            nx <= nx >> 1;
            if (nx == 0) begin
                listo <= 1'b1;
            end
        end
    end else begin
        // No hay operación en curso, listo está alto.
    end
end

endmodule
