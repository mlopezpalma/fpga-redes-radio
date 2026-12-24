module i2s #(parameter W=24, parameter DIV=4) (
    input clk,
    output reg [W-1:0] izq_rx,
    output reg [W-1:0] der_rx,
    input lrck,
    input sd_in,
    output pide,
    output bclk,
    input rst
);
    localparam PERIODOS = 64;
    
    reg [W-1:0] izq, der;
    reg [W+2:0] cnt;
    wire [W-1:0] data_out;
    
    always @(posedge clk) begin
        if (rst) begin
            izq <= 0;
            der <= 0;
            pide <= 0;
            bclk <= 0;
            cnt <= 0;
        end else begin
            if (cnt == PERIODOS-1) begin
                izq_rx <= data_out[W-2:0];
                der_rx <= data_out[W+1:W];
                pide <= 1;
                bclk <= 1;
            end else begin
                izq_rx <= {izq[RANGE(W-2:0)], 1'b0};
                der_rx <= {der[RANGE(W-2:0)], 1'b0};
                pide <= 0;
                bclk <= 0;
            end
            
            if (lrck) begin
                izq <= {sd_in, izq[W-1:1]};
                der <= {sd_in, der[W-1:1]};
            end else begin
                data_out <= {der[RANGE(W+1:2)], izq[RANGE(W-1:0)]};
            end
            
            if (cnt < PERIODOS-1) begin
                cnt <= cnt + 1;
            end
        end
    end
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            bclk <= 0;
        end else begin
            if ((cnt == 0 && lrck) || (cnt >= PERIODOS-2 && !lrck)) begin
                bclk <= ~bclk;
            end
        end
    end
    
endmodule
