module axis_suma (
    clk,
    rst,
    s_axis_tvalid,
    s_axis_tready,
    s_axis_tdata [15:0],
    s_axis_tlast,
    m_axis_tvalid,
    m_axis_tready,
    m_axis_tdata [31:0]
);

reg signed [31:0] acc;
reg [1:0] estado;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        acc <= 32'd0;
        estado <= 2'b00;
    end else begin
        case (estado)
            2'b00: begin // Esperando TVALID de la entrada
                s_axis_tready <= ~m_axis_tvalid | m_axis_tready;
            end
            2'b01: begin // Procesando un paquete
                if (s_axis_tlast) begin
                    m_axis_tdata [31:0] <= acc + {32'd0, ~acc[31]};
                    estado <= 2'b10;
                end else begin
                    acc <= acc + s_axis_tdata;
                end
            end
            2'b10: begin // Esperando TREADY de la salida
                m_axis_tvalid <= 1'b0;
                if (m_axis_tready) begin
                    estado <= 2'b00;
                end
            end
        endcase
    end
end

assign s_axis_tvalid = ~estado[1];
assign m_axis_tvalid = estado == 2'b10;

endmodule
