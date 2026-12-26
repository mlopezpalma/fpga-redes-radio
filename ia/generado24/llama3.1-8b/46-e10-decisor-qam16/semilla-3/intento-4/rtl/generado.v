module decisor_qam16(
    input clk,
    input rst,
    input signed [15:0] zi, zq,
    input unsigned [15:0] umbral,
    output reg signed [15:0] d[3:0],
    output reg d_val,
    output reg z_val
);

reg signed [15:0] hi_zi, lo_zi, hi_zq, lo_zq;
reg [1:0] estado;

always @(posedge clk) begin
    if (rst) begin
        estado <= 2'b00;
        d[3] <= 16'd0;
        d[2] <= 16'd0;
        d[1] <= 16'd0;
        d[0] <= 16'd0;
        z_val <= 1'b0;
        d_val <= 1'b0;
    end else begin
        case (estado)
            2'b00: begin
                hi_zi <= zi < 16'd0;
                lo_zi <= (zi >= 16'd32768) ? 16'd1 : 16'd0;
                hi_zq <= zq < 16'd0;
                lo_zq <= (zq >= 16'd32768) ? 16'd1 : 16'd0;
                estado <= 2'b01;
            end
            2'b01: begin
                d[3] <= hi_zi;
                d[2] <= lo_zi;
                d[1] <= hi_zq;
                d[0] <= lo_zq;
                if (lo_zi == 16'd0 && lo_zq == 16'd0) begin
                    z_val <= 1'b1;
                    estado <= 2'b10;
                end else begin
                    estado <= 2'b00; // Cambiado a estado <= 2'b00
                end
            end
            2'b10: begin
                if (lo_zi != 16'd0 || lo_zq != 16'd0) begin
                    d_val <= 1'b1;
                end
                estado <= 2'b11;
            end
            default: begin
                estado <= 2'b00; // Cambiado a estado <= 2'b00
            end
        endcase
    end
end

always @(posedge clk) begin
    if (rst) begin
        z_val <= 1'b0;
        d_val <= 1'b0;
    end else if (z_val == 1'b1 && umbral[15:0] != 16'd0) begin
        d_val <= 1'b1;
    end
end

always @(posedge clk) begin
    if (rst) begin
        d[3] <= 16'd0;
        d[2] <= 16'd0;
        d[1] <= 16'd0;
        d[0] <= 16'd0;
    end else begin
        case (estado)
            2'b01: begin
                d[3] <= hi_zi;
                d[2] <= lo_zi;
                d[1] <= hi_zq;
                d[0] <= lo_zq;
            end
        endcase
    end
end

endmodule
