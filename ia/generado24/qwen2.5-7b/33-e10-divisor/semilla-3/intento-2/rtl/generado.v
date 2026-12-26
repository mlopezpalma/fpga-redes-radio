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
            q <= {WX{1'b1}};
            listo <= 1'b1;
        end else begin
            sx <= sx - nx;
            mask <= mask | nx;
            shift <= {{WX-1{1'b0}}, 1'b1};
            if (sx < nx) begin
                q <= q + shift;
                sx <= sx + nx;
            end
            nx <= nx >> 1;
        end
    end else begin
        // No hay operación en curso, listo está alto.
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        q <= {WX{1'b0}};
        listo <= 1'b0;
    end else if (inicio && ~listo) begin
        // Inicio de la operación
        sx <= x;
        nx <= n;
        mask <= {WX{1'b0}};
        shift <= {WX{1'b0}};
        q <= {WX{1'b0}};
        listo <= 1'b0;
    end else if (~listo) begin
        // Proceso de división
        if (nx == 0) begin
            q <= {WX{1'b1}};
            listo <= 1'b1;
        end else begin
            sx <= sx - nx;
            mask <= mask | nx;
            shift <= {{WX-1{1'b0}}, 1'b1};
            if (sx < nx) begin
                q <= q + shift;
                sx <= sx + nx;
            end
            nx <= nx >> 1;
        end
    end else if (listo) begin
        // Fin de la operación
        listo <= 1'b0;
    end
end

endmodule
