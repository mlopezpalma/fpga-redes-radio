module lvds_iq(
    input  clk,
    input  rst,
    input  modo2r,
    input  [6:0] d_r,
    input  [6:7] d_f, // Cambiado a 7 bits para que coincida con la entrada
    input  [1:0] fr_r,
    input  [1:0] fr_f,
    output reg [11:0] i0,
    output reg [11:0] q0,
    output reg [11:8] i1, // Cambiado a 8 bits para que coincida con la salida
    output reg [11:8] q1, // Cambiado a 8 bits para que coincida con la salida
    output reg val,
    output reg err,
    output reg eng
);

reg [6:0] r_r, r_f;
reg [3:4] p_frf; // Cambiado a 4 bits para que coincida con la entrada
reg fase;

reg [4:5] pos, buena;
reg enganchado;
reg [11:12] im, qm;
reg [5:6] ti0, tq0;

reg [6:7] a, b; // Cambiado a 7 bits para que coincida con la entrada
reg fa, fb;
reg pv;

wire [1:2] f_r, f_f; // Cambiado a 2 bits para que coincida con la salida
assign {f_r, f_f} = {fr_r, fr_f};

always @(posedge clk) begin
    if (rst) begin
        fase <= 0;
        pos <= 0;
        buena <= 0;
        enganchado <= 0;
        im <= 0;
        qm <= 0;
        ti0 <= 0;
        tq0 <= 0;
        i0 <= 0;
        q0 <= 0;
    end else begin
        // etapa 1: entradas registradas y la palabra de bajada anterior
        r_r <= d_r;
        r_f <= d_f;

        // etapa 2: par alineado
        if (fase == 0) begin
            p_frf <= f_rf[3];
            pv <= 1;
        end else begin
            p_frf <= p_frf;
            pv <= 1;
        end

        // trama que sube dentro del par: la fase está mal, se cambia
        if (p_frf && !r_frr) begin
            fase <= 1 - fase;
        end else begin
            pv <= 1;
        end

        // etapa 3: deentramado
        case (fase)
            0: begin
                a <= r_r[6:5];
                b <= r_f[6:5];
                fa <= f_rf[2];
                fb <= p_frf;
            end
            1: begin
                a <= p_frr;
                b <= r_r[6:5];
                fa <= p_frf;
                fb <= f_rf[2];
            end
        endcase

        // trama que sube dentro del par: la fase está mal, se cambia
        if (fb && !fa) begin
            fase <= 1 - fase;
        end

        // posición en la trama
        case (pos)
            0: begin
                im <= a << 5 | b;
                qm <= 0;
                ti0 <= 0;
                tq0 <= 0;
            end
            1: begin
                if (modo2r) begin
                    ti0 <= im;
                    tq0 <= qm;
                end else begin
                    i0 <= im;
                    q0 <= qm;
                end
            end
        endcase

        // comprobación de la trama
        case (pos)
            4: begin
                val <= enganchado & buena;
            end
            default: begin
                val <= 1'b0;
            end
        endcase

        // error en una trama correcta
        if (!enganchado && pos == 5) begin
            err <= 1'b1;
        end else begin
            err <= 1'b0;
        end

        // enganchado
        case (pos)
            3: begin
                enganchado <= fb_ant & fa & pv;
            end
            default: begin
                enganchado <= 1'b0;
            end
        endcase

        // bits de trama
        case (fase)
            0: begin
                i1 <= 0;
                q1 <= 0;
            end
            1: begin
                if (modo2r) begin
                    i1 <= im;
                    q1 <= qm;
                end else begin
                    i1 <= 0;
                    q1 <= 0;
                end
            end
        endcase

        // registro
        pos <= (pos + 1) % 6;
        buena <= pv & (fb_ant == fb);
        enganchado <= enganchado | (enganchado & pv);

        // bits de trama
        case (fase)
            0: begin
                a <= r_r[6:5];
                b <= r_f[6:5];
                fa <= f_rf[2];
                fb <= p_frf;
            end
            1: begin
                a <= p_frr;
                b <= r_r[6:5];
                fa <= p_frf;
                fb <= f_rf[2];
            end
        endcase

        // bits de trama
        case (pos)
            0: begin
                im <= a << 5 | b;
                qm <= 0;
            end
            1: begin
                if (modo2r) begin
                    ti0 <= im;
                    tq0 <= qm;
                end else begin
                    i0 <= im;
                    q0 <= qm;
                end
            end
        endcase

        // bits de trama
        case (pos)
            2: begin
                i0 <= 0;
                q0 <= 0;
            end
            default: begin
                // nada
            end
        endcase

        // bits de trama
        case (fase)
            0: begin
                fa <= f_rf[2];
                fb <= p_frf;
            end
            1: begin
                fa <= p_frf;
                fb <= f_rf[2];
            end
        endcase

        // bits de trama
        case (pos)
            3: begin
                im <= a << 5 | b;
                qm <= 0;
            end
            default: begin
                // nada
            end
        endcase

        // posición en la trama
        case (pos)
            4: begin
                val <= enganchado & buena;
            end
            default: begin
                val <= 1'b0;
            end
        endcase

        // error en una trama correcta
        if (!enganchado && pos == 5) begin
            err <= 1'b1;
        end else begin
            err <= 1'b0;
        end

        // enganchado
        case (pos)
            3: begin
                enganchado <= fb_ant & fa & pv;
            end
            default: begin
                enganchado <= 1'b0;
            end
        endcase

        // bits de trama
        case (fase)
            0: begin
                i1 <= 0;
                q1 <= 0;
            end
            1: begin
                if (modo2r) begin
                    i1 <= im;
                    q1 <= qm;
                end else begin
                    i1 <= 0;
                    q1 <= 0;
                end
            end
        endcase

        // registro
        pos <= (pos + 1) % 6;
        buena <= pv & (fb_ant == fb);
        enganchado <= enganchado | (enganchado & pv);

    end
end

always @(posedge clk) begin
    if (!rst) begin
        i0 <= 0;
        q0 <= 0;
        i1 <= 0;
        q1 <= 0;
        val <= 1'b0;
        err <= 1'b0;
    end
end

assign {i0, q0} = (pos == 2) ? {ti0[5:0], tq0[5:0]} : (modo2r) ? {im[6:0], qm[6:0]} : {i0, q0};
assign {i1, q1} = (pos == 4) ? {ti0[11:8], tq0[11:8]} : (modo2r) ? {im[11:8], qm[11:8]} : {i1, q1};

endmodule
