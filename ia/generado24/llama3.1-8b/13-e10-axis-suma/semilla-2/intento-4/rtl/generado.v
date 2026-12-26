module axis_suma (
    input  wire clk,
    input  wire rst,

    // Entrada AXI4-Stream
    input  wire s_axis_tvalid,
    output reg s_axis_tready,
    input  wire signed [15:0] s_axis_tdata,
    input  wire s_axis_tlast,

    // Salida AXI4-Stream
    output reg m_axis_tvalid,
    output reg m_axis_tready,
    output wire signed [31:0] m_axis_tdata
);

reg signed [31:0] acc;
reg [1:0] estado;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        acc <= 32'd0;
        estado <= 2'b00;
        s_axis_tready <= 1'b0;
        m_axis_tvalid <= 1'b0;
        m_axis_tready <= 1'b0;
    end else begin
        case (estado)
            2'b00: begin // Esperando TVALID de la entrada
                if (s_axis_tvalid) begin
                    s_axis_tready <= 1'b1;
                    estado <= 2'b01;
                end
            end
            2'b01: begin // Procesando un paquete
                if (s_axis_tlast) begin
                    m_axis_tdata <= acc + {32'd0, ~acc[31]};
                    m_axis_tvalid <= 1'b1;
                    s_axis_tready <= 1'b0;
                    estado <= 2'b10;
                end else begin
                    acc <= acc + s_axis_tdata;
                    s_axis_tready <= 1'b1;
                end
            end
            2'b10: begin // Esperando TREADY de la salida
                if (m_axis_tready) begin
                    m_axis_tvalid <= 1'b0;
                    estado <= 2'b00;
                end
            end
        endcase
    end
end

assign s_axis_tvalid = ~estado[1];

endmodule
