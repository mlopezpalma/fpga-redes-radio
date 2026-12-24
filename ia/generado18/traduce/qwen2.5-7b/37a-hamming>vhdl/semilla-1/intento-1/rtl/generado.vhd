library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity secded is
    generic (
        K : integer := 64; 
        R : integer := 9; 
        N : integer := 72
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        cod_val : in std_logic;
        dato : in std_logic_vector(K-1 downto 0);
        pal : out std_logic_vector(N-1 downto 0);
        pal_val : out std_logic;
        dec_val : in std_logic;
        recibida : in std_logic_vector(N-1 downto 0);
        corregido : out std_logic_vector(K-1 downto 0);
        sindrome : out std_logic_vector(R-1 downto 0);
        err_simple : out std_logic;
        err_doble : out std_logic;
        dec_val_sal : out std_logic
    );
end entity secded;

architecture behave of secded is

    function posicion(i : integer) return integer is
        variable p, n : integer := -1;
    begin
        pal <= (others => '0');
        for p in 3 to N-1 loop
            if ((p and (p - 1)) /= 0) then
                n := n + 1;
                if (n = i) then return p; end if;
            end if;
        end loop;
        return 0;
    end function;

    function mascara(j : integer) return std_logic_vector is
        variable p : integer;
        variable m : std_logic_vector(N-1 downto 0);
    begin
        for p in 1 to N-1 loop
            m(p) := (p >> j) and 1;
        end loop;
        return m;
    end function;

    signal d_r, r_r : std_logic_vector(K-1 downto 0);
    signal cv_r, dv_r : std_logic;
    signal x, c : std_logic_vector(N-1 downto 0);

begin

    -- Registros de entrada
    process (clk)
    begin
        if rising_edge(clk) then
            d_r <= dato;
            r_r <= recibida;
            cv_r <= cod_val and not rst;
            dv_r <= dec_val and not rst;
        end if;
    end process;

    -- Codificador: coloca los datos y calcula las R paridades y la global
    x(0) <= '0';
    for g in 1 to N-1 loop
        x(g) <= (g and (g - 1)) = 0 or (d_r(posicion(g)) and not rst);
    end generate;

    c <= x when (r_r & mascara($clog2(r_r))) = (others => '0') else
         xor_reduce(x and mascara($clog2(r_r)));

    pal(0) <= xor_reduce(c(N-1 downto 1));

    -- Decodificador: síndrome, paridad global y corrección
    s <= (others => '0');
    for g in 0 to R-1 loop
        s(g) <= (r_r and mascara(g)) = (others => '0');
    end generate;

    pg <= xor_reduce(r_r);

    uno <= pg and (s < N);
    dos <= not pg and s /= "0" or pg and s >= N;
    uno_en_s <= std_logic_vector(unsigned("0" & to_bitvector(s)) << s);
    arreglada <= r_r xor (uno ? uno_en_s : (others => '0'));

    extraido <= (others => '0');
    for g in 0 to K-1 loop
        extraido(g) <= arreglada(posicion(g));
    end generate;

    -- Salidas
    pal <= c;
    corregido <= extraido;
    sindrome <= s;
    err_simple <= dv_r and uno;
    err_doble <= dv_r and dos;
    if (rst) then
        pal_val <= '0';
        dec_val_sal <= '0';
    else
        pal_val <= cv_r;
        dec_val_sal <= dv_r;
    end if;

end architecture behave;
