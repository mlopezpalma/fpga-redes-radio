// axis_suma.sv: Suma de paquetes en modo segmentado con AXI4-Stream.

module axis_suma(
    clk, rst,
    s_axis_tdata[15:0], s_axis_tlast, s_axis_tvalid, s_axis_tready,
    m_axis_tdata[31:0], m_axis_tvalid, m_axis_tready
);

// Síncrono alto.
always @(posedge clk)
    if (rst) begin
        // Reset inicial.
        sumas <- 0;
        tvalid < 1'b0;
        tready < 1'b0;
    end else begin
        // No hay cambios en el reset.
    end

// Procesamiento de la entrada.
always @(posedge clk)
    if (!rst) begin
        // Sólo se procesa si no está pendiente y está habilitado.
        if ((~s_axis_tvalid | s_axis_tready) && ~pendiente) begin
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
        if (tvalid && ~pendiente) begin
            m_axis_tdata <= {sumas[31:0], ~sumas[32]};
            tvalid <= 1'b0;
        end else if (!tvalid)
            // Si no se envía, mantener el último valor.
            m_axis_tdata <= m_axis_tdata;
    end else begin
        // No hay cambios en el reset.
    end

// Comportamiento de entrada y salida.
assign s_axis_tready = ~m_axis_tvalid | m_axis_tready;

endmodule
