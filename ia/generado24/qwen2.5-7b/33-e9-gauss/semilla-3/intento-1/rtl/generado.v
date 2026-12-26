module gauss #(parameter ANCHO=160, parameter BPP=8) (input clk, input rst, input val_e, input sof_e, input [BPP-1:0] pix_e, output reg val_s, output reg sof_s, output reg [BPP-1:0] pix_s);
    localparam ANCHO2 = ANCHO + 2;
    reg [ANCHO2*3-1:0] img_buffer;
    reg [BPP-1:0] sum_in;
    reg [4:BPP+2] sum_out;
    wire [BPP-1:0] pixel_out;

    always @(posedge clk) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            img_buffer <= '{default: 0};
            sum_in <= 0;
            sum_out <= '{default: 0};
        end else begin
            if (val_e) begin
                for (integer i = 0; i < ANCHO; i = i + 1) begin
                    img_buffer[i*3+2] <= pix_e;
                end
            end

            if (sof_e) begin
                sof_s <= 1;
                sum_in <= 0;
            end else if (~sof_e && val_e) begin
                for (integer i = 0; i < ANCHO; i = i + 1) begin
                    sum_in <= sum_in + img_buffer[i*3+2];
                end
            end

            if (~val_e && ~sof_e) begin
                pixel_out <= (sum_in[P+BPP:4] + 8) >> 4;
                val_s <= 1;
                for (integer i = 0; i < 9; i = i + 1) begin
                    img_buffer[i*3+2] <= 0;
                end
            end

            if (~val_e && ~sof_e && sum_out[4:BPP+2] == 9) begin
                pix_s <= pixel_out;
                val_s <= 0;
                sof_s <= 0;
                sum_out <= '{default: 0};
            end else if (sum_out[4:BPP+2] < 9) begin
                for (integer i = 0; i < ANCHO; i = i + 1) begin
                    img_buffer[i*3+2] <= 0;
                end
                sum_out <= sum_out + 1;
            end
        end
    end

endmodule
