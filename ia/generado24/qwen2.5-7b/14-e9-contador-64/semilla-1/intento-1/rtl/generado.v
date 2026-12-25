module contador64_avalon #(
    parameter CNT_W = 64
)(
    input wire clk,
    input wire rst,
    input wire [31:0] avs_address,
    output reg [31:0] avs_readdata,
    input wire avs_write,
    input wire [31:0] avs_writedata,
    output reg avs_waitrequest
);
    localparam ID = 42'hae90100;
    reg [63:0] cnt, cnt_som;
    reg [63:0] cnt_lo, cnt_hi;
    wire acarreo;

    always @(posedge clk) begin
        if (rst) begin
            cnt <= 0;
            cnt_som <= 0;
            avs_waitrequest <= 1;
        end else begin
            if (avs_write && avs_address == 1) begin
                if (avs_writedata[0]) begin
                    cnt <= 0;
                end else if (avs_writedata[1]) begin
                    cnt_som <= cnt_lo;
                end
            end else if (avs_write && avs_address == 2) begin
                cnt_lo <= {cnt_som, cnt_lo[31:0]};
            end else if (avs_write && avs_address == 3) begin
                cnt_hi <= {cnt_hi[63:32], cnt_som};
            end else if (avs_read && avs_address == 0) begin
                case (avs_writedata)
                    42'hae90100: avs_readdata <= ID;
                    42'h00000001: avs_readdata <= cnt[31:0];
                    default: begin
                        if (avs_address == 2) begin
                            avs_readdata <= cnt_lo;
                        end else if (avs_address == 3) begin
                            avs_readdata <= cnt_hi;
                        end
                    end
                endcase
            end else if (!avs_waitrequest && !rst) begin
                acarreo = cnt_lo[31] ^ cnt_hi[31];
                cnt_lo <= cnt_lo + {acarreo, cnt_lo[31:0]};
                cnt_hi <= cnt_hi + {~acarreo, cnt_hi[31:0]};
            end
        end
    end

endmodule
