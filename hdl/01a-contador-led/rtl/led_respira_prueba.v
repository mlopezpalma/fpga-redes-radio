// Envoltorio de simulación: el mismo módulo con un contador corto (N = 12, W = 4)
// para que el banco recorra varias vueltas completas en pocos miles de ciclos.
module led_respira_prueba (
    input  wire clk,
    input  wire rst,
    output wire led_parpadeo,
    output wire led_respira
);
    led_respira #(.N(12), .W(4)) u (
        .clk(clk), .rst(rst),
        .led_parpadeo(led_parpadeo), .led_respira(led_respira)
    );
endmodule
