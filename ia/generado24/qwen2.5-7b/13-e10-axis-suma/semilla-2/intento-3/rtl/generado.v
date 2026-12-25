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

    reg [DATA_WIDTH-1:0] sum;
    reg [DATA_WIDTH-1:0] last_data;
    reg [DATA_WIDTH-1:0] data_fifo [$];
    integer data_index;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sum <= 0;
            m_axis_tvalid <= 0;
            data_index <= 0;
            last_data <= 0;
        end else begin
            if (s_axis_tlast && s_axis_tvalid) begin
                sum <= 0;
            end

            if (s_axis_tvalid && !m_axis_tvalid) begin
                if (!data_fifo.size()) begin
                    data_index <= 0;
                end else begin
                    $delete(data_fifo, data_index);
                end

                if (s_axis_tlast) begin
                    m_axis_tdata <= sum;
                    m_axis_tvalid <= 1;
                end else begin
                    data_fifo.push_back(s_axis_tdata);
                end
            end

            if (m_axis_tvalid && !m_axis_tready) begin
                $delete(data_fifo, data_index);
                last_data <= s_axis_tdata;
                sum <= sum + s_axis_tdata;
                m_axis_tvalid <= 0;
            end else if (!s_axis_tlast && s_axis_tvalid) begin
                sum <= sum + s_axis_tdata;
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            m_axis_tready <= 0;
        end else begin
            m_axis_tready <= ~m_axis_tvalid | s_axis_tready;
        end
    end

endmodule
