// Solución 14-e10: el divisor de 14a con dos bits de cociente por ciclo (W/2
// ciclos). Mismo mapa e interfaz; W debe ser par.
// Mapa (direcciones de palabra de 32 bits):
//   0 ID        solo lectura, 0x14A0_0100
//   1 ESTADO    solo lectura: bit 0 ocupado, bit 1 división por cero
//   2 DIVIDENDO lectura y escritura, con byteenable
//   3 DIVISOR   lectura y escritura, con byteenable; escribirlo lanza la división
//   4 COCIENTE  solo lectura
//   5 RESTO     solo lectura
//   6, 7        leen 0; escribirlos no hace nada
// Mientras divide, un acceso a 2..5 espera con waitrequest; 0 y 1 nunca esperan.
// Lectura con latencia fija de un ciclo (readLatency = 1 en Platform Designer).
module divisor_dos_bits #(
    parameter W = 32                        // bits del dividendo y del divisor
) (
    input  wire        clk,
    input  wire        rst,                 // síncrono, activo a nivel alto
    input  wire [2:0]  avs_address,
    input  wire        avs_read,
    input  wire        avs_write,
    input  wire [31:0] avs_writedata,
    input  wire [3:0]  avs_byteenable,
    output wire        avs_waitrequest,
    output reg  [31:0] avs_readdata
);
    localparam [31:0] ID = 32'h14A0_0100;

    reg  [W-1:0] dividendo, divisor;        // registros del mapa
    reg  [W-1:0] q, r;                      // q: sale a, entra el cociente
    reg  [5:0]   cuenta;                    // iteraciones que faltan
    reg          ocupado, por_cero;

    // ---- interfaz: espera y máscara de bytes
    wire datos = avs_address[2:1] == 2'b01 || avs_address[2:1] == 2'b10;
    assign avs_waitrequest = ocupado & datos & (avs_read | avs_write);
    wire acepta_w = avs_write & ~avs_waitrequest;
    wire acepta_r = avs_read  & ~avs_waitrequest;
    wire [31:0] m = {{8{avs_byteenable[3]}}, {8{avs_byteenable[2]}},
                     {8{avs_byteenable[1]}}, {8{avs_byteenable[0]}}};
    wire [W-1:0] mw = m[W-1:0];
    wire [W-1:0] nuevo_dd = (dividendo & ~mw) | (avs_writedata[W-1:0] & mw);
    wire [W-1:0] nuevo_dv = (divisor   & ~mw) | (avs_writedata[W-1:0] & mw);

    // ---- dos iteraciones de la división con restauración en cascada
    wire [W:0]   rr1  = {r, q[W-1]};
    wire [W+1:0] dif1 = {1'b0, rr1} - {2'b0, divisor};
    wire         c1   = ~dif1[W+1];
    wire [W-1:0] r1   = c1 ? dif1[W-1:0] : rr1[W-1:0];
    wire [W:0]   rr2  = {r1, q[W-2]};
    wire [W+1:0] dif2 = {1'b0, rr2} - {2'b0, divisor};
    wire         c2   = ~dif2[W+1];

    always @(posedge clk) begin
        if (rst) begin
            dividendo <= 0; divisor <= 0; q <= 0; r <= 0;
            cuenta <= 0; ocupado <= 1'b0; por_cero <= 1'b0;
        end else if (ocupado) begin
            r <= c2 ? dif2[W-1:0] : rr2[W-1:0];
            q <= {q[W-3:0], c1, c2};
            cuenta  <= cuenta - 1'b1;
            ocupado <= cuenta != 1;
        end else if (acepta_w) begin
            if (avs_address == 3'd2)
                dividendo <= nuevo_dd;
            if (avs_address == 3'd3) begin  // lanza: W/2 ciclos
                divisor  <= nuevo_dv;
                q        <= dividendo;
                r        <= 0;
                cuenta   <= W / 2;
                ocupado  <= 1'b1;
                por_cero <= nuevo_dv == 0;
            end
        end
    end

    // ---- lectura registrada: el dato sale un ciclo después de aceptarla
    always @(posedge clk) begin
        if (rst)
            avs_readdata <= 0;
        else if (acepta_r)
            case (avs_address)
                3'd0:    avs_readdata <= ID;
                3'd1:    avs_readdata <= {30'd0, por_cero, ocupado};
                3'd2:    avs_readdata <= dividendo;
                3'd3:    avs_readdata <= divisor;
                3'd4:    avs_readdata <= q;
                3'd5:    avs_readdata <= r;
                default: avs_readdata <= 0;
            endcase
    end
endmodule
