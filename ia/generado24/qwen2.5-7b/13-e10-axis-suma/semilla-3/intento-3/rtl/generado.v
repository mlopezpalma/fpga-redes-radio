module axis_suma #(
    parameter DATA_WIDTH = 16,
    parameter TDATA_WIDTH = 32
) (
    input wire clk,
    input wire rst,
    input wire [DATA_WIDTH-1:0] s_axis_tdata,
    input wire s_axis_tlast,
    input wire s_axis_tvalid,
    output reg m_axis_tready,
    output wire [TDATA_WIDTH-1:0] m_axis_tdata,
    output reg m_axis_tvalid
);
    localparam SEGMENT_SIZE = 4;
    reg [DATA_WIDTH-1:0] sum [SEGMENT_SIZE-1:0];
    reg segment_valid [SEGMENT_SIZE-1:0];
    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < SEGMENT_SIZE; i = i + 1) begin
                sum[i] <= 0;
                segment_valid[i] <= 0;
            end
            m_axis_tvalid <= 0;
        end else if (s_axis_tvalid && !segment_valid[SEGMENT_SIZE-1]) begin
            for (i = 0; i < SEGMENT_SIZE; i = i + 1) begin
                if (!segment_valid[i] && s_axis_tlast == i) begin
                    sum[i] <= sum[i] + s_axis_tdata;
                    segment_valid[i] <= 1;
                end else if (s_axis_tlast > i) begin
                    sum[i] <= sum[i] + s_axis_tdata;
                end
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            m_axis_tready <= 0;
        end else begin
            m_axis_tready <= ~m_axis_tvalid | s_axis_tvalid;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < SEGMENT_SIZE; i = i + 1) begin
                segment_valid[i] <= 0;
            end
            m_axis_tvalid <= 0;
            m_axis_tdata <= 0;
        end else if (segment_valid[SEGMENT_SIZE-1]) begin
            m_axis_tdata <= sum[SEGMENT_SIZE-1];
            for (i = 0; i < SEGMENT_SIZE; i = i + 1) begin
                segment_valid[i] <= 0;
            end
            m_axis_tvalid <= 1;
        end else if (m_axis_tready && s_axis_tvalid) begin
            for (i = 0; i < SEGMENT_SIZE; i = i + 1) begin
                segment_valid[i] <= 0;
            end
            m_axis_tvalid <= 0;
        end
    end
endmodule
