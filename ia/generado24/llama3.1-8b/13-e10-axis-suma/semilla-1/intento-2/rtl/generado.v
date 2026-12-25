module axis_suma(
    clk, rst,
    input  [15:0] s_axis_tdata,
    input         s_axis_tlast,
    input         s_axis_tvalid,
    output        s_axis_tready,
    output reg    [31:0] m_axis_tdata,
    output reg     m_axis_tvalid,
    output reg      m_axis_tready
);

reg [32:0] sumas;
reg tvalid, tready;

always @(posedge clk)
    if (rst) begin
        // Reset inicial.
        sumas <= 0;
        tvalid <= 1'b0;
        tready <= 1'b0;
    end else begin
        // No hay cambios en el reset.
    end

// Procesamiento de la entrada.
always @(posedge clk)
    if (!rst) begin
        // Sólo se procesa si no está pendiente y está habilitado.
        if ((~s_axis_tvalid | tready) && ~tvalid) begin
            // Sumar el dato actual a la acumuladora.
            sumas <= sumas + s_axis_tdata;
            // Si es TLAST, enviar el resultado actual.
            if (s_axis_tlast)
                m_axis_tdata <= {sumas[31:0], ~sumas[32]};
        end
    end else begin
        // No hay cambios en el reset.
    end

// Salida.
always @(posedge clk)
    if (!rst) begin
        // Sólo se envía si está habilitado y no está pendiente.
        if (tvalid && ~tvalid) begin
            m_axis_tdata <= {sumas[31:0], ~sumas[32]};
            tvalid <= 1'b0;
        end else if (!tvalid)
            // Si no se envía, mantener el último valor.
            m_axis_tdata <= m_axis_tdata;
    end else begin
        // No hay cambios en el reset.
    end

// Comportamiento de entrada y salida.
assign s_axis_tready = (~m_axis_tvalid | tready);

endmodule
