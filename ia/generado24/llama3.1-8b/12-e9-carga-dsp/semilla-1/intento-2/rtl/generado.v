module carga_dsp #(
    parameter K = 4,
    parameter W = 16,
    parameter POLY = 16'hB400,
    parameter CICLOS = 300
) (
    input clk,
    input rst,
    output reg [W-1:0] firma,
    output reg fin
);

reg [2*W-1:0] a;
reg [W-1:0] l_vecina;

initial begin
    $display("Reset");
end

always @(posedge clk) begin
    if (rst) begin
        a <= 32'h00000000;
        fin <= 0;
        for (int i = 0; i < K; i++) begin
            l_vecina[i] <= 16'h1001 + i;
        end
    end else begin
        a <= {a, 32'h00000000}[2*W-1:0];
        fin <= 0;
        for (int i = 0; i < K; i++) begin
            l_vecina[i] <= ({l_vecina[(i+K-1)%K], POLY} ^ ((a[i] >> W) & 16'hFFFF)) >> 1;
        end

        if (CICLOS != 0 && a[K-1][W-1] == 1'b1) begin
            fin <= 1;
        end

        for (int i = 0; i < K; i++) begin
            a[i] <= ({a[(i+K-1)%K], l_vecina[i]}[2*W-1:0]);
            firma <= firma ^ ((a[i] >> W) & 16'hFFFF);
        end
    end
end

always @(posedge clk) begin
    if (!rst) begin
        $display("Error en el comportamiento del módulo carga_dsp");
        $stop;
    end
end

endmodule
