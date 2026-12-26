// S4: el enlace entre el codificador 8b/10b (36a) y el alineador de comas (36b), sin tocar ninguna IP.
//  1) Emula el deserializador de un enlace sin alinear: corta el tren de bits de los símbolos (bit 9 primero) en
//     palabras de 10 que empiezan DESFASE bits tarde, como desserializa() de hdl/36b-alineador/modelo.py.
//  2) El alineador no tiene valid de salida (su símbolo, sal, cambia el ciclo siguiente a cada palabra): este módulo
//     ve el apretón de la palabra que le entrega, y un ciclo después ofrece sal como flujo AXI4-Stream hacia el
//     decodificador. Si el decodificador frena, no le da otra palabra al alineador (sal se queda quieta).
module enlace #(
    parameter DESFASE = 3                       // bits de basura delante del primer símbolo (0 a 9)
) (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 aclk CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axis:m_axis_al:m_axis, ASSOCIATED_RESET aresetn" *)
    input  wire        aclk,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 aresetn RST" *)
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)
    input  wire        aresetn,
    input  wire [15:0] s_axis_tdata,            // símbolo de 10 bits del codificador (bits 9:0)
    input  wire        s_axis_tuser,            // disparidad tras el símbolo (no se usa)
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,
    output wire [15:0] m_axis_al_tdata,         // palabra desalineada, hacia el alineador
    output wire        m_axis_al_tvalid,
    input  wire        m_axis_al_tready,
    input  wire [9:0]  sal,                     // símbolo alineado (conduit del alineador)
    input  wire        coma,                    // (no se usa: el decodificador ya distingue las K)
    output wire [15:0] m_axis_tdata,            // símbolo alineado, hacia el decodificador
    output wire        m_axis_tvalid,
    input  wire        m_axis_tready
);
    reg  [9:0]  prev;                           // símbolo anterior
    reg         lleno;                          // hay un sal sin entregar al decodificador
    wire        libre = ~lleno | m_axis_tready;
    wire        paso = s_axis_tvalid & s_axis_tready;
    wire [19:0] w = {prev, s_axis_tdata[9:0]};
    assign s_axis_tready    = libre & m_axis_al_tready;
    assign m_axis_al_tvalid = s_axis_tvalid & libre;
    assign m_axis_al_tdata  = {6'd0, w[9 + DESFASE -: 10]};
    assign m_axis_tvalid    = lleno;
    assign m_axis_tdata     = {6'd0, sal};
    always @(posedge aclk)
        if (!aresetn) begin
            prev  <= 10'd0;
            lleno <= 1'b0;
        end else begin
            if (paso)
                prev <= s_axis_tdata[9:0];
            if (paso)
                lleno <= 1'b1;
            else if (m_axis_tready)
                lleno <= 1'b0;
        end
endmodule
