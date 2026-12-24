library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use STD.TEXTIO.ALL;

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
end secded;

architecture Behavioral of secded is

    function posicion(i : integer) return integer is
        variable p, n : integer := -1;
    begin
        for p in 3 to N-1 loop
            if ((p and (p - 1)) /= 0) then
                n := n + 1;
                if (n = i) then
                    return p;
                end if;
            end if;
        end loop;
        return 0;
    end function;

    function mascara(j : integer) return std_logic_vector is
        variable m : std_logic_vector(N-1 downto 0);
    begin
        for p in 1 to N-1 loop
            m(p) := (p >> j) and 1;
        end loop;
        return m;
    end function;

    signal d_r : std_logic_vector(K-1 downto 0);
    signal r_r : std_logic_vector(N-1 downto 0);
    signal cv_r, dv_r : std_logic;
    signal x : std_logic_vector(N-1 downto 0);
    signal c : std_logic_vector(N-1 downto 0);
    signal s : std_logic_vector(R-1 downto 0);
    signal uno : std_logic := '0';
    signal dos : std_logic := '0';
    signal arreglada : std_logic_vector(N-1 downto 0);
    signal extraido : std_logic_vector(K-1 downto 0);

begin

    d_r <= dato;
    r_r <= recibida;
    cv_r <= cod_val and not rst;
    dv_r <= dec_val and not rst;

    x(0) <= '0';
    for p in 3 to N-1 loop
        if (p and (p - 1)) /= 0 then
            x(p) <= '0';
        else
            x(p) <= dato(to_integer(unsigned(posicion(0))));
        end if;
    end generate;

    c(0) <= '0';
    for p in 3 to N-1 loop
        if (p and (p - 1)) /= 0 then
            c(p) <= x(p);
        else
            c(p) <= xor_reduce(x & mascara($clog2(p)));
        end if;
    end generate;

    c(0) <= xor_reduce(c(N-1 downto 1));

    for g in 0 to R-1 loop
        s(g) <= xor_reduce(r_r & mascara(g));
    end generate;

    uno <= '1' when (xor_reduce(r_r) = '1') and unsigned(to_std_logic_vector(s(0 to R-2))) < R else '0';
    dos <= '1' when ((not xor_reduce(r_r)) and (s /= "0")) or (xor_reduce(r_r) and unsigned(to_std_logic_vector(s(R-1 downto 0))) >= R) else '0';

    arreglada <= r_r xor (uno ? std_logic_vector(unsigned('1' & s(0 to N-2)) << to_integer(unsigned(to_std_logic_vector(s(0 to R-1), R)))) : to_std_logic_vector(0, N));

    for g in 0 to K-1 loop
        extraido(g) <= arreglada(posicion(g));
    end generate;

    process (clk)
    begin
        if rising_edge(clk) then
            pal <= c;
            corregido <= extraido;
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
