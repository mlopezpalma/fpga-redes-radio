// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// FIFO de primera palabra a la vista (FWFT): dout es la palabra más antigua mientras empty = 0.
// 2^AW palabras de W bits; punteros con un bit de vuelta; push con full y pop con empty se ignoran.
module fm_discriminador_fifo #(
    parameter W = 8,
    parameter AW = 4
) (
    input  wire          clk,
    input  wire          rst,
    input  wire          push,
    input  wire [W-1:0]  din,
    output wire          full,
    input  wire          pop,
    output wire [W-1:0]  dout,
    output wire          empty,
    output wire [AW:0]   count
);
    reg [W-1:0] mem [0:(1<<AW)-1];
    reg [AW:0]  pe, pl;
    wire e = push & ~full;
    wire l = pop & ~empty;
    assign count = pe - pl;
    assign empty = (pe == pl);
    assign full  = count[AW];
    assign dout  = mem[pl[AW-1:0]];
    always @(posedge clk) begin
        if (e)
            mem[pe[AW-1:0]] <= din;
        if (rst) begin
            pe <= 0;
            pl <= 0;
        end else begin
            pe <= pe + e;
            pl <= pl + l;
        end
    end
endmodule
