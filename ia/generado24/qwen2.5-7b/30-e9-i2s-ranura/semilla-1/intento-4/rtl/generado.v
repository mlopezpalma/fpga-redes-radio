module i2s_s #(
    parameter W = 16,
    parameter S = 16,
    parameter DIV = 4
) (
    input  wire clk,
    input  wire rst,
    input  wire signed [W-1:0] izq,
    input  wire signed [W-1:0] der,
    output reg bclk,
    input  wire lrck,
    output reg sd_out,
    input  wire sd_in,
    output reg izq_rx,
    output reg der_rx,
    output reg val_rx
);
    localparam PERIODS = (2 * S) / DIV;
    reg [W-1:0] data_l, data_r;
    reg [W-1:0] shift_reg;
    reg [DIV-1:0] bclk_count;

    // Control de la señal bclk
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            bclk <= 0;
            sd_out <= 0;
            izq_rx <= 0;
            der_rx <= 0;
            val_rx <= 0;
            data_l <= 0;
            data_r <= 0;
            shift_reg <= 0;
            bclk_count <= 0;
        end else begin
            if (bclk_count == PERIODS-1) begin
                bclk <= ~bclk;
                bclk_count <= 0;
            end else begin
                bclk_count <= bclk_count + 1;
            end

            // Actualizar shift_reg en el flanco de bajada de lrck y bclk
            if (lrck == 0 && bclk == 1'b0) begin
                shift_reg[2*W-1:W] <= {data_l, data_r};
                sd_out <= shift_reg[W-1:0];
            end

            // Leer datos en el flanco de subida de bclk
            if (bclk == 1'b1) begin
                izq_rx <= sd_in;
                der_rx <= sd_in;
                val_rx <= 1;
            end else begin
                val_rx <= 0;
            end
        end
    end

    // Simulación de la entrada pide para probar el módulo
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            data_l <= 0;
            data_r <= 0;
        end else begin
            if (pide) begin
                data_l <= izq;
                data_r <= der;
            end
        end
    end

endmodule
