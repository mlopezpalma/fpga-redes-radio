module lvds_iq (
    input clk,
    input rst,
    input modo2r,
    input [6:0] d_r,
    input [6:0] d_f,
    input fr_r,
    input fr_f,
    output reg i0,
    output reg q0,
    output reg i1,
    output reg q1,
    output val,
    output err
);

reg [6:0] r;
wire p_f, p_frf;

// Etapa 1: entradas registradas y la palabra de bajada anterior
always @(posedge clk or posedge rst) begin
    if (rst) begin
        r <= 7'b0000000;
        p_f <= 0;
        p_frf <= 0;
    end else begin
        p_f <= d_r[6];
        p_frf <= d_f[6];
    end
end

// Etapa 2: par alineado
reg [12:0] a, b, fa, fb, pv;
reg fase;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        a <= 13'b0000000000000;
        b <= 13'b0000000000000;
        fa <= 0;
        fb <= 0;
        pv <= 0;
        fase <= 0;
    end else begin
        {a, b} <= {(d_r[6] ? d_f : d_r), (d_f[6] ? d_r : d_f)};
        fa <= p_frf & !p_f;
        fb <= p_f & !p_frf;
        pv <= 1;
    end
end

// Etapa 3: deentramado
reg [2:0] pos, eng, buena;
reg im, qm, ti0, tq0;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        pos <= 3'b000;
        eng <= 0;
        buena <= 1;
        im <= 0;
        qm <= 0;
        ti0 <= 0;
        tq0 <= 0;
        i0 <= 0;
        q0 <= 0;
        i1 <= 0;
        q1 <= 0;
    end else begin
        case (pos)
            3'b000: begin
                if (eng & fb) begin
                    eng <= 0;
                    buena <= fa;
                end
                im <= a[12];
                qm <= b[12];
                if (modo2r) begin
                    ti0 <= s12({im, a[11:6]});
                    tq0 <= s12({qm, b[11:6]});
                end else begin
                    i0 <= s12({im, a[11:6]});
                    q0 <= s12({qm, b[11:6]});
                end
            end
            3'b001: begin
                if (modo2r) begin
                    i1 <= s12({a[11:6], im});
                    q1 <= s12({b[11:6], qm});
                end else begin
                    i1 <= s12({im, a[11:6]});
                    q1 <= s12({qm, b[11:6]});
                end
            end
        endcase
        if (eng & buena) val <= 1;
        pos <= pos + 1;
    end
end

// Funciones auxiliares
function automatic reg [12:0] s12(input reg [31:0] v);
    assign s12 = v[15:4] - 16'h800 if v[15] else v[15:4];
endfunction

// Output signals
assign i0 = (modo2r) ? ti0 : i0;
assign q0 = (modo2r) ? tq0 : q0;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        err <= 0;
    end else begin
        if (!val && eng)
            err <= 1;
        else
            err <= err;
    end
end

endmodule
