module sdram_contadores #(
    parameter TCK = 10, // 每秒的时钟周期数（例如：10表示100 MHz）
    parameter tRC = 60, tRCD = 18, tRP = 18, tRRD = 12, tRAS = 42, tRFC = 60,
    parameter tWR = 2, tMRD = 2
) (
    input wire clk,
    input wire rst_n, // 新增的复位信号，非使能模式
    output reg [31:0] n_acierto,
    output reg [31:0] n_cerrado,
    output reg [31:0] n_conflicto,
    output reg [31:0] n_ciclos
);
    reg [31:0] aciertos;
    reg [31:0] cerrados;
    reg [31:0] conflictos;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin // 复位信号非使能模式
            aciertos <= 0;
            cerrados <= 0;
            conflictos <= 0;
            n_acierto <= 0;
            n_cerrado <= 0;
            n_conflicto <= 0;
            n_ciclos <= 0;
        end else begin
            if (aciertos == 0 && cerrados == 0 && conflictos == 0) begin
                n_acierto <= aciertos;
                n_cerrado <= cerrados;
                n_conflicto <= conflictos;
                n_ciclos <= 0;
            end else begin
                if (aciertos > 0) begin
                    aciertos <= aciertos - 1;
                    n_acierto <= aciertos;
                end else if (cerrados > 0) begin
                    cerrados <= cerrados - 1;
                    n_cerrado <= cerrados;
                end else if (conflictos > 0) begin
                    conflictos <= conflictos - 1;
                    n_conflicto <= conflictos;
                end
                n_ciclos <= n_ciclos + 1;
            end
        end
    end
endmodule
