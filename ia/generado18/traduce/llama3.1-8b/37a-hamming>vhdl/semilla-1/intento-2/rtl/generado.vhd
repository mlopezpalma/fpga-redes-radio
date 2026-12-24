library IEEE;
use IEEE.STD_LOGIC.ALL;

entity secded is
    Generic (
        K : natural := 64; -- bits de dato
        R : natural := (case K is
                            when 1 => 2;
                            when 4 => 3;
                            when 11 => 4;
                            when 26 => 5;
                            when 57 => 6;
                            when 120 => 7;
                            when 247 => 8;
                            when others => 9);
        N : natural := K + R + 1
    );
    Port (
        clk : in STD_LOGIC; -- reloj
        rst : in STD_LOGIC; -- reset síncrono
        cod_val : in STD_LOGIC; -- valor de codificación
        dato : in STD_LOGIC_VECTOR(K-1 downto 0); -- datos a codificar
        pal : out STD_LOGIC_VECTOR(N-1 downto 0); -- palabra codificada
        pal_val : out STD_LOGIC; -- valor de la palabra codificada
        dec_val : in STD_LOGIC; -- valor de descodificación
        recibida : in STD_LOGIC_VECTOR(N-1 downto 0); -- palabra recibida
        corregido : out STD_LOGIC_VECTOR(K-1 downto 0); -- datos corregidos
        sindrome : out STD_LOGIC_VECTOR(R-1 downto 0); -- síndrome de paridad
        err_simple : out STD_LOGIC; -- error simple en la posición s
        err_doble : out STD_LOGIC; -- dos errores (o más): dato no fiable
        dec_val_sal : out STD_LOGIC -- valor de descodificación saliente
    );
end secded;

architecture Behavioral of secded is

    function posicion(i: natural) return natural is
        variable p, n: natural;
        variable pos: natural := 0;
    begin
        n := -1;
        for p in 3 to N-1 loop
            if (p and (p-1)) /= 0 then
                n := n + 1;
                if n = i then
                    pos := p;
                end if;
            end if;
        end loop;
        return pos;
    end function;

    function mascara(j: natural) return STD_LOGIC_VECTOR is
        variable p: natural;
        variable msk: STD_LOGIC_VECTOR(N-1 downto 0);
    begin
        msk := (others => '0');
        for p in 1 to N-1 loop
            if (p and j) /= 0 then
                msk(p) := '1';
            end if;
        end loop;
        return msk;
    end function;

    signal d_r : STD_LOGIC_VECTOR(K-1 downto 0); -- datos en el registro de entrada
    signal r_r : STD_LOGIC_VECTOR(N-1 downto 0); -- palabra recibida en el registro de entrada
    signal cv_r, dv_r : STD_LOGIC; -- valores de codificación y descodificación en los registros de entrada

begin

    process(clk)
    begin
        if rising_edge(clk) then
            d_r <= dato;
            r_r <= recibida;
            cv_r <= cod_val and not rst;
            dv_r <= dec_val and not rst;
        end if;
    end process;

    -- Codificador
    signal x : STD_LOGIC_VECTOR(N-1 downto 0); -- datos en su sitio, paridades a 0
    signal c : STD_LOGIC_VECTOR(N-1 downto 0); -- con las paridades de Hamming

    generate
        for g in 0 to N-1 loop
            if g = 0 or (g and (g-1)) = 0 then
                x(g) <= '0';
            end if;
        end loop;

        for g in 0 to K-1 loop
            x(posicion(g)) <= d_r(g);
        end loop;

        for g in 0 to N-1 loop
            if g /= 0 and (g and (g-1)) = 0 then
                c(g) <= x(g) xor mascara(integer'pos(g));
            elsif g /= 0 then
                c(g) <= x(g);
            end if;
        end loop;

        -- Calculo de la paridad global
        c(0) <= c(N-1) xor c(N-2 downto 1);

    end generate;

    -- Decodificador
    signal s : STD_LOGIC_VECTOR(R-1 downto 0); -- síndrome de paridad

    generate
        for g in 0 to R-1 loop
            s(g) <= r_r(g) xor mascara(integer'pos(g));
        end loop;

    end generate;

    signal uno, dos : boolean; -- errores simples y dobles en la posición s
    signal uno_en_s : STD_LOGIC_VECTOR(N-1 downto 0); -- decodificador

    process(clk)
    begin
        if rising_edge(clk) then
            pal <= c;
            corregido <= (others => '0');
            sindrome <= s;
            err_simple <= dv_r and uno;
            err_doble <= dv_r and dos;

            if rst = '1' then
                pal_val <= '0';
                dec_val_sal <= '0';
            else
                pal_val <= cv_r;
                dec_val_sal <= dv_r;
            end if;
        end if;
    end process;

end Behavioral;
