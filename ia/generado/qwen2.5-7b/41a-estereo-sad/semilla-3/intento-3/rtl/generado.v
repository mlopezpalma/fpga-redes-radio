module estereo_sad #(parameter ANCHO=160, parameter BPP=8, parameter D=16) (
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [ANCHO*BPP-1:0] izq_e,
    input [ANCHO*BPP-1:0] der_e,
    output reg dentro_s,
    output reg [D-1:0] disp_s,
    output reg [32*ANCHO-1:0] sad_s,
    output sof_s
);
    localparam W = 3;
    localparam D_MAX = D - 1;

    wire [W*BPP-1:0] pixel_izq, pixel_der;
    assign pixel_izq = izq_e[ANCHO*(W-1):ANCHO*(W-2)];
    assign pixel_der = der_e[ANCHO*(W-1):ANCHO*(W-2)];

    wire [D_MAX*ANCHO*BPP-1:0] costes;
    sobel #(.BPP(16)) sobel_inst (
        .clk(clk),
        .rst(rst),
        .val_e(val_e),
        .sof_e(sof_e),
        .izq_e(pixel_izq),
        .der_e(pixel_der),
        .costes(costes)
    );

    reg [D_MAX:0] d_min;
    reg [32*ANCHO-1:0] sad_min;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            dentro_s <= 0;
            disp_s <= 0;
            sad_s <= 0;
            sof_s <= 0;
            d_min <= D_MAX;
            sad_min <= 32'hFFFFFFFF;
        end else if (val_e) begin
            reg [D_MAX:0] d;
            reg [32*ANCHO-1:0] sad;

            for (d = 0; d <= D_MAX; d = d + 1) begin
                if (costes[d*ANCHO*BPP + W-1: d*ANCHO*BPP] != -16'h8000) begin
                    sad = costes[d*ANCHO*BPP + W-1: d*ANCHO*BPP];
                    if (sad < sad_min) begin
                        d_min <= d;
                        sad_min <= sad;
                    end else if (sad == sad_min && d < d_min) begin
                        d_min <= d;
                        sad_min <= sad;
                    end
                end
            end

            within_image:
            for (integer y = W-2; y < ANCHO - W + 1; y = y + 1) begin
                for (integer x = D_MAX + 2; x < ANCHO - W + 1; x = x + 1) begin
                    if ((y >= 2) && (x >= D_MAX + 2)) begin
                        dentro_s <= 1;
                    end else if (d_min != D_MAX) begin
                        dentro_s <= 0;
                    end
                end
            end

            disp_s <= d_min;
            sad_s <= sad_min;
        end else begin
            dentro_s <= 0;
            disp_s <= 0;
            sad_s <= 0;
        end
    end
endmodule

module sobel #(parameter BPP=16) (
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [ANCHO*BPP-1:0] izq_e,
    input [ANCHO*BPP-1:0] der_e,
    output reg [D_MAX*ANCHO*BPP-1:0] costes
);
    localparam W = 3;
    reg [W*BPP-1:0] pixel_izq, pixel_der;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (integer i = 0; i < D_MAX * ANCHO * BPP; i = i + 1) begin
                costes[i] <= -16'h8000;
            end
        end else if (val_e && sof_e) begin
            pixel_izq <= izq_e[W*BPP-1:W*BPP-BPP];
            for (integer y = W; y < ANCHO - W + 1; y = y + 1) begin
                for (integer x = W; x < ANCHO - W + 1; x = x + 1) begin
                    reg [BPP-1:0] diff;
                    for (integer r = 0; r < W; r = r + 1) begin
                        for (integer c = 0; c < W; c = c + 1) begin
                            diff <= diff + abs(pixel_izq[(W-c)*BPP + r*BPP + BPP-1:BPP*(r+1)-1] - der_e[(x+c)*BPP + y*ANCHO*BPP + (W-r-1)*BPP + BPP-1:BPP*(W-r)]);
                        end
                    end
                    costes[y*ANCHO*BPP + x*BPP + W-1: y*ANCHO*BPP + x*BPP] <= diff;
                end
            end
        end
    end
endmodule
