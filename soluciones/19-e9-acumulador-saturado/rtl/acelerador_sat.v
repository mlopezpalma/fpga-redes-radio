// Ejercicio 19.9: 19a con ACC saturado en vez de dar la vuelta. El resto, igual.
// Producto escalar int8 de 4 carriles, esclavo Wishbone B4 clásico de 32 bits. Mapa (dirección de palabra; en bytes, por 4):
//   0 ID     solo lectura, 0x19A00100
//   1 CTRL   escritura: bit 0 borra ACC y N (se lee 0)
//   2 A      cuatro int8 empaquetados, con wb_sel_i por carril
//   3 B      ídem; escribirlo suma A0*B0 + A1*B1 + A2*B2 + A3*B3 a ACC
//   4 ACC    solo lectura: suma de 32 bits con signo, saturada
//   5 N      solo lectura: escrituras de B desde el último borrado
//   6 DESPL  lectura y escritura, bits 4:0
//   7 RES    solo lectura: min(max(ACC >>> DESPL, 0), 127), ReLU a int8
// Cada acceso tarda dos ciclos: el de la petición y el del ack registrado.
module acelerador_sat (
    input  wire        clk,
    input  wire        rst,             // síncrono, activo a nivel alto
    input  wire        wb_cyc_i,
    input  wire        wb_stb_i,
    input  wire        wb_we_i,
    input  wire [2:0]  wb_adr_i,        // dirección de palabra
    input  wire [3:0]  wb_sel_i,
    input  wire [31:0] wb_dat_i,
    output reg  [31:0] wb_dat_o,
    output reg         wb_ack_o
);
    localparam [31:0] ID = 32'h19A0_0100;

    reg  [31:0] a, b, acc, n;
    reg  [4:0]  despl;
    reg  signed [15:0] p0, p1, p2, p3;  // etapa 1: los cuatro productos
    reg         p_val;

    wire acceso = wb_cyc_i & wb_stb_i & ~wb_ack_o;
    wire escribe = acceso & wb_we_i;

    // B con los bytes nuevos que marca wb_sel_i y los viejos en el resto
    wire [31:0] b_nuevo = {wb_sel_i[3] ? wb_dat_i[31:24] : b[31:24],
                           wb_sel_i[2] ? wb_dat_i[23:16] : b[23:16],
                           wb_sel_i[1] ? wb_dat_i[15:8]  : b[15:8],
                           wb_sel_i[0] ? wb_dat_i[7:0]   : b[7:0]};
    // etapa 2: árbol de sumas de 18 bits y acumulador de 32
    wire signed [17:0] suma = p0 + p1 + p2 + p3;
    // suma de 33 bits: si se sale de 32, satura al extremo de su signo
    wire signed [32:0] total = $signed({acc[31], acc}) + suma;
    wire [31:0] acc_sat = (total[32] != total[31])
                          ? (total[32] ? 32'h8000_0000 : 32'h7FFF_FFFF)
                          : total[31:0];
    // ReLU y saturación a int8 de ACC desplazado
    wire signed [31:0] escalado = $signed(acc) >>> despl;
    wire [31:0] res = escalado[31] ? 32'd0 :
                      (escalado > 32'sd127) ? 32'd127 : escalado;

    always @(posedge clk) begin
        if (rst) begin
            wb_ack_o <= 1'b0;
            a <= 0; b <= 0; acc <= 0; n <= 0; despl <= 0;
            p_val <= 1'b0;
        end else begin
            wb_ack_o <= acceso;
            p_val <= escribe && wb_adr_i == 3'd3;
            if (escribe) case (wb_adr_i)
                3'd2: a <= {wb_sel_i[3] ? wb_dat_i[31:24] : a[31:24],
                            wb_sel_i[2] ? wb_dat_i[23:16] : a[23:16],
                            wb_sel_i[1] ? wb_dat_i[15:8]  : a[15:8],
                            wb_sel_i[0] ? wb_dat_i[7:0]   : a[7:0]};
                3'd3: b <= b_nuevo;
                3'd6: if (wb_sel_i[0]) despl <= wb_dat_i[4:0];
                default: ;
            endcase
            // borrar tiene prioridad sobre la acumulación pendiente
            if (escribe && wb_adr_i == 3'd1 && wb_sel_i[0] && wb_dat_i[0]) begin
                acc <= 0;
                n   <= 0;
            end else if (p_val) begin
                acc <= acc_sat;
                n   <= n + 1;
            end
        end
        // etapa 1: productos de 8 × 8 con signo (sin reset: los valida p_val)
        p0 <= $signed(a[7:0])   * $signed(b_nuevo[7:0]);
        p1 <= $signed(a[15:8])  * $signed(b_nuevo[15:8]);
        p2 <= $signed(a[23:16]) * $signed(b_nuevo[23:16]);
        p3 <= $signed(a[31:24]) * $signed(b_nuevo[31:24]);
        // lectura registrada: el dato sale con el ack
        if (acceso && !wb_we_i) case (wb_adr_i)
            3'd0: wb_dat_o <= ID;
            3'd2: wb_dat_o <= a;
            3'd3: wb_dat_o <= b;
            3'd4: wb_dat_o <= acc;
            3'd5: wb_dat_o <= n;
            3'd6: wb_dat_o <= {27'd0, despl};
            3'd7: wb_dat_o <= res;
            default: wb_dat_o <= 32'd0;
        endcase
    end
endmodule
