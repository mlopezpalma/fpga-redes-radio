module conv3x3 #(parameter ANCHO, parameter CI, parameter CO, parameter PI, parameter PO, parameter CAPA) (
    input wire [ANCHO-1:0] val_i,
    input wire sof_i,
    output reg [7:0] val_o,
    output reg sof_o
);

localparam BPP = 8 * CI;
reg [BPP-1:0] sum [CO-1:0];
integer k, og, ig;

// Instancia de ventana3x3
window3x3 #(.CI(CI), .PO(PO)) window (
    .val_i(val_i),
    .sof_i(sof_i),
    .val_o(),
    .sof_o()
);

always @(posedge sof_i) begin
    for (k = 0; k < CAPA; k = k + 1) begin
        og = k / CI;
        ig = k % CI;
        
        sum[og] <= '0;
        
        for (integer i = 0; i < PI * PO; i = i + 1) begin
            reg [7:0] pixel, weight;
            pixel = val_i[i * CI + og * CI / PI + ig];
            weight = window.weights[i][8*og + ig];
            sum[og] <= sum[og] + (pixel * signextend(weight, BPP));
        end
        
        if (k == 0) begin
            sum[og] <= sum[og] + window.bias[k];
        end
        
        // Requantización y saturación
        req #(.M(46)) requant (
            .in(sum[og]),
            .m0(window.m0[k]),
            .out(sum[og])
        );
        
        // ReLU
        if (sum[og] < 0) begin
            sum[og] <= 0;
        end
        
        // Saturación a 8 bits
        if (sum[og] > 255) begin
            sum[og] <= 255;
        end else if (sum[og] < 0) begin
            sum[og] <= 0;
        end
    end
    
    val_o = {CO{sum[0]}};
    sof_o = 1;
end

endmodule

module window3x3 #(parameter CI, parameter PO) (
    input wire [ANCHO-1:0] val_i,
    input wire sof_i,
    output reg [7:0] val_o,
    output reg sof_o
);

localparam BPP = 8 * CI;
reg [BPP-1:0] weights [PI*PO-1:0];
integer i;

initial begin
    // Carga de pesos desde archivo hex
    $readmemh("c<CAPA>_pesos.hex", weights);
end

always @(posedge sof_i) begin
    val_o = {PO{val_i}};
    sof_o = 1;
end

endmodule

module req #(parameter M=46) (
    input wire [M-1:0] in,
    input wire [7:0] m0,
    output reg [7:0] out
);

always @(in) begin
    if (in < -m0) begin
        out = 0;
    end else if (in > 255 + m0) begin
        out = 255;
    end else begin
        out = in + m0;
    end
end

endmodule

