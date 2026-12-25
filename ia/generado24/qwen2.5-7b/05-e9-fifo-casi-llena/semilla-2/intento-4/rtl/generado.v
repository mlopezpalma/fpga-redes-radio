module fifo_casi_llena #(parameter W=8, AW=4, UMBRAL=12) (
    input wire clk,
    input wire rst,
    input wire esc,
    input wire [W-1:0] din,
    output reg [W-1:0] dout,
    output reg valido,
    output reg llena,
    output reg casi_llena,
    output reg vacia,
    output reg [AW-1:0] ocupacion
);

reg [AW+1:0] pe, pl;
integer i;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        pe <= 0;
        pl <= 0;
        llena <= 0;
        casi_llena <= 0;
        vacia <= 1;
        ocupacion <= 0;
        valido <= 0;
        dout <= 0;
    end else begin
        // Actualizar punteros y ocupación
        pe <= (esc & ~llena) ? (pe + 1) % (2 * (1 << AW)) : pe;
        pl <= (valido & lee) ? (pl + 1) % (2 * (1 << AW)) : pl;

        // Calcular la ocupación
        ocupacion <= {1'b0, pe} - {1'b0, pl};
        llena <= (ocupacion == 2**(AW+1));
        casi_llena <= (ocupacion >= UMBRAL);

        if (~valido & lee) begin
            valido <= 1;
            dout <= din;
        end else if (valido & ~lee) begin
            valido <= 0;
        end
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) vacia <= 1;
    else vacia <= (pl == pe);
end

reg lee;

always @(posedge clk or posedge rst) begin
    if (rst) lee <= 0;
    else lee <= lee; // Simulación de la señal lee, no se utiliza directamente en el lógico principal
end

endmodule
