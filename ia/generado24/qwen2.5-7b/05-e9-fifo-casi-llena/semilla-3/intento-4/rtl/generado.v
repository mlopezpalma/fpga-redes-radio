module fifo_casi_llena #(parameter W=8, AW=4, UMBRAL=12) (
    input wire clk,
    input wire rst,
    input wire esc,
    input wire [W-1:0] din,
    input wire lee,
    output reg [W-1:0] dout,
    output reg valido,
    output reg llena,
    output reg casi_llena,
    output reg vacia,
    output reg [AW-1:0] ocupacion
);
    reg [AW+1:0] pe, pl;
    wire [AW+1:0] ocup = (pe - pl) % (2 * (1 << AW));

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pe <= 0;
            pl <= 0;
            llena <= 0;
            casi_llena <= 0;
            vacia <= 1;
            ocupacion <= 0;
            dout <= 0;
            valido <= 0;
        end else begin
            if (esc && !llena) begin
                pe <= pe + 1;
            end

            if (!vacia && lee) begin
                pl <= pl + 1;
                dout <= din;
                valido <= 1;
            end else begin
                dout <= 0;
                valido <= 0;
            end

            llena <= (pe[AW] != pl[AW]) & (ocup == (1 << AW));
            casi_llena <= (ocup >= UMBRAL);
            vacia <= (pe == pl);
            ocupacion <= ocup;
        end
    end
endmodule
