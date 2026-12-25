module fifo_casi_llena #(
    parameter W = 8,
    parameter AW = 4,
    localparam UMBRAL = 12
) (
    input wire clk, rst,
    input wire esc, din, lee,
    output reg [W-1:0] dout,
    output reg valido,
    output reg llena,
    output reg casi_llena,
    output reg vacia,
    output reg [AW:0] ocupacion
);
    localparam D = 1 << AW;
    reg [AW+2:0] pe, pl;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            pe <= 3'b000;
            pl <= 3'b000;
            llena <= 1'b0;
            casi_llena <= 1'b0;
            vacia <= 1'b1;
            ocupacion <= 4'd0;
            dout <= W'('0);
        end else begin
            pe <= (esc & ~llena) ? {pe[AW:0], 1'b1} : pe[AW+1:1] << 1;
            pl <= (lee & vacia) ? {pl[AW:0], 1'b1} : pl[AW+1:1] << 1;

            if ((pe ^ pl)[AW]) llena <= 1'b1;
            else llena <= 1'b0;

            casi_llena <= ocupacion >= UMBRAL;
            vacia <= pe == pl;
            ocupacion <= (pe - pl) % (2 * D);

            dout <= (valido & ~vacia) ? mem[pl[D-1:0]] : W'('0);
        end
    end

    reg [W-1:0] mem [D-1:0];

    always_ff @(posedge clk or posedge rst) begin
        if (~rst) begin
            for (integer i = 0; i < D; i = i + 1) mem[i] <= W'('0);
        end else begin
            if (esc & ~llena)
                mem[pe[D-1:0]] <= din;
        end
    end

endmodule
