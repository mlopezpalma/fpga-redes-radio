module captura_adc #(
    parameter PERIODO = 256,
    parameter LONGITUD = 8
) (
    input wire clk,
    input wire rst,
    input wire en,
    output reg irq,
    output reg [11:0] estado,
    output reg muestras,
    output reg perdidas,
    output FIFO fifo_out,
    input wire adc_cs_n,
    input wire adc_sclk,
    input wire [15:0] adc_sdo
);

    typedef struct packed {
        logic [15:0] data;
        logic last;
    } Sample;

    Sample fifo [7];
    integer idx_in, idx_out;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            idx_in <= 0;
            idx_out <= 0;
            muestras <= 0;
            perdidas <= 0;
            estado <= 8'b0000_0000;
            irq <= 0;
        end else if (en) begin
            // SPI logic
            if (adc_cs_n == 1'b0) begin
                if (idx_in < LONGITUD) begin
                    fifo[idx_in].data = adc_sdo << ((LONGITUD - idx_in - 1) * 8);
                    fifo[idx_in].last = (idx_in + 1 == LONGITUD);
                    idx_in++;
                end else begin
                    perdidas <= perdidas + 1;
                    estado[7:0] <= estado[7:0] | (1 << idx_out);
                end
            end

            // FIFO write
            if (idx_in < LONGITUD) begin
                fifo[idx_in].last = (idx_in + 1 == LONGITUD);
                idx_in++;
            end else begin
                perdidas <= perdidas + 1;
                estado[7:0] <= estado[7:0] | (1 << idx_out);
            end

            // FIFO read and output
            if ((idx_out < idx_in) && en) begin
                fifo_out.data = fifo[idx_out].data;
                fifo_out.last = fifo[idx_out].last;
                idx_out++;
                muestras <= muestras + 1;
            end

            // IRQ generation
            if (perdidas > 0) begin
                irq <= 1;
            end else begin
                irq <= 0;
            end
        end
    end
endmodule
