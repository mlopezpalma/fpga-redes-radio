// Banco de dos nodos: cada uno con su reloj; el bus es el AND cableado de los
// dos emisores y de ext (para que el banco fuerce bits dominantes).
module can_dos #(
    parameter BRP = 2, parameter TSEG1 = 6, parameter TSEG2 = 3, parameter SJW = 2
) (
    input  wire        clk_a, clk_b, rst, ext,
    input  wire        a_pet, b_pet,
    input  wire [10:0] a_id, b_id,
    input  wire [3:0]  a_dlc, b_dlc,
    input  wire [63:0] a_datos, b_datos,
    output wire        bus, a_tx, b_tx,
    output wire        a_pend, a_hecho, a_perdido, a_val, a_err, a_pm,
    output wire        b_pend, b_hecho, b_perdido, b_val, b_err, b_pm,
    output wire [10:0] a_rid, b_rid,
    output wire [3:0]  a_rdlc, b_rdlc,
    output wire [63:0] a_rdatos, b_rdatos
);
    wire tx_a, tx_b;
    assign bus = tx_a & tx_b & ext;
    assign a_tx = tx_a;
    assign b_tx = tx_b;
    can_nodo #(.BRP(BRP), .TSEG1(TSEG1), .TSEG2(TSEG2), .SJW(SJW)) a (
        .clk(clk_a), .rst(rst), .can_rx(bus), .can_tx(tx_a), .tx_pet(a_pet),
        .tx_id(a_id), .tx_dlc(a_dlc), .tx_datos(a_datos), .tx_pend(a_pend),
        .tx_hecho(a_hecho), .tx_perdido(a_perdido), .rx_val(a_val), .rx_id(a_rid),
        .rx_dlc(a_rdlc), .rx_datos(a_rdatos), .rx_err(a_err), .pm(a_pm));
    can_nodo #(.BRP(BRP), .TSEG1(TSEG1), .TSEG2(TSEG2), .SJW(SJW)) b (
        .clk(clk_b), .rst(rst), .can_rx(bus), .can_tx(tx_b), .tx_pet(b_pet),
        .tx_id(b_id), .tx_dlc(b_dlc), .tx_datos(b_datos), .tx_pend(b_pend),
        .tx_hecho(b_hecho), .tx_perdido(b_perdido), .rx_val(b_val), .rx_id(b_rid),
        .rx_dlc(b_rdlc), .rx_datos(b_rdatos), .rx_err(b_err), .pm(b_pm));
endmodule
