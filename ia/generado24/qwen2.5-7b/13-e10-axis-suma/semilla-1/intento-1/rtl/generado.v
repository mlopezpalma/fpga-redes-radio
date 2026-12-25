module axis_suma import axi4stream_pkg::*; (
    input wire clk,
    input wire rst,
    input TDATA_S [15:0] s_axis_tdata,
    input wire s_axis_tlast,
    input wire s_axis_tvalid,
    output wire m_axis_tready,
    output TDATA_M [31:0] m_axis_tdata,
    output wire m_axis_tvalid
);

parameter DATA_WIDTH = 16;
parameter ADDR_WIDTH = 5;

reg [DATA_WIDTH-1:0] sum;
wire [DATA_WIDTH-1:0] data_in;
assign data_in = s_axis_tdata;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        sum <= 0;
    end else if (s_axis_tvalid && !m_axis_tready) begin
        if (s_axis_tlast) begin
            m_axis_tvalid <= 1;
            m_axis_tdata <= {{ADDR_WIDTH{1'b0}}, sum};
            sum <= 0;
        end else begin
            sum <= sum + data_in;
        end
    end else if (!s_axis_tvalid && m_axis_tready) begin
        m_axis_tvalid <= 0;
    end
end

assign m_axis_tready = ~m_axis_tvalid | s_axis_tready;

endmodule
