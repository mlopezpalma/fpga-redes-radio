library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity secded is
    Generic (
        K : natural := 64;   -- bits de dato
        R : natural := 9;    -- menor R con 2^R >= K + R + 1, y N = K + R + 1
        N : natural := K + R + 1
    );
    Port (
        clk     : in  STD_LOGIC;
        rst     : in  STD_LOGIC;
        -- codificador
        cod_val : in  STD_LOGIC;
        dato    : in  STD_LOGIC_VECTOR (K-1 downto 0);
        pal     : out  STD_LOGIC_VECTOR (N-1 downto 0);   -- palabra codificada
        pal_val : out  STD_LOGIC;                         -- valor de la palabra codificada
        -- decodificador
        dec_val : in  STD_LOGIC;
        recibida: in  STD_LOGIC_VECTOR (N-1 downto 0);
        corregido: out  STD_LOGIC_VECTOR (K-1 downto 0);   -- datos corregidos
        sindrome: out  STD_LOGIC_VECTOR (R-1 downto 0);    -- síndrome
        err_simple : out  STD_LOGIC;                       -- un error, corregido
        err_doble  : out  STD_LOGIC;                       -- dos errores (o más): dato no fiable
        dec_val_sal: out  STD_LOGIC                         -- valor de la palabra recibida
    );
end secded;

architecture Behavioral of secded is

    function posicion(i : natural) return integer is
        variable p, n : natural;
    begin
        n := -1;
        for p in 3 to N-1 loop
            if (p mod (p-1)) /= 0 then
                n := n + 1;
                if (n = i) then
                    return p;
                end if;
            end if;
        end loop;
    end function;

    function mascara(j : natural) return STD_LOGIC_VECTOR is
        variable resultado : std_logic_vector(N-1 downto 0);
    begin
        for p in N-1 downto 0 loop
            if (p /= 0 and (p mod (p-1)) /= 0) then
                if p = j then
                    resultado(p) := '1';
                else
                    resultado(p) := '0';
                end if;
            else
                resultado(p) := '0';
            end if;
        end loop;
        return resultado;
    end function;

begin

    -- ---- registros de entrada
    process(clk)
        variable d_r : STD_LOGIC_VECTOR (K-1 downto 0);
        variable r_r : STD_LOGIC_VECTOR (N-1 downto 0);
        variable cv_r, dv_r : STD_LOGIC;
    begin
        if rising_edge(clk) then
            d_r := dato;
            r_r := recibida;
            cv_r := cod_val and not rst;
            dv_r := dec_val and not rst;
        end if;
    end process;

    -- ---- codificador: coloca los datos y calcula las R paridades y la global
    signal x : STD_LOGIC_VECTOR (N-1 downto 0);   -- datos en su sitio, paridades a 0
    signal c : STD_LOGIC_VECTOR (N-1 downto 0);   -- con las paridades de Hamming

    process(d_r, cv_r)
        variable g : natural;
    begin
        x <= (others => '0');
        for g in N-1 downto 0 loop
            if g = 0 or (g mod (g-1)) /= 0 then
                x(g) := '0';
            elsif g < K then
                x(posicion(g)) := d_r(g);
            end if;
        end loop;

        c <= x xor mascara($clog2(N-1));
    end process;

    -- ---- decodificador: síndrome, paridad global y corrección
    signal s : STD_LOGIC_VECTOR (R-1 downto 0);   -- síndrome

    process(r_r)
        variable g : natural;
    begin
        for g in R-1 downto 0 loop
            s(g) := xor(r_r, mascara(g));
        end loop;
    end process;

    signal uno_en_s : STD_LOGIC_VECTOR (N-1 downto 0);   -- decodificador

    process(s)
        variable p : natural;
    begin
        for p in N-1 downto 0 loop
            if s(p) /= '0' then
                uno_en_s(p) := '1';
            else
                uno_en_s(p) := '0';
            end if;
        end loop;
    end process;

    signal arreglada : STD_LOGIC_VECTOR (N-1 downto 0);   -- datos corregidos

    process(uno_en_s)
        variable g : natural;
    begin
        for g in N-1 downto 0 loop
            if uno_en_s(g) /= '0' then
                arreglada(g) := r_r(g);
            else
                arreglada(g) := '0';
            end if;
        end loop;
    end process;

    -- ---- combinaciones lógicas

    signal extraido : STD_LOGIC_VECTOR (K-1 downto 0);   -- datos corregidos

    process(arreglada)
        variable g : natural;
    begin
        for g in K-1 downto 0 loop
            extraido(g) := arreglada(posicion(g));
        end loop;
    end process;

    -- ---- salida

    signal pg : boolean;

begin

    -- ---- registros de entrada
    process(clk)
        variable d_r : STD_LOGIC_VECTOR (K-1 downto 0);
        variable r_r : STD_LOGIC_VECTOR (N-1 downto 0);
        variable cv_r, dv_r : STD_LOGIC;
    begin
        if rising_edge(clk) then
            d_r <= dato;
            r_r <= recibida;
            cv_r <= cod_val and not rst;
            dv_r <= dec_val and not rst;
        end if;
    end process;

    -- ---- salida

    process(clk, rst)
        begin
            if rising_edge(clk) then
                pal <= c;
                corregido <= extraido;
                sindrome <= s;
                err_simple <= dv_r and uno_en_s(0);
                pg := xor(c(N-1 downto 1)) = '1';
                err_doble  <= dv_r and (not pg or s /= 0);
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
