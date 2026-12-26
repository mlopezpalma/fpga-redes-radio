module modulador_iq #(parameter W=12, parameter R=15, parameter LATENCIA=6)(
    input wire clk,
    input wire rst,
    input wire [31:0] fcw,
    input wire signed [W-1:0] i,
    input wire signed [W-1:0] q,
    output reg signed [W+R-1:0] y
);

// Módulo NCO (sintetizable)
module nco #(parameter R=15)(
    input wire clk,
    input wire rst,
    input wire [31:0] fcw,
    output reg signed [R-1:0] s,
    output reg signed [R-1:0] c
);
    // Implementación simplificada del NCO
    reg signed [R-1:0] s_reg;
    reg signed [R-1:0] c_reg;

    always @(posedge clk or posedge rst) begin
        if (rst)
            {s_reg, c_reg} <= 15'd0;
        else begin
            // Simulación de la generación de seno y coseno
            s_reg <= $signed({{R-1{1'b0}}, fcw[3:0]});
            c_reg <= $signed({{R-1{1'b0}}, {fcw[23:4], 8'hFF}});
        end
    end

    assign s = s_reg;
    assign c = c_reg;
endmodule

// Implementación del modulador IQ
genvar k;
generate
    for (k=0; k<LATENCIA; k=k+1) begin : gen_modula
        reg signed [W-1:0] i_reg;
        reg signed [W-1:0] q_reg;
        reg signed [31:0] fcw_reg;

        always @(posedge clk or posedge rst) begin
            if (rst)
                {i_reg, q_reg, fcw_reg} <= 0;
            else if (k == 0)
                i_reg <= i;
            else if (k == 1)
                q_reg <= q;
            else if (k == 2)
                fcw_reg <= fcw;
        end
    end

    // NCO
    nco #(.R(R)) u_nco (
        .clk(clk),
        .rst(rst),
        .fcw(fcw_reg),
        .s(s),
        .c(c)
    );

    always @(posedge clk or posedge rst) begin
        if (rst)
            y <= 0;
        else if (LATENCIA == 6) begin : case_LATENCY_6
            y <= (i_reg * c - q_reg * s + (1 << (R - 1))) >> R;
        end
    end

endgenerate
endmodule
