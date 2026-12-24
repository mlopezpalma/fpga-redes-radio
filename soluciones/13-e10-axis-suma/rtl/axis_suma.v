// Ejercicio 13.10: suma de cada paquete AXI-Stream (TLAST marca el final).
// Entra una muestra de 16 bits con signo por apretón; sale un dato de 32 bits
// por paquete, la suma de sus muestras. Contrapresión como el MODO 1 de 13b.
module axis_suma (
    input  wire               clk,
    input  wire               rst,
    input  wire signed [15:0] s_axis_tdata,
    input  wire               s_axis_tlast,
    input  wire               s_axis_tvalid,
    output wire               s_axis_tready,
    output reg  signed [31:0] m_axis_tdata,
    output reg                m_axis_tvalid,
    input  wire               m_axis_tready
);
    reg  signed [31:0] acc;
    wire entra = s_axis_tvalid & s_axis_tready;
    wire signed [31:0] suma = acc + s_axis_tdata;
    // la entrada para si hay una suma esperando y el destino no la toma
    assign s_axis_tready = ~m_axis_tvalid | m_axis_tready;

    always @(posedge clk)
        if (rst) begin
            acc <= 0;
            m_axis_tvalid <= 1'b0;
        end else begin
            if (m_axis_tvalid & m_axis_tready)
                m_axis_tvalid <= 1'b0;
            if (entra) begin
                if (s_axis_tlast) begin
                    m_axis_tdata  <= suma;
                    m_axis_tvalid <= 1'b1;
                    acc <= 0;
                end else
                    acc <= suma;
            end
        end
endmodule
