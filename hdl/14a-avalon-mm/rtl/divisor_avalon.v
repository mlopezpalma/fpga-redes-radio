// 14a-avalon-mm: divisor entero sin signo como agente Avalon-MM.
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
module divisor_avalon #(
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

    // ---- una iteración de la división con restauración
    wire [W:0]   rr  = {r, q[W-1]};         // 2r + bit siguiente del dividendo
    wire [W+1:0] dif = {1'b0, rr} - {2'b0, divisor};
    wire         cabe = ~dif[W+1];          // 2r + a_i >= d

    always @(posedge clk) begin
        if (rst) begin
            dividendo <= 0; divisor <= 0; q <= 0; r <= 0;
            cuenta <= 0; ocupado <= 1'b0; por_cero <= 1'b0;
        end else if (ocupado) begin
            r <= cabe ? dif[W-1:0] : rr[W-1:0];
            q <= {q[W-2:0], cabe};
            cuenta  <= cuenta - 1'b1;
            ocupado <= cuenta != 1;
        end else if (acepta_w) begin
            if (avs_address == 3'd2)
                dividendo <= nuevo_dd;
            if (avs_address == 3'd3) begin  // lanza: W iteraciones
                divisor  <= nuevo_dv;
                q        <= dividendo;
                r        <= 0;
                cuenta   <= W;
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
